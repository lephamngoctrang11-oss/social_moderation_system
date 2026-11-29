from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from pydantic import BaseModel
from typing import Literal, Optional
from datetime import datetime, timedelta
from sqlalchemy import func, cast, Date
from backend.app.core.database import get_db
from backend.app.core.admin_security import get_current_admin
from backend.app.models.moderation import (
    AdminNotification, AdminUser, User, Video, Comment, AIAnalysis, Warning,
    AuditLog, Violation, ModerationAction, RiskAssessment, UserNotification,
)
from backend.app.services.risk_engine import calculate_user_risk_score
router = APIRouter()

class ResolutionRequest(BaseModel):
    admin_id: int
    action_name: str
    approve: bool
    notes: Optional[str] = None
    account_action: Literal["NONE", "WARNING", "RESTRICT_COMMENT", "BAN_PERMANENT"] = "NONE"


def _recalculate_user_risk(db: Session, user_id: int) -> RiskAssessment:
    now = datetime.utcnow()
    violations = db.query(Violation).filter(Violation.user_id == user_id).all()
    recent_confirmed = db.query(func.count(Violation.violation_id)).filter(
        Violation.user_id == user_id,
        Violation.created_at >= now - timedelta(days=30),
    ).scalar() or 0
    risk_values = calculate_user_risk_score(
        total_violations=len(violations),
        high_severity_count=sum(1 for item in violations if item.severity >= 3),
        recent_toxic_comments=recent_confirmed,
    )
    risk = db.query(RiskAssessment).filter(RiskAssessment.user_id == user_id).first()
    if risk is None:
        risk = RiskAssessment(user_id=user_id)
        db.add(risk)
    risk.risk_score = risk_values["risk_score"]
    risk.risk_level = risk_values["risk_level"]
    risk.total_violations = len(violations)
    risk.total_ai_flags = db.query(func.count(AIAnalysis.analysis_id)).join(
        Comment, Comment.comment_id == AIAnalysis.comment_id
    ).filter(Comment.author_id == user_id, AIAnalysis.is_flagged == 1).scalar() or 0
    risk.last_evaluated_at = now
    return risk

@router.get("/dashboard/stats", summary="Thống kê tổng quan Dashboard Web Admin")
def get_dashboard_stats(db: Session = Depends(get_db)):
    return {
        "total_users": db.query(User).count(),
        "active_users": db.query(User).filter(User.status == "active").count(),
        "banned_users": db.query(User).filter(User.status == "banned").count(),
        "total_videos": db.query(Video).count(),
        "total_comments": db.query(Comment).count(),
        "pending_warnings": db.query(Warning).filter(Warning.status == "PENDING").count(),
        "confirmed_violations": db.query(Violation).count(),
        "high_risk_users": db.query(RiskAssessment).filter(RiskAssessment.risk_level.in_(["HIGH", "CRITICAL"])).count(),
    }

@router.get("/notifications", summary="Thông báo bình luận cần admin kiểm duyệt")
def get_admin_notifications(
    admin_id: int | None = Query(None),
    unread_only: bool = Query(False),
    limit: int = Query(50, ge=1, le=100),
    db: Session = Depends(get_db),
    admin: AdminUser = Depends(get_current_admin),
):
    query = db.query(AdminNotification)
    query = query.filter(
            (AdminNotification.admin_id == admin.admin_id)
            | (AdminNotification.admin_id.is_(None))
        )
    if unread_only:
        query = query.filter(AdminNotification.is_read == 0)
    rows = query.order_by(AdminNotification.created_at.desc()).limit(limit).all()
    return {
        "status": "success",
        "notifications": [
            {
                "notification_id": row.notification_id,
                "admin_id": row.admin_id,
                "warning_id": row.warning_id,
                "title": row.title,
                "message": row.message,
                "is_read": row.is_read,
                "created_at": row.created_at,
            }
            for row in rows
        ],
    }

@router.post("/notifications/{notification_id}/read", summary="Đánh dấu thông báo admin đã đọc")
def mark_admin_notification_read(
    notification_id: int,
    db: Session = Depends(get_db),
    admin: AdminUser = Depends(get_current_admin),
):
    notification = db.query(AdminNotification).filter(
        AdminNotification.notification_id == notification_id,
        (AdminNotification.admin_id == admin.admin_id) | (AdminNotification.admin_id.is_(None)),
    ).first()
    if notification is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy thông báo.")
    notification.is_read = True
    db.commit()
    return {"status": "success"}

