from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from backend.app.services.ai_service import ai_service
from backend.app.services.risk_engine import calculate_user_risk_score

router = APIRouter(prefix="/moderation", tags=["Moderation & AI"])

class CommentAnalysisRequest(BaseModel):
    comment_text: str

class UserRiskAssessmentRequest(BaseModel):
    user_id: int
    total_violations: int
    high_severity_count: int
    recent_toxic_comments: int

@router.post("/analyze-comment")
def analyze_comment(payload: CommentAnalysisRequest):
    if not payload.comment_text.strip():
        raise HTTPException(status_code=400, detail="Nội dung bình luận không được để trống")
    
    result = ai_service.analyze_text(payload.comment_text)
    return {
        "status": "success",
        "data": result
    }

@router.post("/evaluate-user-risk")
def evaluate_user_risk(payload: UserRiskAssessmentRequest):
    risk_assessment = calculate_user_risk_score(
        total_violations=payload.total_violations,
        high_severity_count=payload.high_severity_count,
        recent_toxic_comments=payload.recent_toxic_comments
    )
    return {
        "status": "success",
        "user_id": payload.user_id,
        "assessment": risk_assessment
    }