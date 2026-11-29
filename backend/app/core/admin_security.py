from datetime import datetime, timedelta

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jose import JWTError, jwt
from sqlalchemy.orm import Session

from backend.app.core import settings
from backend.app.core.database import get_db
from backend.app.models.moderation import AdminUser


_bearer = HTTPBearer(auto_error=False)


def get_current_admin(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer),
    db: Session = Depends(get_db),
) -> AdminUser:
    unauthorized = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Vui lòng đăng nhập bằng tài khoản quản trị.",
        headers={"WWW-Authenticate": "Bearer"},
    )
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise unauthorized

    try:
        payload = jwt.decode(
            credentials.credentials,
            settings.SECRET_KEY,
            algorithms=["HS256"],
        )
        if payload.get("type") != "admin":
            raise unauthorized
        admin_id = int(payload.get("sub", ""))
    except (JWTError, TypeError, ValueError):
        raise unauthorized

    admin = db.query(AdminUser).filter(AdminUser.admin_id == admin_id).first()
    if admin is None:
        raise unauthorized
    return admin


def create_admin_access_token(admin: AdminUser) -> tuple[str, int]:
    expires_in = settings.ACCESS_TOKEN_MINUTES * 60
    expires_at = datetime.utcnow() + timedelta(seconds=expires_in)
    token = jwt.encode(
        {
            "sub": str(admin.admin_id),
            "type": "admin",
            "role": admin.role,
            "exp": expires_at,
        },
        settings.SECRET_KEY,
        algorithm="HS256",
    )
    return token, expires_in
