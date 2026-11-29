from datetime import datetime
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field
from sqlalchemy import or_
from sqlalchemy.orm import Session

from backend.app.core.admin_security import get_current_admin
from backend.app.core.database import get_db
from backend.app.models.moderation import (
    AdminUser,
    AIAnalysis,
    AuditLog,
    Comment,
    ModerationAction,
    RiskAssessment,
    User,
    Video,
    Violation,
    Warning,
)
from backend.app.services.ai_service import ai_service


router = APIRouter(prefix="/api/admin", tags=["Admin Console"])


class AccountActionRequest(BaseModel):
    action_type: Literal["WARNING", "RESTRICT_COMMENT", "BAN_PERMANENT", "UNBAN"]
    reason: str = Field(min_length=3, max_length=2000)


class VideoStatusRequest(BaseModel):
    status: Literal["active", "pending", "flagged", "banned"]
    reason: str = Field(min_length=3, max_length=2000)


class CommentStatusRequest(BaseModel):
    moderation_status: Literal["APPROVED", "HIDDEN"]
    reason: str = Field(min_length=3, max_length=2000)


class AnalyzeCommentRequest(BaseModel):
    comment_text: str = Field(min_length=1, max_length=5000)


def _audit(db: Session, admin: AdminUser, action: str, entity: str, target_id: int, details: str) -> None:
    db.add(AuditLog(
        admin_id=admin.admin_id,
        action_name=action,
        target_entity=entity,
        target_id=target_id,
        details=details,
        timestamp=datetime.utcnow(),
    ))


def _require_super_admin(admin: AdminUser) -> None:
    if admin.role != "super_admin":
        raise HTTPException(status_code=403, detail="Thao tác này cần quyền super_admin.")


@router.get("/me")
def get_admin_me(admin: AdminUser = Depends(get_current_admin)):
    return {
        "admin_id": admin.admin_id,
        "username": admin.username,
        "email": admin.email,
        "full_name": admin.full_name,
        "role": admin.role,
    }


@router.get("/users")
def list_users(
    search: str | None = Query(None, max_length=100),
    status_filter: str | None = Query(None, alias="status"),
    risk_level: str | None = Query(None),
    offset: int = Query(0, ge=0),
    limit: int = Query(25, ge=1, le=100),
    db: Session = Depends(get_db),
    _admin: AdminUser = Depends(get_current_admin),
):
    query = db.query(User)
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        query = query.filter(or_(User.username.ilike(pattern), User.display_name.ilike(pattern), User.email.ilike(pattern)))
    if status_filter:
        query = query.filter(User.status == status_filter)
    if risk_level:
        query = query.join(RiskAssessment, RiskAssessment.user_id == User.user_id).filter(RiskAssessment.risk_level == risk_level.upper())

    total = query.count()
    rows = query.order_by(User.created_at.desc(), User.user_id.desc()).offset(offset).limit(limit).all()
    risks = {
        row.user_id: row
        for row in db.query(RiskAssessment).filter(RiskAssessment.user_id.in_([u.user_id for u in rows])).all()
    } if rows else {}
    return {
        "users": [
            {
                "user_id": user.user_id,
                "username": user.username,
                "display_name": user.display_name,
                "email": user.email,
                "avatar_url": user.avatar_url,
                "status": user.status,
                "account_score": user.account_score,
                "created_at": user.created_at,
                "risk_score": risks[user.user_id].risk_score if user.user_id in risks else 0,
                "risk_level": risks[user.user_id].risk_level if user.user_id in risks else "LOW",
                "total_violations": risks[user.user_id].total_violations if user.user_id in risks else 0,
            }
            for user in rows
        ],
        "total": total,
        "offset": offset,
        "limit": limit,
    }