@router.get(
    "/dashboard/analytics",
    summary="Lấy dữ liệu biểu đồ đa chiều có hỗ trợ lọc thời gian",
)
def get_dashboard_analytics(
    filter_type: str = Query("week", description="week, month, year, custom"),
    start_date: str | None = Query(None, description="YYYY-MM-DD nếu dùng custom"),
    end_date: str | None = Query(None, description="YYYY-MM-DD nếu dùng custom"),
    db: Session = Depends(get_db),
):
    today = datetime.utcnow().date()

    # Xác định khoảng thời gian cần truy vấn
    if filter_type == "week":
        s_date = today - timedelta(days=6)
        e_date = today
    elif filter_type == "month":
        s_date = today - timedelta(days=29)
        e_date = today
    elif filter_type == "year":
        # Năm dương lịch hiện tại: từ tháng 1 đến tháng 12
        s_date = today.replace(month=1, day=1)
        e_date = today.replace(month=12, day=31)
    elif filter_type == "custom" and start_date and end_date:
        try:
            s_date = datetime.strptime(start_date, "%Y-%m-%d").date()
            e_date = datetime.strptime(end_date, "%Y-%m-%d").date()
        except ValueError:
            raise HTTPException(
                status_code=400,
                detail="Ngày không hợp lệ. Hãy dùng định dạng YYYY-MM-DD.",
            )

        if s_date > e_date:
            raise HTTPException(
                status_code=400,
                detail="Ngày bắt đầu phải trước hoặc bằng ngày kết thúc.",
            )
    else:
        raise HTTPException(
            status_code=400,
            detail="Bộ lọc không hợp lệ hoặc thiếu start_date/end_date.",
        )

    # Truy vấn số liệu theo ngày trong khoảng đã chọn
    warnings_query = (
        db.query(
            cast(Warning.created_at, Date).label("d"),
            func.count(Warning.warning_id).label("cnt"),
        )
        .filter(cast(Warning.created_at, Date).between(s_date, e_date))
        .group_by(cast(Warning.created_at, Date))
        .all()
    )

    confirmed_violations_query = (
        db.query(
            cast(Violation.created_at, Date).label("d"),
            func.count(Violation.violation_id).label("cnt"),
        )
        .filter(cast(Violation.created_at, Date).between(s_date, e_date))
        .group_by(cast(Violation.created_at, Date))
        .all()
    )

    users_query = (
        db.query(
            cast(User.created_at, Date).label("d"),
            func.count(User.user_id).label("cnt"),
        )
        .filter(cast(User.created_at, Date).between(s_date, e_date))
        .group_by(cast(User.created_at, Date))
        .all()
    )

    videos_query = (
        db.query(
            cast(Video.created_at, Date).label("d"),
            func.count(Video.video_id).label("cnt"),
        )
        .filter(cast(Video.created_at, Date).between(s_date, e_date))
        .group_by(cast(Video.created_at, Date))
        .all()
    )

    warnings_map = {
        row.d.strftime("%Y-%m-%d"): row.cnt for row in warnings_query
    }
    confirmed_violations_map = {
        row.d.strftime("%Y-%m-%d"): row.cnt for row in confirmed_violations_query
    }
    users_map = {
        row.d.strftime("%Y-%m-%d"): row.cnt for row in users_query
    }
    videos_map = {
        row.d.strftime("%Y-%m-%d"): row.cnt for row in videos_query
    }

    chart_data = []

    if filter_type == "year":
        # Gom số liệu theo tháng, tạo đủ 12 mục kể cả tháng chưa có dữ liệu
        for month in range(1, 13):
            month_prefix = f"{today.year}-{month:02d}-"

            chart_data.append(
                {
                    "date": f"{today.year}-{month:02d}",
                    "label": f"Thg {month:02d}",
                    "ai_flags": sum(
                        count
                        for date, count in warnings_map.items()
                        if date.startswith(month_prefix)
                    ),
                    "violations": sum(
                        count
                        for date, count in confirmed_violations_map.items()
                        if date.startswith(month_prefix)
                    ),
                    "new_users": sum(
                        count
                        for date, count in users_map.items()
                        if date.startswith(month_prefix)
                    ),
                    "videos": sum(
                        count
                        for date, count in videos_map.items()
                        if date.startswith(month_prefix)
                    ),
                }
            )
    else:
        # Tuần, 30 ngày hoặc khoảng tùy chỉnh: một mục cho mỗi ngày
        current_date = s_date

        while current_date <= e_date:
            date_key = current_date.strftime("%Y-%m-%d")

            chart_data.append(
                {
                    "date": date_key,
                    "label": current_date.strftime("%d/%m"),
                    "violations": confirmed_violations_map.get(date_key, 0),
                    "ai_flags": warnings_map.get(date_key, 0),
                    "new_users": users_map.get(date_key, 0),
                    "videos": videos_map.get(date_key, 0),
                }
            )

            current_date += timedelta(days=1)

    return {
        "status": "success",
        "filter_type": filter_type,
        "start_date": s_date.strftime("%Y-%m-%d"),
        "end_date": e_date.strftime("%Y-%m-%d"),
        "analytics": chart_data,
    }
