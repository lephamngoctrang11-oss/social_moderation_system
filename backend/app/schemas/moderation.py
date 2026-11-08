from pydantic import BaseModel
from datetime import datetime
from typing import Optional, List

# --- Request Schemas ---
class AnalyzeCommentRequest(BaseModel):
    comment_text: str

class ProcessWarningRequest(BaseModel):
    admin_id: int
    action: str  # "APPROVED" (Duyệt phạt) hoặc "REJECTED" (Bỏ qua)
    reason: Optional[str] = None

class PunishUserRequest(BaseModel):
    admin_id: int
    action_type: str  # 'WARNING', 'RESTRICT_COMMENT', 'BAN_TEMPORARY', 'BAN_PERMANENT', 'UNBAN'
    reason: str

# --- Response Schemas ---
class PendingWarningResponse(BaseModel):
    warning_id: int
    comment_id: int
    author_name: str
    comment_content: str
    parent_comment_id: Optional[int] = None
    predicted_label: str
    toxic_score: float
    confidence: float
    priority: str
    status: str
    created_at: datetime

    class Config:
        from_attributes = True

class HighRiskUserResponse(BaseModel):
    user_id: int
    username: str
    display_name: str
    status: str
    risk_score: float
    risk_level: str
    total_violations: int

    class Config:
        from_attributes = True

class AuditLogResponse(BaseModel):
    log_id: int
    admin_id: int
    action_name: str
    target_entity: str
    target_id: int
    details: Optional[str]
    timestamp: datetime

    class Config:
        from_attributes = True