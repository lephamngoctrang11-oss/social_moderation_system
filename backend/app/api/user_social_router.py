from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import case, func, or_
from sqlalchemy.orm import Session

from backend.app.core.database import get_db
from backend.app.core.security import get_authenticated_user, get_current_user
from backend.app.models.moderation import Comment, DirectMessage, User, UserFollow, Video, VideoView

router = APIRouter(prefix="/api/user", tags=["User Social"])


class SendMessageBody(BaseModel):
    recipient_id: int
    video_id: int | None = None
    message_text: str | None = Field(default=None, max_length=2000)


def _public_user(user: User) -> dict:
    return {"user_id": user.user_id, "username": user.username, "display_name": user.display_name, "avatar_url": user.avatar_url}


@router.post("/users/{target_id}/follow")
def follow_user(target_id: int, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    target = db.query(User).filter(User.user_id == target_id, User.status != "banned").first()
    if target is None:
        raise HTTPException(404, "Không tìm thấy tài khoản.")
    if target_id == user.user_id:
        raise HTTPException(400, "Bạn không thể tự theo dõi mình.")
    exists = db.query(UserFollow).filter_by(follower_id=user.user_id, followed_id=target_id).first()
    if exists is None:
        db.add(UserFollow(follower_id=user.user_id, followed_id=target_id))
        db.commit()
    return {"status": "success", "is_following": True}


@router.delete("/users/{target_id}/follow")
def unfollow_user(target_id: int, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    relation = db.query(UserFollow).filter_by(follower_id=user.user_id, followed_id=target_id).first()
    if relation is not None:
        db.delete(relation)
        db.commit()
    return {"status": "success", "is_following": False}


@router.get("/me/following")
def get_following(db: Session = Depends(get_db), user: User = Depends(get_authenticated_user)):
    rows = db.query(User).join(UserFollow, UserFollow.followed_id == User.user_id).filter(UserFollow.follower_id == user.user_id, User.status != "banned").order_by(UserFollow.created_at.desc()).all()
    return {"users": [_public_user(row) for row in rows]}


@router.get("/following/feed")
def get_following_feed(db: Session = Depends(get_db), user: User = Depends(get_authenticated_user)):
    followed_ids = db.query(UserFollow.followed_id).filter(UserFollow.follower_id == user.user_id).subquery()
    rows = db.query(Video).filter(Video.owner_id.in_(followed_ids), Video.status == "active").order_by(Video.created_at.desc()).limit(100).all()
    return {"videos": [_feed_item(db, row) for row in rows]}


def _feed_item(db: Session, video: Video) -> dict:
    return _video_payload(db, video)

@router.get("/recommendations")
def get_recommendations(db: Session = Depends(get_db), user: User = Depends(get_authenticated_user)):
    """Return unwatched active videos first, preferring followed creators; reshuffle after exhaustion."""
    watched = db.query(VideoView.video_id).filter(VideoView.user_id == user.user_id).subquery()
    followed = db.query(UserFollow.followed_id).filter(UserFollow.follower_id == user.user_id).subquery()
    unseen = db.query(Video).filter(Video.status == "active", Video.owner_id != user.user_id, ~Video.video_id.in_(watched)).order_by(
        case((Video.owner_id.in_(followed), 0), else_=1), Video.created_at.desc(), Video.video_id.desc()
    ).limit(100).all()
    if unseen:
        return {"videos": [_video_payload(db, video) for video in unseen], "cycle_reset": False}
    from sqlalchemy import text
    random_rows = db.query(Video).filter(Video.status == "active", Video.owner_id != user.user_id).order_by(text("NEWID()")).limit(100).all()
    return {"videos": [_video_payload(db, video) for video in random_rows], "cycle_reset": True}


def _video_payload(db: Session, video: Video) -> dict:
    owner = db.query(User).filter(User.user_id == video.owner_id).first()
    comments = db.query(func.count(Comment.comment_id)).filter(Comment.video_id == video.video_id, Comment.moderation_status == "APPROVED", Comment.deleted_at.is_(None)).scalar() or 0
    return {"video_id": video.video_id, "title": video.title, "description": video.description, "video_url": video.video_url, "thumbnail_url": video.thumbnail_url, "duration": video.duration, "views_count": video.views_count, "likes_count": video.likes_count, "comments_count": comments, "owner": _public_user(owner) if owner else {}}
@router.post("/videos/{video_id}/view")
def record_video_view(video_id: int, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    video = db.query(Video).filter(Video.video_id == video_id, Video.status == "active").first()
    if video is None:
        raise HTTPException(404, "Không tìm thấy video công khai.")
    existing = db.query(VideoView).filter_by(user_id=user.user_id, video_id=video_id).first()
    if existing is None:
        db.add(VideoView(user_id=user.user_id, video_id=video_id))
        video.views_count = (video.views_count or 0) + 1
        db.commit()
        db.refresh(video)
    return {"status": "success", "views_count": video.views_count, "counted": existing is None}


@router.get("/me/message-contacts")
def message_contacts(db: Session = Depends(get_db), user: User = Depends(get_authenticated_user)):
    relations = db.query(UserFollow).filter(or_(UserFollow.follower_id == user.user_id, UserFollow.followed_id == user.user_id)).all()
    ids = {row.followed_id if row.follower_id == user.user_id else row.follower_id for row in relations}
    rows = db.query(User).filter(User.user_id.in_(ids), User.status != "banned").order_by(User.display_name, User.username).all() if ids else []
    return {"users": [_public_user(row) for row in rows]}

@router.post("/me/messages")
def send_message(body: SendMessageBody, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    allowed = db.query(UserFollow.follow_id).filter(or_(
        (UserFollow.follower_id == user.user_id) & (UserFollow.followed_id == body.recipient_id),
        (UserFollow.follower_id == body.recipient_id) & (UserFollow.followed_id == user.user_id),
    )).first()
    recipient = db.query(User).filter(User.user_id == body.recipient_id, User.status != "banned").first()
    if recipient is None:
        raise HTTPException(404, "Không tìm thấy người nhận.")
    if allowed is None:
        raise HTTPException(403, "Chỉ có thể gửi video cho tài khoản có quan hệ theo dõi với bạn.")
    if body.video_id is not None and db.query(Video.video_id).filter(Video.video_id == body.video_id, Video.status == "active").first() is None:
        raise HTTPException(404, "Video không còn công khai.")
    if not body.video_id and not (body.message_text or "").strip():
        raise HTTPException(400, "Tin nhắn đang trống.")
    item = DirectMessage(sender_id=user.user_id, recipient_id=body.recipient_id, video_id=body.video_id, message_text=(body.message_text or "").strip() or None)
    db.add(item)
    db.commit()
    return {"status": "success", "message_id": item.message_id}


@router.get("/me/messages")
def get_messages(db: Session = Depends(get_db), user: User = Depends(get_authenticated_user)):
    rows = db.query(DirectMessage).filter(or_(DirectMessage.sender_id == user.user_id, DirectMessage.recipient_id == user.user_id)).order_by(DirectMessage.created_at.desc()).limit(100).all()
    ids = {x.sender_id for x in rows} | {x.recipient_id for x in rows}
    people = {x.user_id: _public_user(x) for x in db.query(User).filter(User.user_id.in_(ids)).all()} if ids else {}
    videos = {x.video_id: x for x in db.query(Video).filter(Video.video_id.in_([m.video_id for m in rows if m.video_id is not None])).all()} if any(m.video_id is not None for m in rows) else {}
    result = []
    for item in rows:
        video = videos.get(item.video_id)
        result.append({"message_id": item.message_id, "sender": people.get(item.sender_id), "recipient": people.get(item.recipient_id), "video": _feed_item(db, video) if video else None, "message_text": item.message_text, "created_at": item.created_at})
    return {"messages": result}






