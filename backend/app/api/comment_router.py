from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from pydantic import BaseModel
from datetime import datetime

from backend.app.core.database import SessionLocal
from backend.app.models.moderation import Comment, AIAnalysis, RiskAssessment, Warning
from backend.app.services.ai_service import ai_service

router = APIRouter(prefix="/api/comments", tags=["Comments & AI Analysis"])

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

class CommentCreateRequest(BaseModel):
    video_id: int
    author_id: int
    content: str

@router.post("/", summary="Người dùng đăng bình luận -> AI phân tích real-time")
def create_comment_and_analyze(data: CommentCreateRequest, db: Session = Depends(get_db)):
    # 1. Gọi AI service phân tích nội dung
    ai_result = ai_service.analyze_text(data.content)

    # 2. Lưu bình luận vào CSDL
    new_comment = Comment(
        video_id=data.video_id,
        author_id=data.author_id,
        content=data.content,
        created_at=datetime.utcnow()
    )
    db.add(new_comment)
    db.commit()
    db.refresh(new_comment)

    # 3. Lưu kết quả phân tích AI
    new_analysis = AIAnalysis(
        comment_id=new_comment.comment_id,
        predicted_label=ai_result["label"],
        toxic_score=ai_result["toxic_score"],
        confidence=ai_result["confidence"],
        is_flagged=ai_result["is_flagged"],
        analyzed_at=datetime.utcnow()
    )
    db.add(new_analysis)
    db.commit()
    db.refresh(new_analysis)

    # 4. Nếu vi phạm, đẩy vào hàng chờ cảnh cáo (Warnings) và tăng điểm rủi ro user
    if ai_result["is_flagged"]:
        priority = "HIGH" if ai_result["toxic_score"] > 0.8 else "MEDIUM"
        
        new_warning = Warning(
            comment_id=new_comment.comment_id,
            user_id=data.author_id,
            analysis_id=new_analysis.analysis_id,
            priority=priority,
            status="PENDING",
            created_at=datetime.utcnow()
        )
        db.add(new_warning)
        
        # Cập nhật điểm rủi ro tài khoản
        risk_record = db.query(RiskAssessment).filter(RiskAssessment.user_id == data.author_id).first()
        if risk_record:
            risk_record.total_violations += 1
            risk_record.risk_score = min(100.0, risk_record.risk_score + 15.0)
            risk_record.risk_level = "CRITICAL" if risk_record.risk_score > 80 else "HIGH"
            risk_record.last_evaluated_at = datetime.utcnow()
        else:
            new_risk = RiskAssessment(
                user_id=data.author_id,
                risk_score=25.0,
                risk_level="MEDIUM",
                total_violations=1,
                last_evaluated_at=datetime.utcnow()
            )
            db.add(new_risk)
            
        db.commit()

    return {
        "status": "success",
        "message": "Bình luận đã được xử lý",
        "comment_id": new_comment.comment_id,
        "ai_analysis": ai_result,
        "flagged": ai_result["is_flagged"]
    }