@router.get("/users/{user_id}")
def get_user_detail(
    user_id: int,
    db: Session = Depends(get_db),
    _admin: AdminUser = Depends(get_current_admin),
):
    user = db.query(User).filter(User.user_id == user_id).first()
    if user is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy tài khoản.")

    risk = db.query(RiskAssessment).filter(RiskAssessment.user_id == user_id).first()
    violations = db.query(Violation).filter(Violation.user_id == user_id).order_by(Violation.created_at.desc()).limit(50).all()
    actions = db.query(ModerationAction).filter(ModerationAction.user_id == user_id).order_by(ModerationAction.created_at.desc()).limit(50).all()
    comments = db.query(Comment, AIAnalysis).outerjoin(AIAnalysis, AIAnalysis.comment_id == Comment.comment_id).filter(
        Comment.author_id == user_id
    ).order_by(Comment.created_at.desc()).limit(30).all()

    return {
        "user": {
            "user_id": user.user_id,
            "username": user.username,
            "display_name": user.display_name,
            "email": user.email,
            "email_verified": user.email_verified,
            "avatar_url": user.avatar_url,
            "status": user.status,
            "account_score": user.account_score,
            "created_at": user.created_at,
        },
        "risk": {
            "risk_score": risk.risk_score,
            "risk_level": risk.risk_level,
            "total_violations": risk.total_violations,
            "total_ai_flags": risk.total_ai_flags,
            "last_evaluated_at": risk.last_evaluated_at,
        } if risk else None,
        "violations": [
            {"violation_id": v.violation_id, "comment_id": v.comment_id, "type": v.violation_type,
             "severity": v.severity, "confirmed_by": v.confirmed_by, "created_at": v.created_at}
            for v in violations
        ],
        "actions": [
            {"action_id": a.action_id, "admin_id": a.admin_id, "action_type": a.action_type,
             "reason": a.reason, "created_at": a.created_at}
            for a in actions
        ],
        "recent_comments": [
            {"comment_id": c.comment_id, "video_id": c.video_id, "content": c.content,
             "moderation_status": c.moderation_status, "created_at": c.created_at,
             "predicted_label": ai.predicted_label if ai else None,
             "toxic_score": ai.toxic_score if ai else None,
             "confidence": ai.confidence if ai else None}
            for c, ai in comments
        ],
    }


@router.post("/users/{user_id}/actions")
def apply_user_action(
    user_id: int,
    payload: AccountActionRequest,
    db: Session = Depends(get_db),
    admin: AdminUser = Depends(get_current_admin),
):
    user = db.query(User).filter(User.user_id == user_id).first()
    if user is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy tài khoản.")
    if payload.action_type in {"BAN_PERMANENT", "UNBAN"}:
        _require_super_admin(admin)
    if user.status == "banned" and payload.action_type != "UNBAN":
        raise HTTPException(status_code=409, detail="Tài khoản đã bị khóa; hãy mở khóa trước khi áp dụng hành động khác.")

    new_status = {
        "WARNING": "warned",
        "RESTRICT_COMMENT": "restricted",
        "BAN_PERMANENT": "banned",
        "UNBAN": "active",
    }[payload.action_type]
    user.status = new_status
    db.add(ModerationAction(
        user_id=user_id,
        admin_id=admin.admin_id,
        action_type=payload.action_type,
        reason=payload.reason.strip(),
        created_at=datetime.utcnow(),
    ))
    _audit(db, admin, payload.action_type, "USER", user_id, payload.reason.strip())
    db.commit()
    return {"status": "success", "user_id": user_id, "account_status": new_status}


@router.get("/videos")
def list_videos(
    search: str | None = Query(None, max_length=100),
    status_filter: str | None = Query(None, alias="status"),
    offset: int = Query(0, ge=0),
    limit: int = Query(25, ge=1, le=100),
    db: Session = Depends(get_db),
    _admin: AdminUser = Depends(get_current_admin),
):
    query = db.query(Video, User).join(User, User.user_id == Video.owner_id)
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        query = query.filter(or_(Video.title.ilike(pattern), Video.description.ilike(pattern), User.username.ilike(pattern)))
    if status_filter:
        query = query.filter(Video.status == status_filter)
    total = query.count()
    rows = query.order_by(Video.created_at.desc(), Video.video_id.desc()).offset(offset).limit(limit).all()
    return {
        "videos": [
            {"video_id": v.video_id, "owner_id": v.owner_id, "owner_username": u.username,
             "title": v.title, "description": v.description, "video_url": v.video_url,
             "thumbnail_url": v.thumbnail_url, "views_count": v.views_count,
             "likes_count": v.likes_count, "status": v.status, "created_at": v.created_at}
            for v, u in rows
        ],
        "total": total,
        "offset": offset,
        "limit": limit,
    }


@router.patch("/videos/{video_id}/status")
def update_video_status(
    video_id: int,
    payload: VideoStatusRequest,
    db: Session = Depends(get_db),
    admin: AdminUser = Depends(get_current_admin),
):
    video = db.query(Video).filter(Video.video_id == video_id).first()
    if video is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy video.")
    previous = video.status
    video.status = payload.status
    _audit(db, admin, "UPDATE_VIDEO_STATUS", "VIDEO", video_id, f"{previous} -> {payload.status}. {payload.reason.strip()}")
    db.commit()
    return {"status": "success", "video_id": video_id, "video_status": video.status}


