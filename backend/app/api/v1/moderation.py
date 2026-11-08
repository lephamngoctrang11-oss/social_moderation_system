from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List

from backend.app.core.database import get_db
from backend.app.services.ai_service import ai_service
from backend.app.models.moderation import (
    Comment, AIAnalysis, Warning, User, RiskAssessment, AuditLog, AdminUser
)
from backend.app.schemas.moderation import (
    AnalyzeCommentRequest, ProcessWarningRequest, PunishUserRequest,
    PendingWarningResponse, HighRiskUserResponse, AuditLogResponse
)

router = APIRouter(prefix="/moderation", tags=["Moderation & Admin"])

# 1. API Phân tích câu bình luận trực tiếp (Sandbox Test)
@router.post("/analyze-comment")
def analyze_comment(payload: AnalyzeCommentRequest):
    return ai_service.analyze_text(payload.comment_text)

# 2. API Lấy danh sách Cảnh báo chờ duyệt (Moderation Queue)
@router.get("/pending-warnings", response_model=List[PendingWarningResponse])
def get_pending_warnings(db: Session = Depends(get_db)):
    results = (
        db.query(
            Warning.warning_id,
            Warning.comment_id,
            User.display_name.label("author_name"),
            Comment.content.label("comment_content"),
            Comment.parent_comment_id,
            AIAnalysis.predicted_label,
            AIAnalysis.toxic_score,
            AIAnalysis.confidence,
            Warning.priority,
            Warning.status,
            Warning.created_at
        )
        .join(Comment, Warning.comment_id == Comment.comment_id)
        .join(User, Warning.user_id == User.user_id)
        .join(AIAnalysis, Warning.analysis_id == AIAnalysis.analysis_id)
        .filter(Warning.status == "PENDING")
        .all()
    )
    return results

# 3. API Admin Xử lý Cảnh báo (Duyệt phạt hoặc Từ chối)
@router.post("/warnings/{warning_id}/action")
def process_warning(warning_id: int, payload: ProcessWarningRequest, db: Session = Depends(get_db)):
    warning = db.query(Warning).filter(Warning.warning_id == warning_id).first()
    if not warning:
        raise HTTPException(status_code=404, detail="Không tìm thấy bản ghi cảnh báo!")

    action_upper = payload.action.upper()
    if action_upper not in ["APPROVED", "REJECTED"]:
        raise HTTPException(status_code=400, detail="Hành động không hợp lệ (chỉ nhận APPROVED hoặc REJECTED)")

    warning.status = action_upper

    # Ghi nhật ký Audit Log
    log_entry = AuditLog(
        admin_id=payload.admin_id,
        action_name=f"{action_upper}_WARNING",
        target_entity="WARNING",
        target_id=warning_id,
        details=f"Admin ID {payload.admin_id} đã {action_upper} cảnh báo cho Comment #{warning.comment_id}. Lý do: {payload.reason or 'Không có'}"
    )
    db.add(log_entry)
    db.commit()

    return {"message": f"Đã xử lý cảnh báo #{warning_id} thành công với trạng thái {action_upper}"}

# 4. API Lấy danh sách Tài khoản có Điểm rủi ro cao
@router.get("/high-risk-users", response_model=List[HighRiskUserResponse])
def get_high_risk_users(db: Session = Depends(get_db)):
    results = (
        db.query(
            User.user_id,
            User.username,
            User.display_name,
            User.status,
            RiskAssessment.risk_score,
            RiskAssessment.risk_level,
            RiskAssessment.total_violations
        )
        .join(RiskAssessment, User.user_id == RiskAssessment.user_id)
        .filter(RiskAssessment.risk_level.in_(["HIGH", "CRITICAL"]))
        .all()
    )
    return results

# 5. API Phạt / Khóa tài khoản Người dùng (Punish / Ban User)
@router.post("/users/{user_id}/punish")
def punish_user(user_id: int, payload: PunishUserRequest, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.user_id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Không tìm thấy người dùng!")

    action_map = {
        "WARNING": "warned",
        "RESTRICT_COMMENT": "restricted",
        "BAN_TEMPORARY": "banned",
        "BAN_PERMANENT": "banned",
        "UNBAN": "active"
    }

    new_status = action_map.get(payload.action_type.upper())
    if not new_status:
        raise HTTPException(status_code=400, detail="Loại hình xử lý không hợp lệ!")

    user.status = new_status

    # Ghi Nhật ký Admin
    log_entry = AuditLog(
        admin_id=payload.admin_id,
        action_name=payload.action_type.upper(),
        target_entity="USER",
        target_id=user_id,
        details=f"Xử lý tài khoản {user.username} -> Trạng thái mới: {new_status}. Lý do: {payload.reason}"
    )
    db.add(log_entry)
    db.commit()

    return {"message": f"Cập nhật trạng thái người dùng thành '{new_status}' thành công."}

# 6. API Lấy Nhật ký Quản trị (Audit Logs)
@router.get("/audit-logs", response_model=List[AuditLogResponse])
def get_audit_logs(db: Session = Depends(get_db)):
    logs = db.query(AuditLog).order_by(AuditLog.timestamp.desc()).all()
    return logs