@router.get("/warnings/pending", summary="Xem danh sách bình luận vi phạm chờ duyệt")
def get_pending_warnings(
    db: Session = Depends(get_db),
    _admin: AdminUser = Depends(get_current_admin),
):
    results = db.query(Warning, Comment, AIAnalysis, User)\
        .join(Comment, Warning.comment_id == Comment.comment_id)\
        .join(AIAnalysis, Warning.analysis_id == AIAnalysis.analysis_id)\
        .join(User, Warning.user_id == User.user_id)\
        .filter(Warning.status == "PENDING").all()

    return [{
        "warning_id": w.warning_id,
        "content": c.content,
        "author": u.username,
        "user_id": u.user_id,
        "comment_id": c.comment_id,
        "analysis_id": ai.analysis_id,
        "predicted_label": ai.predicted_label,
        "toxic_score": ai.toxic_score,
        "confidence": ai.confidence,
        "model_version": ai.model_version,
        "moderation_decision": ai.moderation_decision,
        "account_score": u.account_score,
        "account_status": u.status,
        "priority": w.priority,
        "created_at": w.created_at
    } for w, c, ai, u in results]

@router.get("/warnings/{warning_id}", summary="Chi tiết cảnh báo và kết quả AI")
def get_warning_detail(
    warning_id: int,
    db: Session = Depends(get_db),
    _admin: AdminUser = Depends(get_current_admin),
):
    row = db.query(Warning, Comment, AIAnalysis, User, Video).join(
        Comment, Warning.comment_id == Comment.comment_id
    ).join(AIAnalysis, Warning.analysis_id == AIAnalysis.analysis_id).join(
        User, Warning.user_id == User.user_id
    ).join(Video, Comment.video_id == Video.video_id).filter(Warning.warning_id == warning_id).first()
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy cảnh báo.")
    warning, comment, analysis, user, video = row
    risk = db.query(RiskAssessment).filter(RiskAssessment.user_id == user.user_id).first()
    history = db.query(Violation).filter(Violation.user_id == user.user_id).order_by(Violation.created_at.desc()).limit(20).all()
    return {
        "warning_id": warning.warning_id,
        "status": warning.status,
        "priority": warning.priority,
        "created_at": warning.created_at,
        "comment": {"comment_id": comment.comment_id, "content": comment.content,
                    "moderation_status": comment.moderation_status, "parent_comment_id": comment.parent_comment_id},
        "ai": {"predicted_label": analysis.predicted_label, "toxic_score": analysis.toxic_score,
               "confidence": analysis.confidence, "is_flagged": analysis.is_flagged,
               "decision": analysis.moderation_decision, "model_version": analysis.model_version,
               "analyzed_at": analysis.analyzed_at},
        "video": {"video_id": video.video_id, "title": video.title},
        "user": {"user_id": user.user_id, "username": user.username, "status": user.status,
                 "account_score": user.account_score},
        "risk": {"risk_score": risk.risk_score, "risk_level": risk.risk_level,
                 "total_violations": risk.total_violations, "total_ai_flags": risk.total_ai_flags} if risk else None,
        "confirmed_violations": [
            {"violation_id": x.violation_id, "type": x.violation_type, "severity": x.severity,
             "created_at": x.created_at} for x in history
        ],
    }

