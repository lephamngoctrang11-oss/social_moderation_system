from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from backend.app.api.v1.moderation import router as moderation_router

app = FastAPI(
    title="Social Media Moderation API",
    description="Hệ thống Quản trị và Hỗ trợ Kiểm duyệt Bình luận Độc hại bằng AI",
    version="1.0.0"
)

# Cấu hình CORS chấp nhận MỌI Origin (localhost, 127.0.0.1, mọi port)
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r".*",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(moderation_router, prefix="/api/v1")

@app.get("/")
def root():
    return {
        "system": "Social Media Moderation API",
        "status": "running",
        "docs_url": "/docs"
    }