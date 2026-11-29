import hmac

from fastapi import APIRouter, Depends, HTTPException
from passlib.context import CryptContext
from pydantic import BaseModel, Field, field_validator
from sqlalchemy.orm import Session

from backend.app.core.admin_security import create_admin_access_token
from backend.app.core.database import get_db
from backend.app.models.moderation import AdminUser

router = APIRouter(prefix="/api/auth", tags=["Authentication & Roles"])
password_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

class LoginRequest(BaseModel):
    username: str = Field(min_length=1, max_length=50)
    password: str = Field(min_length=1, max_length=256)

    @field_validator("password")
    @classmethod
    def bcrypt_byte_limit(cls, value: str) -> str:
        if len(value.encode("utf-8")) > 72:
            raise ValueError("Mật khẩu vượt quá giới hạn bcrypt 72 byte.")
        return value

@router.post("/login", summary="Đăng nhập hệ thống quản trị dành cho Admin")
def admin_login(data: LoginRequest, db: Session = Depends(get_db)):
    admin = db.query(AdminUser).filter(AdminUser.username == data.username.strip()).first()
    if not admin or not admin.password_hash:
        raise HTTPException(status_code=401, detail="Sai tên đăng nhập hoặc mật khẩu.")

    stored_hash = admin.password_hash
    try:
        if password_context.identify(stored_hash):
            valid = password_context.verify(data.password, stored_hash)
        else:
            # Upgrade legacy demo rows that stored the password as plain text.
            valid = hmac.compare_digest(stored_hash, data.password)
            if valid:
                admin.password_hash = password_context.hash(data.password)
                db.commit()
    except (ValueError, TypeError):
        valid = False
    if not valid:
        raise HTTPException(status_code=401, detail="Sai tên đăng nhập hoặc mật khẩu.")

    access_token, expires_in = create_admin_access_token(admin)
    
    return {
        "status": "success",
        "message": "Đăng nhập thành công",
        "access_token": access_token,
        "token_type": "bearer",
        "expires_in": expires_in,
        "admin_id": admin.admin_id,
        "username": admin.username,
        "role": admin.role  # Phân quyền: admin, moderator,...
    }
