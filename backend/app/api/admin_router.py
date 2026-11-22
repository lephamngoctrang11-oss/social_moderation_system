from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from pydantic import BaseModel
from typing import Optional
from datetime import datetime, timedelta
from sqlalchemy import func, cast, Date
from backend.app.core.database import get_db
from backend.app.models.moderation import AdminNotification, User, Video, Comment, AIAnalysis, Warning, AuditLog
router = APIRouter()

class ResolutionRequest(BaseModel):
    admin_id: int
    action_name: str  # Ví dụ: "APPROVE_WARNING", "BLOCK_USER"
    approve: bool
    notes: Optional[str] = None

@router.get("/dashboard/stats", summary="Thống kê tổng quan Dashboard Web Admin")
def get_dashboard_stats(db: Session = Depends(get_db)):
    return {
        "total_users": db.query(User).count(),
        "total_videos": db.query(Video).count(),
        "total_comments": db.query(Comment).count(),
        "pending_warnings": db.query(Warning).filter(Warning.status == "PENDING").count()
    }

@router.get("/notifications", summary="Thông báo bình luận cần admin kiểm duyệt")
def get_admin_notifications(
    admin_id: int | None = Query(None),
    unread_only: bool = Query(False),
    limit: int = Query(50, ge=1, le=100),
    db: Session = Depends(get_db),
):
    query = db.query(AdminNotification)
    if admin_id is not None:
        query = query.filter(
            (AdminNotification.admin_id == admin_id)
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
):
    notification = db.query(AdminNotification).filter(
        AdminNotification.notification_id == notification_id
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
                    "violations": sum(
                        count
                        for date, count in warnings_map.items()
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
                    "violations": warnings_map.get(date_key, 0),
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
def get_pending_warnings(db: Session = Depends(get_db)):
    results = db.query(Warning, Comment, AIAnalysis, User)\
        .join(Comment, Warning.comment_id == Comment.comment_id)\
        .join(AIAnalysis, Warning.analysis_id == AIAnalysis.analysis_id)\
        .join(User, Warning.user_id == User.user_id)\
        .filter(Warning.status == "PENDING").all()

    return [{
        "warning_id": w.warning_id,
        "content": c.content,
        "author": u.username,
        "predicted_label": ai.predicted_label,
        "toxic_score": ai.toxic_score,
        "priority": w.priority,
        "created_at": w.created_at
    } for w, c, ai, u in results]

@router.post("/warnings/{warning_id}/resolve", summary="Admin duyệt hoặc từ chối cảnh cáo và ghi Audit Log")
def resolve_warning(warning_id: int, data: ResolutionRequest, db: Session = Depends(get_db)):
    warning = db.query(Warning).filter(Warning.warning_id == warning_id).first()
    if not warning:
        raise HTTPException(status_code=404, detail="Không tìm thấy cảnh cáo này.")

    warning.status = "APPROVED" if data.approve else "REJECTED"

    # Nếu admin chọn block user vi phạm nặng
    if data.approve and "BLOCK" in data.action_name.upper():
        target_user = db.query(User).filter(User.user_id == warning.user_id).first()
        if target_user:
            target_user.status = "banned"

    # Ghi lại lịch sử thao tác quản trị (Audit Log)
    new_log = AuditLog(
        admin_id=data.admin_id,
        action_name=data.action_name,
        target_entity="Warning",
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
