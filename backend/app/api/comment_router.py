from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import func
from sqlalchemy.orm import Session

from backend.app.core.database import get_db
from backend.app.core.security import get_current_user
from backend.app.models.moderation import AIAnalysis, Comment, User, UserNotification, Video
from backend.app.services.comment_moderation_service import create_moderated_comment


router = APIRouter(prefix="/api/comments", tags=["Comments & AI Analysis"])


class CommentCreateRequest(BaseModel):
    video_id: int
    content: str = Field(min_length=1, max_length=5000)
    parent_comment_id: int | None = None
    # Accepted for old clients but never used to identify the author.
    author_id: int | None = None


@router.post("/", summary="Đăng bình luận, xác thực user và kiểm duyệt AI tức thời")
def create_comment_and_analyze(
    data: CommentCreateRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    content = data.content.strip()
    if not content:
        raise HTTPException(status_code=422, detail="Nội dung bình luận không được để trống.")
    if user.status == "restricted":
        raise HTTPException(status_code=403, detail="Tài khoản đang bị hạn chế bình luận.")

    video = db.query(Video).filter(Video.video_id == data.video_id, Video.status == "active").first()
    if video is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy video công khai.")

    parent = None
    if data.parent_comment_id is not None:
        parent = db.query(Comment).filter(
            Comment.comment_id == data.parent_comment_id,
            Comment.video_id == video.video_id,
            Comment.moderation_status == "APPROVED",
            Comment.deleted_at.is_(None),
        ).first()
        if parent is None:
            raise HTTPException(status_code=404, detail="Không tìm thấy bình luận để trả lời.")
        # Keep a flat thread: replying to a reply still attaches to its root
        # comment; the addressed username is included in the reply content.
        if parent.parent_comment_id is not None:
            parent = db.query(Comment).filter(
                Comment.comment_id == parent.parent_comment_id,
                Comment.video_id == video.video_id,
                Comment.moderation_status == "APPROVED",
                Comment.deleted_at.is_(None),
            ).first()
            if parent is None:
                raise HTTPException(status_code=404, detail="Không tìm thấy bình luận cha.")

    return create_moderated_comment(
        db,
        user=user,
        video=video,
        content=content,
        parent=parent,
    )


@router.post("/{comment_id}/publish-after-warning", summary="Tiếp tục đăng bình luận sau cảnh báo AI")
def publish_flagged_comment(
    comment_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    comment = db.query(Comment).filter(
        Comment.comment_id == comment_id,
        Comment.author_id == user.user_id,
        Comment.deleted_at.is_(None),
    ).first()
    if comment is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy bình luận của bạn.")

    analysis = db.query(AIAnalysis).filter(AIAnalysis.comment_id == comment_id).first()
    if analysis is None or not analysis.is_flagged:
        raise HTTPException(status_code=409, detail="Bình luận này không có cảnh báo AI cần xác nhận.")
    if comment.moderation_status == "APPROVED":
        return {"status": "success", "comment_id": comment_id, "already_published": True}
    if comment.moderation_status != "PENDING":
        raise HTTPException(status_code=403, detail="Bình luận này không thể tiếp tục đăng.")

    comment.moderation_status = "APPROVED"
    analysis.moderation_decision = "PUBLISHED_WARNED"
    violation_name = {
        "INSULT": "xúc phạm",
        "BULLYING": "bắt nạt",
        "HATE_SPEECH": "ngôn từ thù ghét",
    }.get(analysis.predicted_label, analysis.predicted_label)
    penalty = abs(analysis.account_score_delta or 0)
    db.add(UserNotification(
        user_id=user.user_id,
        comment_id=comment_id,
        title="Bạn đã tiếp tục đăng bình luận bị cảnh báo",
        message=(
            f"Bình luận đã được hiển thị theo lựa chọn của bạn. AI nhận diện nội dung {violation_name}; "
            f"tài khoản đã bị trừ {penalty} điểm, hiện còn {user.account_score} điểm và admin đã được thông báo."
        ),
    ))
    db.commit()
    comments_count = db.query(func.count(Comment.comment_id)).filter(
        Comment.video_id == comment.video_id,
        Comment.moderation_status == "APPROVED",
        Comment.deleted_at.is_(None),
    ).scalar() or 0
    return {
        "status": "success",
        "comment_id": comment_id,
        "already_published": False,
        "comments_count": comments_count,
    }