@router.post("/warnings/{warning_id}/resolve", summary="Admin duyệt hoặc từ chối cảnh cáo và ghi Audit Log")
def resolve_warning(
    warning_id: int,
    data: ResolutionRequest,
    db: Session = Depends(get_db),
    admin: AdminUser = Depends(get_current_admin),
):
    warning = db.query(Warning).filter(Warning.warning_id == warning_id).first()
    if not warning:
        raise HTTPException(status_code=404, detail="Không tìm thấy cảnh cáo này.")
    if warning.status != "PENDING":
        raise HTTPException(status_code=409, detail="Cảnh báo này đã được xử lý.")
    if data.account_action == "BAN_PERMANENT" and admin.role != "super_admin":
        raise HTTPException(status_code=403, detail="Chỉ super_admin được khóa tài khoản vĩnh viễn.")
    if not data.approve and data.account_action != "NONE":
        raise HTTPException(status_code=400, detail="Không áp dụng chế tài khi từ chối cảnh báo.")

    warning.status = "APPROVED" if data.approve else "REJECTED"
    comment = db.query(Comment).filter(Comment.comment_id == warning.comment_id).first()
    target_user = db.query(User).filter(User.user_id == warning.user_id).first()
    if comment is not None:
        # A rejected warning is treated as a false positive and the comment is restored.
        comment.moderation_status = "APPROVED"
    if data.approve and target_user is not None:
        analysis = db.query(AIAnalysis).filter(AIAnalysis.analysis_id == warning.analysis_id).first()
        if db.query(Violation).filter(Violation.comment_id == warning.comment_id).first() is None:
            severity = {"INSULT": 1, "BULLYING": 2, "HATE_SPEECH": 3}.get(
                analysis.predicted_label if analysis else "", 1
            )
            db.add(Violation(
                user_id=warning.user_id,
                comment_id=warning.comment_id,
                violation_type=analysis.predicted_label if analysis else "AI_FLAG",
                severity=severity,
                confirmed_by=admin.admin_id,
            ))
        if data.account_action != "NONE":
            new_status = {
                "WARNING": "warned",
                "RESTRICT_COMMENT": "restricted",
                "BAN_PERMANENT": "banned",
            }[data.account_action]
            target_user.status = new_status
            db.add(ModerationAction(
                user_id=target_user.user_id,
                admin_id=admin.admin_id,
                action_type=data.account_action,
                reason=(data.notes or data.action_name).strip(),
            ))
        _recalculate_user_risk(db, warning.user_id)
    elif not data.approve and target_user is not None and target_user.status == "warned":
        other_pending = db.query(func.count(Warning.warning_id)).filter(
            Warning.user_id == warning.user_id,
            Warning.status == "PENDING",
            Warning.warning_id != warning_id,
        ).scalar() or 0
        confirmed_count = db.query(func.count(Violation.violation_id)).filter(
            Violation.user_id == warning.user_id,
        ).scalar() or 0
        if other_pending == 0 and confirmed_count == 0:
            target_user.status = "active"

    if target_user is not None:
        db.add(UserNotification(
            user_id=warning.user_id,
            comment_id=warning.comment_id,
            title="Cảnh báo bình luận đã được admin xem xét",
            message=("Admin đã xác nhận cảnh báo vi phạm." if data.approve else
                     "Admin đã từ chối cảnh báo; bình luận được khôi phục. Điểm vi phạm AI đã trừ không được hoàn lại."),
        ))

    # Ghi lại lịch sử thao tác quản trị (Audit Log)
    new_log = AuditLog(
        admin_id=admin.admin_id,
        action_name=data.action_name,
        target_entity="WARNING",
        target_id=warning_id,
        details=f"Admin resolved warning #{warning_id}. Approved={data.approve}. Notes: {data.notes}",
        timestamp=datetime.utcnow()
    )
    db.add(new_log)
    db.commit()

    return {"status": "success", "message": f"Đã xử lý cảnh cáo #{warning_id} thành công."}

@router.get("/dashboard/chart-stats", summary="Lấy thống kê tần suất vi phạm 7 ngày gần nhất cho biểu đồ")
def get_chart_stats(db: Session = Depends(get_db)):
    end_date = datetime.utcnow().date()
    start_date = end_date - timedelta(days=6)
    
    try:
        results = db.query(
            cast(Warning.created_at, Date).label("record_date"),
            func.count(Warning.warning_id).label("total")
        ).filter(
            Warning.created_at >= datetime.combine(start_date, datetime.min.time())
        ).group_by(
            cast(Warning.created_at, Date)
        ).all()
        
        data_map = {row.record_date.strftime("%Y-%m-%d"): row.total for row in results}
    except Exception:
        data_map = {}

    chart_data = []
    for i in range(6, -1, -1):
        d = end_date - timedelta(days=i)
        date_str = d.strftime("%Y-%m-%d")
        label = d.strftime("%d/%m")
        count = data_map.get(date_str, 0)
        
        chart_data.append({
            "label": label,
            "count": count
        })
        
    return {
        "status": "success",
        "chart_data": chart_data
    }
