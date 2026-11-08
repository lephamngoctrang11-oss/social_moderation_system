from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from backend.app.core.database import SessionLocal
from backend.app.models.moderation import User, RiskAssessment

router = APIRouter(prefix="/api/users", tags=["Users & Risk Management"])

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

@router.get("/", summary="Lấy danh sách tài khoản người dùng và điểm rủi ro")
def get_all_users_with_risk(db: Session = Depends(get_db)):
    records = db.query(RiskAssessment, User)\
        .join(User, RiskAssessment.user_id == User.user_id)\
        .all()
    
    return [{
        "user_id": user.user_id,
        "username": user.username,
        "display_name": user.display_name,
        "account_status": user.status,
        "risk_score": risk.risk_score,
        "risk_level": risk.risk_level,
        "total_violations": risk.total_violations
    } for risk, user in records]