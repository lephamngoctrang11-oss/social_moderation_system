from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import func
from sqlalchemy.orm import Session

from backend.app.core.database import get_db
from backend.app.core.security import get_authenticated_user, get_current_user
from backend.app.models.moderation import (
    AIAnalysis,
    Comment,
    PointsLedger,
    SavedVideo,
    User,
    UserNotification,
    Video,
    VideoLike,
    UserFollow,
)


router = APIRouter(prefix="/api/user", tags=["User Interactions"])


def _ensure_public_video(db: Session, video_id: int) -> Video:
    video = db.query(Video).filter(
        Video.video_id == video_id,
        Video.status == "active",
    ).first()
    if video is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy video công khai.")
    return video


def _video_payload(db: Session, video: Video) -> dict:
    owner = db.query(User).filter(User.user_id == video.owner_id).first()
    comments_count = (
        db.query(func.count(Comment.comment_id))
        .filter(
            Comment.video_id == video.video_id,
            Comment.moderation_status == "APPROVED",
            Comment.deleted_at.is_(None),
        )
        .scalar()
        or 0
    )
    return {
        "video_id": video.video_id,
        "title": video.title,
        "description": video.description,
        "video_url": video.video_url,
        "thumbnail_url": video.thumbnail_url,
        "duration": video.duration,
        "views_count": video.views_count,
        "likes_count": video.likes_count,
        "comments_count": comments_count,
        "status": video.status,
        "created_at": video.created_at,
        "owner": {
            "user_id": owner.user_id,
            "username": owner.username,
            "display_name": owner.display_name,
            "avatar_url": owner.avatar_url,
        } if owner else None,
    }


@router.get("/me/profile", summary="Thông tin và thống kê hồ sơ người dùng hiện tại")
def get_my_profile(
    db: Session = Depends(get_db),
    user: User = Depends(get_authenticated_user),
):
    own_videos = db.query(Video).filter(
        Video.owner_id == user.user_id,
        Video.status != "banned",
    )
    return {
        "status": "success",
        "user": {
            "user_id": user.user_id,
            "username": user.username,
            "display_name": user.display_name,
            "email": user.email,
            "avatar_url": user.avatar_url,
            "status": user.status,
            "account_score": user.account_score,
        },
        "stats": {
            "videos_count": own_videos.count(),
            "likes_count": own_videos.with_entities(func.coalesce(func.sum(Video.likes_count), 0)).scalar() or 0,
            "views_count": own_videos.with_entities(func.coalesce(func.sum(Video.views_count), 0)).scalar() or 0,
        },
    }


@router.get("/me/profile/videos", summary="Video do tài khoản hiện tại đăng")
def get_my_uploaded_videos(
    limit: int = Query(100, ge=1, le=200),
    db: Session = Depends(get_db),
    user: User = Depends(get_authenticated_user),
):
    videos = (
        db.query(Video)
        .filter(Video.owner_id == user.user_id, Video.status != "banned")
        .order_by(Video.created_at.desc(), Video.video_id.desc())
        .limit(limit)
        .all()
    )
    return {"status": "success", "videos": [_video_payload(db, video) for video in videos]}