@router.get("/comments")
def list_comments(
    search: str | None = Query(None, max_length=100),
    moderation_status: str | None = Query(None),
    label: str | None = Query(None),
    offset: int = Query(0, ge=0),
    limit: int = Query(25, ge=1, le=100),
    db: Session = Depends(get_db),
    _admin: AdminUser = Depends(get_current_admin),
):
    query = db.query(Comment, User, Video, AIAnalysis).join(
        User, User.user_id == Comment.author_id
    ).join(Video, Video.video_id == Comment.video_id).outerjoin(
        AIAnalysis, AIAnalysis.comment_id == Comment.comment_id
    )
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        query = query.filter(or_(Comment.content.ilike(pattern), User.username.ilike(pattern), Video.title.ilike(pattern)))
    if moderation_status:
        query = query.filter(Comment.moderation_status == moderation_status.upper())
    if label:
        query = query.filter(AIAnalysis.predicted_label == label.upper())
    total = query.count()
    rows = query.order_by(Comment.created_at.desc(), Comment.comment_id.desc()).offset(offset).limit(limit).all()
    return {
        "comments": [
            {"comment_id": comment.comment_id, "video_id": comment.video_id,
             "video_title": video.title, "author_id": author.user_id,
             "author_username": author.username, "content": comment.content,
             "parent_comment_id": comment.parent_comment_id,
             "moderation_status": comment.moderation_status,
             "deleted_at": comment.deleted_at, "created_at": comment.created_at,
             "predicted_label": analysis.predicted_label if analysis else None,
             "toxic_score": analysis.toxic_score if analysis else None,
             "confidence": analysis.confidence if analysis else None,
             "is_flagged": analysis.is_flagged if analysis else False,
             "model_version": analysis.model_version if analysis else None}
            for comment, author, video, analysis in rows
        ],
        "total": total,
        "offset": offset,
        "limit": limit,
    }


@router.patch("/comments/{comment_id}/status")
def update_comment_status(
    comment_id: int,
    payload: CommentStatusRequest,
    db: Session = Depends(get_db),
    admin: AdminUser = Depends(get_current_admin),
):
    comment = db.query(Comment).filter(Comment.comment_id == comment_id).first()
    if comment is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy bình luận.")
    if comment.deleted_at is not None:
        raise HTTPException(status_code=409, detail="Bình luận đã bị người dùng xóa và không thể đổi trạng thái.")
    pending_warning = db.query(Warning).filter(
        Warning.comment_id == comment_id,
        Warning.status == "PENDING",
    ).first()
    if pending_warning is not None:
        raise HTTPException(status_code=409, detail="Bình luận đang có cảnh báo AI chờ xử lý; hãy quyết định tại hàng chờ kiểm duyệt.")
    previous = comment.moderation_status
    comment.moderation_status = payload.moderation_status
    _audit(db, admin, "UPDATE_COMMENT_STATUS", "COMMENT", comment_id,
           f"{previous} -> {payload.moderation_status}. {payload.reason.strip()}")
    db.commit()
    return {"status": "success", "comment_id": comment_id, "moderation_status": comment.moderation_status}


@router.get("/audit-logs")
def list_audit_logs(
    target_entity: str | None = Query(None),
    admin_id: int | None = Query(None, ge=1),
    offset: int = Query(0, ge=0),
    limit: int = Query(50, ge=1, le=200),
    db: Session = Depends(get_db),
    _admin: AdminUser = Depends(get_current_admin),
):
    query = db.query(AuditLog)
    if target_entity:
        query = query.filter(AuditLog.target_entity == target_entity.upper())
    if admin_id:
        query = query.filter(AuditLog.admin_id == admin_id)
    total = query.count()
    rows = query.order_by(AuditLog.timestamp.desc(), AuditLog.log_id.desc()).offset(offset).limit(limit).all()
    admins = {a.admin_id: a.username for a in db.query(AdminUser).filter(AdminUser.admin_id.in_([x.admin_id for x in rows])).all()} if rows else {}
    return {
        "logs": [
            {"log_id": row.log_id, "admin_id": row.admin_id, "admin_username": admins.get(row.admin_id),
             "action_name": row.action_name, "target_entity": row.target_entity,
             "target_id": row.target_id, "details": row.details, "timestamp": row.timestamp}
            for row in rows
        ],
        "total": total,
        "offset": offset,
        "limit": limit,
    }


@router.get("/ai/status")
def get_ai_status(_admin: AdminUser = Depends(get_current_admin)):
    trained_labels = []
    if ai_service.is_ready:
        trained_labels = [
            ai_service.labels_map.get(int(label), str(label))
            for label in ai_service.model.classes_
        ]
    return {
        "is_ready": ai_service.is_ready,
        "model_version": getattr(ai_service, "model_version", None),
        "labels": trained_labels,
        "flag_threshold": ai_service.flag_threshold,
        "test_endpoint": "/api/admin/ai/analyze",
    }


@router.post("/ai/analyze")
def analyze_comment(payload: AnalyzeCommentRequest, _admin: AdminUser = Depends(get_current_admin)):
    text = payload.comment_text.strip()
    if not text:
        raise HTTPException(status_code=422, detail="Nội dung cần phân tích không được để trống.")
    result = ai_service.analyze_text(text)
    if result.get("error"):
        raise HTTPException(status_code=503, detail=result["error"])
    return result
