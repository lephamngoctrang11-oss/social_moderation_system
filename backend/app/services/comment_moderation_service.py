from datetime import datetime

from fastapi import HTTPException
from sqlalchemy import func
from sqlalchemy.orm import Session

from backend.app.models.moderation import (
    AdminNotification,
    AdminUser,
    AIAnalysis,
    Comment,
    PointsLedger,
    RiskAssessment,
    User,
    UserNotification,
    Video,
    Warning,
)
from backend.app.services.ai_service import ai_service


POINT_PENALTIES = {"INSULT": 5, "BULLYING": 10, "HATE_SPEECH": 20}
SEVERITY = {"CLEAN": 0, "INSULT": 1, "BULLYING": 2, "HATE_SPEECH": 3}


def create_moderated_comment(
    db: Session,
    *,
    user: User,
    video: Video,
    content: str,
    parent: Comment | None = None,
) -> dict:
    if not ai_service.is_ready:
        raise HTTPException(
            status_code=503,
            detail="Mô hình kiểm duyệt chưa sẵn sàng; bình luận chưa được lưu.",
        )

    try:
        result = ai_service.analyze_text(content)
    except Exception as exc:
        raise HTTPException(status_code=503, detail="AI chưa phân tích được bình luận.") from exc
    if result.get("error") or "predicted_label" not in result:
        raise HTTPException(status_code=503, detail="AI chưa phân tích được bình luận.")

    label = str(result["predicted_label"]).upper()
    toxic_score = float(result["toxic_score"])
    confidence = float(result["confidence"])
    flagged = bool(result["is_flagged"])
    penalty = POINT_PENALTIES.get(label, 5) if flagged else 0
    now = datetime.utcnow()

    risk = db.query(RiskAssessment).filter(RiskAssessment.user_id == user.user_id).first()
    if risk is None:
        risk = RiskAssessment(
            user_id=user.user_id,
            risk_score=0,
            risk_level="LOW",
            total_violations=0,
            total_ai_flags=0,
            last_evaluated_at=now,
        )
        db.add(risk)
        db.flush()

    next_ai_flags = (risk.total_ai_flags or 0) + (1 if flagged else 0)
    next_account_score = max(0, (user.account_score or 100) - penalty)
    # Auto-blacklist is reserved for an extremely confident hate-speech
    # prediction, repeated high-toxicity flags, or exhausted reputation points.
    blacklisted = flagged and (
        (label == "HATE_SPEECH" and toxic_score >= 0.95 and confidence >= 0.75)
        or (next_ai_flags >= 3 and toxic_score >= 0.85)
        or next_account_score == 0
    )

    decision = "APPROVED" if not flagged else ("BLACKLISTED" if blacklisted else "WARNED")
    comment_status = "APPROVED" if not flagged else ("HIDDEN" if blacklisted else "PENDING")
    if flagged:
        user.account_score = next_account_score
        user.status = "banned" if blacklisted else "warned"
        risk.total_ai_flags = next_ai_flags
        risk.risk_score = min(100.0, (risk.risk_score or 0.0) + penalty)
        risk.risk_level = (
            "CRITICAL" if risk.risk_score >= 75
            else "HIGH" if risk.risk_score >= 50
            else "MEDIUM" if risk.risk_score >= 25
            else "LOW"
        )
        risk.last_evaluated_at = now

    comment = Comment(
        video_id=video.video_id,
        author_id=user.user_id,
        parent_comment_id=parent.comment_id if parent else None,
        content=content,
        created_at=now,
        moderation_status=comment_status,
    )
    db.add(comment)
    db.flush()

    analysis = AIAnalysis(
        comment_id=comment.comment_id,
        predicted_label=label,
        toxic_score=toxic_score,
        confidence=confidence,
        is_flagged=flagged,
        analyzed_at=now,
        moderation_decision=decision,
        account_score_delta=-penalty,
        model_version=getattr(ai_service, "model_version", "baseline_model.pkl"),
    )
    db.add(analysis)
    db.flush()

    points_earned = 0
    if flagged:
        db.add(PointsLedger(
            user_id=user.user_id,
            points_delta=-penalty,
            action_type="COMMENT_PENALTY",
            reference_id=comment.comment_id,
            description=f"Bình luận bị AI gắn cờ: {label}",
            created_at=now,
        ))
    else:
        points_earned = min(10, max(0, 1000 - (user.account_score or 0)))
        if points_earned:
            user.account_score = (user.account_score or 0) + points_earned
            db.add(PointsLedger(
                user_id=user.user_id,
                points_delta=points_earned,
                action_type="GOOD_COMMENT_REWARD",
                reference_id=comment.comment_id,
                description="Bình luận tốt được AI duyệt",
                created_at=now,
            ))

    violation_name = {
        "INSULT": "xúc phạm",
        "BULLYING": "bắt nạt",
        "HATE_SPEECH": "ngôn từ thù ghét",
    }.get(label, label)
    if not flagged:
        message = f"Bình luận tốt đã được đăng. Bạn nhận +{points_earned} điểm; hiện có {user.account_score} điểm."
    elif blacklisted:
        message = (
            f"AI phát hiện bình luận có nội dung {violation_name}. Tài khoản bị trừ {penalty} điểm, "
            f"còn {user.account_score} điểm và được đưa vào danh sách đen."
        )
    else:
        message = (
            f"AI phát hiện bình luận có nội dung {violation_name}. Bình luận đang bị ẩn để bạn chọn có đăng tiếp hay không. "
            f"Tài khoản bị trừ {penalty} điểm, hiện còn {user.account_score} điểm."
        )

    warning = None
    if flagged:
        warning = Warning(
            comment_id=comment.comment_id,
            user_id=user.user_id,
            analysis_id=analysis.analysis_id,
            priority="HIGH" if blacklisted or toxic_score >= 0.8 else "MEDIUM",
            status="PENDING",
            created_at=now,
        )
        db.add(warning)
        db.flush()

    if flagged:
        db.add(UserNotification(
            user_id=user.user_id,
            comment_id=comment.comment_id,
            title="Bình luận bị AI cảnh báo",
            message=message,
            created_at=now,
        ))
        admins = db.query(AdminUser.admin_id).all()
        recipients = [row.admin_id for row in admins] or [None]
        admin_message = (
            f"Bình luận #{comment.comment_id} của @{user.username} bị AI gắn cờ "
            f"({label}, mức độc hại {toxic_score:.2f}); quyết định: {decision}."
        )
        for admin_id in recipients:
            db.add(
                AdminNotification(
                    admin_id=admin_id,
                    warning_id=warning.warning_id,
                    title="Bình luận cần kiểm duyệt",
                    message=admin_message,
                    created_at=now,
                )
            )

    db.commit()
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
        "status": "success",
        "comment_id": comment.comment_id,
        "parent_comment_id": comment.parent_comment_id,
        "is_valid": not flagged,
        "decision": decision,
        "message": message,
        "account_score": user.account_score,
        "account_score_delta": -penalty,
        "points_earned": points_earned,
        "comments_count": comments_count,
        "analysis": {
            "predicted_label": label,
            "toxic_score": toxic_score,
            "confidence": confidence,
            "is_flagged": flagged,
            "model_version": analysis.model_version,
        },
    }