@router.post("/videos/{video_id}/like", summary="Thích video")
def like_video(
    video_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    video = _ensure_public_video(db, video_id)
    existing = db.query(VideoLike).filter_by(user_id=user.user_id, video_id=video_id).first()
    points_earned = 0
    if existing is None:
        db.add(VideoLike(user_id=user.user_id, video_id=video_id))
        video.likes_count = (video.likes_count or 0) + 1
        prior_reward = db.query(PointsLedger).filter_by(
            user_id=user.user_id,
            action_type="LIKE_REWARD",
            reference_id=video_id,
        ).first()
        if prior_reward is None:
            points_earned = min(5, max(0, 1000 - (user.account_score or 0)))
            if points_earned:
                user.account_score = (user.account_score or 0) + points_earned
                db.add(PointsLedger(
                    user_id=user.user_id,
                    points_delta=points_earned,
                    action_type="LIKE_REWARD",
                    reference_id=video_id,
                    description="Thích video lần đầu",
                ))
        db.commit()
        db.refresh(video)
    return {
        "status": "success",
        "is_liked": True,
        "likes_count": video.likes_count,
        "points_earned": points_earned,
        "account_score": user.account_score,
    }


@router.delete("/videos/{video_id}/like", summary="Bỏ thích video")
def unlike_video(
    video_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    video = _ensure_public_video(db, video_id)
    existing = db.query(VideoLike).filter_by(user_id=user.user_id, video_id=video_id).first()
    if existing is not None:
        db.delete(existing)
        video.likes_count = max(0, (video.likes_count or 0) - 1)
        db.commit()
        db.refresh(video)
    return {"status": "success", "is_liked": False, "likes_count": video.likes_count}


@router.post("/videos/{video_id}/save", summary="Lưu video")
def save_video(
    video_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    _ensure_public_video(db, video_id)
    existing = db.query(SavedVideo).filter_by(user_id=user.user_id, video_id=video_id).first()
    if existing is None:
        db.add(SavedVideo(user_id=user.user_id, video_id=video_id))
        db.commit()
    return {"status": "success", "is_saved": True}


@router.delete("/videos/{video_id}/save", summary="Bỏ lưu video")
def unsave_video(
    video_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    existing = db.query(SavedVideo).filter_by(user_id=user.user_id, video_id=video_id).first()
    if existing is not None:
        db.delete(existing)
        db.commit()
    return {"status": "success", "is_saved": False}


@router.get("/me/interactions", summary="Lấy trạng thái thích và lưu của tài khoản")
def get_my_interactions(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    liked = db.query(VideoLike.video_id).filter(VideoLike.user_id == user.user_id).all()
    saved = db.query(SavedVideo.video_id).filter(SavedVideo.user_id == user.user_id).all()
    followed = db.query(UserFollow.followed_id).filter(UserFollow.follower_id == user.user_id).all()
    return {
        "liked_video_ids": [row.video_id for row in liked],
        "saved_video_ids": [row.video_id for row in saved],
        "followed_user_ids": [row.followed_id for row in followed],
    }


@router.get("/me/videos", summary="Danh sách video đã thích hoặc đã lưu")
def get_my_videos(
    collection: str = Query(..., pattern="^(liked|saved)$"),
    db: Session = Depends(get_db),
    user: User = Depends(get_authenticated_user),
):
    relation = VideoLike if collection == "liked" else SavedVideo
    rows = (
        db.query(Video)
        .join(relation, relation.video_id == Video.video_id)
        .filter(
            relation.user_id == user.user_id,
            Video.status == "active",
        )
        .order_by(relation.created_at.desc())
        .all()
    )
    return {"status": "success", "collection": collection, "videos": [_video_payload(db, video) for video in rows]}


@router.delete("/comments/{comment_id}", summary="Xóa bình luận của chính mình")
def delete_own_comment(
    comment_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_authenticated_user),
):
    comment = db.query(Comment).filter(
        Comment.comment_id == comment_id,
        Comment.author_id == user.user_id,
        Comment.deleted_at.is_(None),
    ).first()
    if comment is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy bình luận của bạn.")
    from datetime import datetime
    deleted_at = datetime.utcnow()
    comment.deleted_at = deleted_at
    # Removing a root also removes its replies so the one-level thread does
    # not leave orphaned replies that can no longer be displayed.
    if comment.parent_comment_id is None:
        db.query(Comment).filter(
            Comment.parent_comment_id == comment.comment_id,
            Comment.deleted_at.is_(None),
        ).update({Comment.deleted_at: deleted_at}, synchronize_session=False)
    db.commit()
    comments_count = (
        db.query(func.count(Comment.comment_id))
        .filter(
            Comment.video_id == comment.video_id,
            Comment.moderation_status == "APPROVED",
            Comment.deleted_at.is_(None),
        )
        .scalar()
        or 0
    )
    return {
        "status": "success",
        "message": "Đã xóa bình luận.",
        "comments_count": comments_count,
    }


@router.get("/me/points", summary="Điểm tài khoản và nhiệm vụ nhận điểm")
def get_my_points(
    db: Session = Depends(get_db),
    user: User = Depends(get_authenticated_user),
):
    history = (
        db.query(PointsLedger)
        .filter(PointsLedger.user_id == user.user_id)
        .order_by(PointsLedger.created_at.desc())
        .limit(50)
        .all()
    )
    return {
        "status": "success",
        "account_score": user.account_score,
        "score_limit": 1000,
        "tasks": [
            {"action": "LIKE_REWARD", "points": 5, "description": "Thích một video lần đầu"},
            {"action": "GOOD_COMMENT_REWARD", "points": 10, "description": "Đăng một bình luận được AI đánh giá tốt"},
        ],
        "history": [
            {
                "points_delta": row.points_delta,
                "action_type": row.action_type,
                "description": row.description,
                "created_at": row.created_at,
            }
            for row in history
        ],
    }


@router.get("/me/flagged-comments", summary="Xem lại các bình luận bị AI gắn cờ")
def get_my_flagged_comments(
    limit: int = Query(100, ge=1, le=200),
    db: Session = Depends(get_db),
    user: User = Depends(get_authenticated_user),
):
    rows = (
        db.query(Comment, AIAnalysis, Video.title)
        .join(AIAnalysis, AIAnalysis.comment_id == Comment.comment_id)
        .join(Video, Video.video_id == Comment.video_id)
        .filter(
            Comment.author_id == user.user_id,
            Comment.deleted_at.is_(None),
            AIAnalysis.is_flagged == 1,
        )
        .order_by(Comment.created_at.desc())
        .limit(limit)
        .all()
    )
    return {
        "status": "success",
        "comments": [
            {
                "comment_id": comment.comment_id,
                "video_id": comment.video_id,
                "video_title": video_title,
                "content": comment.content,
                "moderation_status": comment.moderation_status,
                "predicted_label": analysis.predicted_label,
                "points_delta": analysis.account_score_delta,
                "created_at": comment.created_at,
            }
            for comment, analysis, video_title in rows
        ],
    }


@router.get("/me/notifications", summary="Thông báo kiểm duyệt của tài khoản")
def get_my_notifications(
    limit: int = Query(50, ge=1, le=100),
    db: Session = Depends(get_db),
    user: User = Depends(get_authenticated_user),
):
    unread_count = (
        db.query(func.count(UserNotification.notification_id))
        .filter(
            UserNotification.user_id == user.user_id,
            UserNotification.is_read == 0,
        )
        .scalar()
        or 0
    )
    rows = (
        db.query(UserNotification)
        .filter(UserNotification.user_id == user.user_id)
        .order_by(UserNotification.created_at.desc())
        .limit(limit)
        .all()
    )
    return {
        "status": "success",
        "unread_count": unread_count,
        "notifications": [
            {
                "notification_id": item.notification_id,
                "comment_id": item.comment_id,
                "title": item.title,
                "message": item.message,
                "is_read": item.is_read,
                "created_at": item.created_at,
            }
            for item in rows
        ],
    }


@router.post("/me/notifications/{notification_id}/read", summary="Đánh dấu thông báo đã đọc")
def mark_notification_read(
    notification_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_authenticated_user),
):
    item = db.query(UserNotification).filter_by(
        notification_id=notification_id,
        user_id=user.user_id,
    ).first()
    if item is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy thông báo.")
    item.is_read = True
    db.commit()
    return {"status": "success"}

