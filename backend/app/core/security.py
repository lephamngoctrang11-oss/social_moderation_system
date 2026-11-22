from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jose import JWTError, jwt
from sqlalchemy.orm import Session

from backend.app.core import settings
from backend.app.core.database import get_db
from backend.app.models.moderation import User


_bearer = HTTPBearer(auto_error=False)


def get_authenticated_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer),
    db: Session = Depends(get_db),
) -> User:
    unauthorized = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Vui lòng đăng nhập để tiếp tục.",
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
        if payload.get("type") != "user":
            raise unauthorized
        user_id = int(payload.get("sub", ""))
    except (JWTError, TypeError, ValueError):
        raise unauthorized

    user = db.query(User).filter(User.user_id == user_id).first()
    if user is None:
        raise unauthorized
    return user


def get_current_user(user: User = Depends(get_authenticated_user)) -> User:
    if user.status == "banned":
        raise HTTPException(status_code=403, detail="Tài khoản đã bị đưa vào danh sách đen.")
    return user
