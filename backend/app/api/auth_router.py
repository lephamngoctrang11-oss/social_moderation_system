from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel
from backend.app.core.database import SessionLocal
from backend.app.models.moderation import AdminUser

router = APIRouter(prefix="/api/auth", tags=["Authentication & Roles"])

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

class LoginRequest(BaseModel):
    username: str
    password: str

@router.post("/login", summary="Đăng nhập hệ thống quản trị dành cho Admin")
def admin_login(data: LoginRequest, db: Session = Depends(get_db)):
    admin = db.query(AdminUser).filter(AdminUser.username == data.username).first()
    if not admin or admin.password_hash != data.password:  # (Thực tế nên dùng bcrypt hash)
        raise HTTPException(status_code=401, detail="Sai tên đăng nhập hoặc mật khẩu.")
    
    return {
        "status": "success",
        "message": "Đăng nhập thành công",
        "admin_id": admin.admin_id,
        "username": admin.username,
        "role": admin.role  # Phân quyền: admin, moderator,...
    }