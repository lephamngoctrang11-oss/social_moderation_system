from fastapi import Depends, FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pathlib import Path
from fastapi.staticfiles import StaticFiles

# Import các router từ thư mục api
from backend.app.api.auth_router import router as auth_router
from backend.app.api.comment_router import router as comment_router
from backend.app.api.admin_router import router as admin_router
from backend.app.api.admin_console_router import router as admin_console_router
from backend.app.core.admin_security import get_current_admin
from backend.app.api.user_auth_router import router as user_auth_router
from backend.app.api.user_feed_router import router as user_feed_router
from backend.app.api.user_interaction_router import router as user_interaction_router
from backend.app.api.user_social_router import router as user_social_router

app = FastAPI(title="Social Moderation System API")

# Cấu hình CORS để cho phép Flutter Web gọi API không bị lỗi "Failed to fetch"
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    # The Flutter client uses an Authorization bearer token, not cookies.
    # Disable credentialed CORS so wildcard development origins pass preflight.
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["Authorization", "Content-Type", "Accept"],
)

# Đăng ký các router vào ứng dụng chính
app.include_router(auth_router)
app.include_router(comment_router)
app.include_router(admin_router, prefix="/api/admin", dependencies=[Depends(get_current_admin)])
app.include_router(admin_console_router)
app.include_router(user_auth_router)
app.include_router(user_feed_router)
app.include_router(user_interaction_router)
app.include_router(user_social_router)

uploads_dir = Path(__file__).resolve().parents[1] / "uploads"
app.mount("/uploads", StaticFiles(directory=uploads_dir), name="uploads")
@app.get("/")
def root():
    return {"message": "Social Moderation Backend is running successfully!"}


