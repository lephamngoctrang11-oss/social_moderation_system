import hashlib
import hmac
import secrets
from datetime import datetime, timedelta
from typing import Any

from fastapi import APIRouter, Depends, HTTPException
from jose import jwt
from passlib.context import CryptContext
from pydantic import BaseModel, EmailStr, Field, field_validator
from sqlalchemy import func, or_
from sqlalchemy.orm import Session

from backend.app.core import settings
from backend.app.core.database import get_db
from backend.app.models.moderation import User, UserEmailOTP
from backend.app.services.email_service import send_registration_otp


router = APIRouter(prefix="/api/user/auth", tags=["User Authentication"])
password_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
DEFAULT_AVATAR = "/uploads/avatars/avata1.jpg"
OTP_LIFETIME = timedelta(minutes=10)
OTP_RESEND_COOLDOWN = timedelta(seconds=60)
OTP_MAX_ATTEMPTS = 5


class RegisterRequest(BaseModel):
    email: EmailStr
    username: str = Field(min_length=3, max_length=50, pattern=r"^[A-Za-z0-9_.-]+$")
    display_name: str = Field(min_length=1, max_length=100)
    password: str = Field(min_length=8, max_length=256)

    @field_validator("username", "display_name", mode="before")
    @classmethod
    def trim_text(cls, value: Any) -> Any:
        return value.strip() if isinstance(value, str) else value

    @field_validator("password")
    @classmethod
    def bcrypt_password_limit(cls, value: str) -> str:
        if len(value.encode("utf-8")) > 72:
            raise ValueError("Mật khẩu tối đa 72 byte khi mã hóa UTF-8.")
        return value


class VerifyOTPRequest(BaseModel):
    email: EmailStr
    code: str = Field(min_length=6, max_length=6, pattern=r"^\d{6}$")


class UserLoginRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1, max_length=256)

    @field_validator("password")
    @classmethod
    def bcrypt_password_limit(cls, value: str) -> str:
        if len(value.encode("utf-8")) > 72:
            raise ValueError("Mật khẩu tối đa 72 byte khi mã hóa UTF-8.")
        return value


def _normalized_email(email: str) -> str:
    return email.strip().lower()


def _otp_digest(email: str, code: str) -> str:
    message = f"{_normalized_email(email)}:{code}".encode("utf-8")
    return hmac.new(settings.OTP_PEPPER.encode("utf-8"), message, hashlib.sha256).hexdigest()


def _access_token(user: User) -> str:
    now = datetime.utcnow()
    claims = {
        "sub": str(user.user_id),
        "email": user.email,
        "type": "user",
        "iat": now,
        "exp": now + timedelta(minutes=settings.ACCESS_TOKEN_MINUTES),
    }
    return jwt.encode(claims, settings.SECRET_KEY, algorithm="HS256")


def _user_response(user: User) -> dict:
    return {
        "user_id": user.user_id,
        "username": user.username,
        "display_name": user.display_name,
        "email": user.email,
        "avatar_url": user.avatar_url or DEFAULT_AVATAR,
        "status": user.status,
    }


@router.post("/register", summary="Đăng ký và gửi mã OTP đến email")
def register_user(data: RegisterRequest, db: Session = Depends(get_db)):
    email = _normalized_email(str(data.email))
    username = data.username.strip()

    existing = db.query(User).filter(
        or_(func.lower(User.email) == email, func.lower(User.username) == username.lower())
    ).first()
    if existing:
        raise HTTPException(status_code=409, detail="Email hoặc tên đăng nhập đã được sử dụng.")

    pending = db.query(UserEmailOTP).filter(UserEmailOTP.email == email).first()
    now = datetime.utcnow()
    if pending and now - pending.updated_at < OTP_RESEND_COOLDOWN:
        raise HTTPException(status_code=429, detail="Vui lòng chờ 60 giây trước khi yêu cầu mã mới.")

    code = f"{secrets.randbelow(1_000_000):06d}"
    send_registration_otp(email, code)

    otp_values = {
        "email": email,
        "username": username,
        "display_name": data.display_name.strip(),
        "password_hash": password_context.hash(data.password),
        "code_hash": _otp_digest(email, code),
        "expires_at": now + OTP_LIFETIME,
        "attempts": 0,
        "updated_at": now,
    }
    if pending:
        for key, value in otp_values.items():
            setattr(pending, key, value)
    else:
        db.add(UserEmailOTP(**otp_values))
    db.commit()

    return {"status": "success", "message": "Mã OTP đã được gửi đến email.", "email": email}


@router.post("/verify-otp", summary="Xác minh email và hoàn tất đăng ký")
def verify_registration_otp(data: VerifyOTPRequest, db: Session = Depends(get_db)):
    email = _normalized_email(str(data.email))
    pending = db.query(UserEmailOTP).filter(UserEmailOTP.email == email).first()
    if not pending:
        raise HTTPException(status_code=404, detail="Không tìm thấy yêu cầu đăng ký. Hãy đăng ký lại.")
    if pending.expires_at < datetime.utcnow():
        db.delete(pending)
        db.commit()
        raise HTTPException(status_code=400, detail="Mã OTP đã hết hạn. Hãy đăng ký lại để nhận mã mới.")
    if pending.attempts >= OTP_MAX_ATTEMPTS:
        raise HTTPException(status_code=429, detail="Bạn đã nhập sai OTP quá số lần cho phép. Hãy đăng ký lại.")

    if not hmac.compare_digest(pending.code_hash, _otp_digest(email, data.code)):
        pending.attempts += 1
        db.commit()
        raise HTTPException(status_code=400, detail="Mã OTP không chính xác.")

    existing = db.query(User).filter(
        or_(func.lower(User.email) == email, func.lower(User.username) == pending.username.lower())
    ).first()
    if existing:
        db.delete(pending)
        db.commit()
        raise HTTPException(status_code=409, detail="Email hoặc tên đăng nhập đã được sử dụng.")

    user = User(
        email=email,
        username=pending.username,
        display_name=pending.display_name,
        password_hash=pending.password_hash,
        email_verified=True,
        avatar_url=DEFAULT_AVATAR,
        status="active",
    )
    db.add(user)
    db.delete(pending)
    db.commit()
    db.refresh(user)

    return {
        "status": "success",
        "message": "Email đã xác minh, tài khoản được tạo thành công.",
        "access_token": _access_token(user),
        "token_type": "bearer",
        "user": _user_response(user),
    }


@router.post("/login", summary="Đăng nhập user bằng email và mật khẩu")
def login_user(data: UserLoginRequest, db: Session = Depends(get_db)):
    email = _normalized_email(str(data.email))
    user = db.query(User).filter(func.lower(User.email) == email).first()
    if not user or not user.password_hash or not password_context.verify(data.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Email hoặc mật khẩu không chính xác.")
    if not user.email_verified:
        raise HTTPException(status_code=403, detail="Email chưa được xác minh.")
    if user.status == "banned":
        raise HTTPException(status_code=403, detail="Tài khoản đã bị khóa.")

    return {
        "status": "success",
        "message": "Đăng nhập thành công.",
        "access_token": _access_token(user),
        "token_type": "bearer",
        "user": _user_response(user),
    }

