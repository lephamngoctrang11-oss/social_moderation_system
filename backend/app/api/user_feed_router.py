from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import func, or_
from sqlalchemy.orm import Session

from backend.app.core.database import get_db
from backend.app.models.moderation import Comment, User, Video


router = APIRouter(prefix="/api/user", tags=["User Feed"])


def _relative_media_url(value: str | None) -> str | None:
    if not value:
        return None
    for origin in ("http://127.0.0.1:8000", "http://localhost:8000"):
        if value.startswith(origin + "/"):
            return value[len(origin):]
    return value


@router.get("/feed", summary="Danh sách video công khai cho trang chủ")
def get_public_feed(
    limit: int = Query(30, ge=1, le=100),
    db: Session = Depends(get_db),
):
    comment_counts = (
        db.query(Comment.video_id.label("video_id"), func.count(Comment.comment_id).label("total"))
        .filter(Comment.moderation_status == "APPROVED", Comment.deleted_at.is_(None))
        .group_by(Comment.video_id)
        .subquery()
    )

    rows = (
        db.query(
            Video,
            User.user_id.label("owner_id"),
            User.username.label("owner_username"),
            User.display_name.label("owner_display_name"),
            User.avatar_url.label("owner_avatar_url"),
            func.coalesce(comment_counts.c.total, 0).label("comments_count"),
        )
        .join(User, User.user_id == Video.owner_id)
        .outerjoin(comment_counts, comment_counts.c.video_id == Video.video_id)
        .filter(Video.status == "active", User.status != "banned")
        .order_by(Video.created_at.desc(), Video.video_id.desc())
        .limit(limit)
        .all()
    )

    return {
        "status": "success",
        "videos": [
            {
                "video_id": video.video_id,
                "title": video.title,
                "description": video.description,
                "video_url": _relative_media_url(video.video_url),
                "thumbnail_url": _relative_media_url(video.thumbnail_url),
                "duration": video.duration,
                "views_count": video.views_count,
                "likes_count": video.likes_count,
                "comments_count": comments_count,
                "created_at": video.created_at,
                "owner": {
                    "user_id": owner_id,
                    "username": owner_username,
                    "display_name": owner_display_name,
                    "avatar_url": _relative_media_url(owner_avatar_url),
                },
            }
            for video, owner_id, owner_username, owner_display_name, owner_avatar_url, comments_count in rows
        ],
    }


@router.get("/search", summary="Tìm kiếm video và người dùng công khai")
def search_public_content(
    q: str = Query(..., min_length=1, max_length=100),
    limit: int = Query(20, ge=1, le=50),
    db: Session = Depends(get_db),
):
    term = q.strip()
    if not term:
        return {"status": "success", "videos": [], "users": []}
    pattern = f"%{term}%"

    comment_counts = (
        db.query(Comment.video_id.label("video_id"), func.count(Comment.comment_id).label("total"))
        .filter(Comment.moderation_status == "APPROVED", Comment.deleted_at.is_(None))
        .group_by(Comment.video_id)
        .subquery()
    )
    video_rows = (
        db.query(Video, User, func.coalesce(comment_counts.c.total, 0).label("comments_count"))
        .join(User, User.user_id == Video.owner_id)
        .outerjoin(comment_counts, comment_counts.c.video_id == Video.video_id)
        .filter(
            Video.status == "active",
            User.status != "banned",
            or_(
                Video.title.ilike(pattern),
                Video.description.ilike(pattern),
                User.username.ilike(pattern),
                User.display_name.ilike(pattern),
            ),
        )
        .order_by(Video.created_at.desc(), Video.video_id.desc())
        .limit(limit)
        .all()
    )
    user_rows = (
        db.query(User)
        .filter(
            User.status != "banned",
            or_(User.username.ilike(pattern), User.display_name.ilike(pattern)),
        )
        .order_by(User.display_name, User.username)
        .limit(limit)
        .all()
    )

    return {
        "status": "success",
        "videos": [
            {
                "video_id": video.video_id,
                "title": video.title,
                "description": video.description,
                "video_url": _relative_media_url(video.video_url),
                "thumbnail_url": _relative_media_url(video.thumbnail_url),
                "duration": video.duration,
                "views_count": video.views_count,
                "likes_count": video.likes_count,
                "comments_count": comments_count,
                "created_at": video.created_at,
                "owner": {
                    "user_id": owner.user_id,
                    "username": owner.username,
                    "display_name": owner.display_name,
                    "avatar_url": _relative_media_url(owner.avatar_url),
                },
            }
            for video, owner, comments_count in video_rows
        ],
        "users": [
            {
                "user_id": user.user_id,
                "username": user.username,
                "display_name": user.display_name,
                "avatar_url": _relative_media_url(user.avatar_url),
            }
            for user in user_rows
        ],
    }


@router.get("/videos/{video_id}/comments", summary="Xem bình luận công khai của video")
def get_video_comments(
    video_id: int,
    limit: int = Query(100, ge=1, le=200),
    db: Session = Depends(get_db),
):
    video = db.query(Video).filter(Video.video_id == video_id, Video.status == "active").first()
    if video is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy video công khai.")

    rows = (
        db.query(Comment, User)
        .join(User, User.user_id == Comment.author_id)
        .filter(
            Comment.video_id == video_id,
            Comment.moderation_status == "APPROVED",
            Comment.deleted_at.is_(None),
            User.status != "banned",
        )
        .order_by(Comment.created_at.desc(), Comment.comment_id.desc())
        .limit(limit)
        .all()
    )
    return {
        "status": "success",
        "comments": [
            {
                "comment_id": comment.comment_id,
                "parent_comment_id": comment.parent_comment_id,
                "content": comment.content,
                "created_at": comment.created_at,
                "author": {
                    "user_id": author.user_id,
                    "username": author.username,
                    "display_name": author.display_name,
                    "avatar_url": _relative_media_url(author.avatar_url),
                },
            }
            for comment, author in rows
        ],
    }
