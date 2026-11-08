from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel
from typing import Optional
from datetime import datetime

from backend.app.core.database import SessionLocal
from backend.app.models.moderation import User, Video, Comment, AIAnalysis, Warning, AuditLog

router = APIRouter(prefix="/api/admin", tags=["Admin Moderation & Dashboard"])

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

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