from datetime import datetime
from sqlalchemy import Column, Integer, String, Float, Boolean, DateTime, ForeignKey, Text
from sqlalchemy.orm import relationship
from backend.app.core.database import Base

class User(Base):
    __tablename__ = "Users"
    __table_args__ = {'extend_existing': True}
    user_id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    username = Column(String(50), unique=True, nullable=False)
    email = Column(String(255), unique=True, nullable=True, index=True)
    password_hash = Column(String(255), nullable=True)
    email_verified = Column(Boolean, default=False, nullable=False)
    display_name = Column(String(100), nullable=False)
    avatar_url = Column(String(255), nullable=True)
    status = Column(String(20), default="active", nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow)

    comments = relationship("Comment", back_populates="author", foreign_keys="Comment.author_id")
    risk_assessment = relationship("RiskAssessment", back_populates="user", uselist=False)

class UserEmailOTP(Base):
    __tablename__ = "User_Email_OTPs"
    __table_args__ = {'extend_existing': True}
    email = Column(String(255), primary_key=True)
    username = Column(String(50), nullable=False)
    display_name = Column(String(100), nullable=False)
    password_hash = Column(String(255), nullable=False)
    code_hash = Column(String(64), nullable=False)
    expires_at = Column(DateTime, nullable=False)
    attempts = Column(Integer, default=0, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class Video(Base):
    __tablename__ = "Videos"
    __table_args__ = {'extend_existing': True}
    video_id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    owner_id = Column(Integer, ForeignKey("Users.user_id", ondelete="CASCADE"), nullable=False)
    title = Column(String(255), nullable=False)
    description = Column(Text, nullable=True)
    video_url = Column(String(255), nullable=True)
    thumbnail_url = Column(String(255), nullable=True)
    duration = Column(Integer, nullable=True)
    views_count = Column(Integer, default=0)
    likes_count = Column(Integer, default=0)
    status = Column(String(20), default="active", nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)

class Comment(Base):
    __tablename__ = "Comments"
    __table_args__ = {'extend_existing': True}
    comment_id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    video_id = Column(Integer, ForeignKey("Videos.video_id", ondelete="CASCADE"), nullable=False)
    author_id = Column(Integer, ForeignKey("Users.user_id"), nullable=False)
    parent_comment_id = Column(Integer, ForeignKey("Comments.comment_id"), nullable=True)
    content = Column(Text, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)

    author = relationship("User", back_populates="comments", foreign_keys=[author_id])
    ai_analysis = relationship("AIAnalysis", back_populates="comment", uselist=False)

class AIAnalysis(Base):
    __tablename__ = "AI_Analysis"
    __table_args__ = {'extend_existing': True}
    analysis_id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    comment_id = Column(Integer, ForeignKey("Comments.comment_id", ondelete="CASCADE"), unique=True, nullable=False)
    predicted_label = Column(String(50), nullable=False)
    toxic_score = Column(Float, nullable=False)
    confidence = Column(Float, nullable=False)
    is_flagged = Column(Boolean, default=False, nullable=False)
    analyzed_at = Column(DateTime, default=datetime.utcnow)

    comment = relationship("Comment", back_populates="ai_analysis")

class RiskAssessment(Base):
    __tablename__ = "Risk_Assessments"
    __table_args__ = {'extend_existing': True}
    assessment_id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    user_id = Column(Integer, ForeignKey("Users.user_id", ondelete="CASCADE"), unique=True, nullable=False)
    risk_score = Column(Float, default=0.0, nullable=False)
    risk_level = Column(String(20), default="LOW", nullable=False)
    total_violations = Column(Integer, default=0, nullable=False)
    last_evaluated_at = Column(DateTime, default=datetime.utcnow)

    user = relationship("User", back_populates="risk_assessment")

class AdminUser(Base):
    __tablename__ = "Admin_Users"
    __table_args__ = {'extend_existing': True}  
    admin_id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    username = Column(String(50), unique=True, nullable=False)
    email = Column(String(100), unique=True, nullable=False)
    password_hash = Column(String(255), nullable=False)
    full_name = Column(String(100), nullable=False)
    role = Column(String(20), default="moderator", nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)

class Warning(Base):
    __tablename__ = "Warnings"
    __table_args__ = {'extend_existing': True}
    warning_id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    comment_id = Column(Integer, ForeignKey("Comments.comment_id"), nullable=False)
    user_id = Column(Integer, ForeignKey("Users.user_id"), nullable=False)
    analysis_id = Column(Integer, ForeignKey("AI_Analysis.analysis_id"), nullable=False)
    priority = Column(String(20), default="MEDIUM", nullable=False)
    status = Column(String(20), default="PENDING", nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)

class AuditLog(Base):
    __tablename__ = "Audit_Logs"
    __table_args__ = {'extend_existing': True}
    log_id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    admin_id = Column(Integer, ForeignKey("Admin_Users.admin_id"), nullable=False)
    action_name = Column(String(100), nullable=False)
    target_entity = Column(String(50), nullable=False)
    target_id = Column(Integer, nullable=False)
    details = Column(Text, nullable=True)
    timestamp = Column(DateTime, default=datetime.utcnow)
