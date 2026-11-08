import os
import sys

# Thêm thư mục gốc vào path
sys.path.append(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))

from sqlalchemy.orm import Session
from sqlalchemy import text
# Đảm bảo đường dẫn import này khớp với file db của anh
from backend.app.core.database import SessionLocal, engine
from backend.app.models.moderation import Base

def seed_database():
    print("Đang kiểm tra và khởi tạo các bảng trong CSDL...")
    # Tự động tạo bảng dựa trên class model nếu chưa có
    Base.metadata.create_all(bind=engine)

    db: Session = SessionLocal()
    try:
        print("Đang xóa dữ liệu cũ (để tránh trùng lặp)...")
        # Xóa theo thứ tự từ bảng con đến bảng cha để không dính lỗi Khóa ngoại (Foreign Key)
        db.execute(text("DELETE FROM Audit_Logs"))
        db.execute(text("DELETE FROM Warnings"))
        db.execute(text("DELETE FROM AI_Analysis"))
        db.execute(text("DELETE FROM Comments"))
        db.execute(text("DELETE FROM Videos"))
        db.execute(text("DELETE FROM Risk_Assessments"))
        db.execute(text("DELETE FROM Admin_Users"))
        db.execute(text("DELETE FROM Users"))
        db.commit()

        print("Đang tạo Admin & Users...")
        db.execute(text("""
            INSERT INTO Admin_Users (username, email, password_hash, full_name, role, created_at)
            VALUES ('letrang_admin', 'admin@caothang.edu.vn', 'hash_gia_lap', 'Lê Trang', 'moderator', GETDATE())
        """))

        db.execute(text("""
            INSERT INTO Users (username, display_name, avatar_url, status, created_at, updated_at) 
            VALUES 
            ('trantoxic', 'Trần Báo Thủ', 'http://127.0.0.1:8000/uploads/avatars/avata1.jpg', 'active', GETDATE(), GETDATE()),
            ('nguyen_sieu_nhan', 'Nguyễn Tốt Bụng', 'http://127.0.0.1:8000/uploads/avatars/avata2.jpg', 'active', GETDATE(), GETDATE()),
            ('spammer_99', 'Chuyên Gia Lùa Gà', 'http://127.0.0.1:8000/uploads/avatars/avata3.jpg', 'active', GETDATE(), GETDATE())
        """))
        db.commit()

        # Lấy ID User
        users = db.execute(text("SELECT user_id, username FROM Users")).fetchall()
        user_dict = {u.username: u.user_id for u in users}

        print("Đang tạo Risk_Assessments (Đánh giá rủi ro)...")
        db.execute(text(f"""
            INSERT INTO Risk_Assessments (user_id, risk_score, risk_level, total_violations, last_evaluated_at)
            VALUES 
            ({user_dict['trantoxic']}, 65, 'HIGH', 5, GETDATE()),
            ({user_dict['spammer_99']}, 90, 'CRITICAL', 12, GETDATE()),
            ({user_dict['nguyen_sieu_nhan']}, 0, 'LOW', 0, GETDATE())
        """))
        db.commit()

        print("Đang tạo Videos giả lập...")
        db.execute(text(f"""
            INSERT INTO Videos (owner_id, title, description, video_url, status, created_at)
            VALUES 
            ({user_dict['nguyen_sieu_nhan']}, 'Video chia sẻ kiến thức', 'Hôm nay học Python', 'http://127.0.0.1:8000/uploads/videos/video1.mp4', 'active', GETDATE())
        """))
        db.commit()

        # Lấy ID Video vừa tạo
        videos = db.execute(text("SELECT video_id FROM Videos")).fetchall()
        vid_id = videos[0].video_id

        print("Đang tạo Comments vi phạm...")
        db.execute(text(f"""
            INSERT INTO Comments (video_id, author_id, content, created_at)
            VALUES 
            ({vid_id}, {user_dict['trantoxic']}, 'Mày là thằng thần đằng rác rưởi, cút mẹ đi!', GETDATE())
        """))
        db.commit()
        
        # Lấy ID Comment
        comments = db.execute(text("SELECT comment_id FROM Comments")).fetchall()
        cmt_id = comments[0].comment_id

        print("Đang tạo phân tích AI (AI_Analysis)...")
        db.execute(text(f"""
            INSERT INTO AI_Analysis (comment_id, predicted_label, toxic_score, confidence, is_flagged, analyzed_at)
            VALUES ({cmt_id}, 'INSULT', 0.92, 0.95, 1, GETDATE())
        """))
        db.commit()

        # Lấy ID của AI_Analysis
        analysis = db.execute(text("SELECT analysis_id FROM AI_Analysis")).fetchall()
        ana_id = analysis[0].analysis_id

        print("Đang đẩy vào Hàng chờ kiểm duyệt (Warnings)...")
        db.execute(text(f"""
            INSERT INTO Warnings (comment_id, user_id, analysis_id, priority, status, created_at)
            VALUES ({cmt_id}, {user_dict['trantoxic']}, {ana_id}, 'HIGH', 'PENDING', GETDATE())
        """))
        db.commit()

        print("=> THÊM DỮ LIỆU ẢO THÀNH CÔNG 100%! BẠN CÓ THỂ MỞ ADMIN WEB ĐỂ KIỂM TRA.")

    except Exception as e:
        print(f"Lỗi khi seed data: {e}")
        db.rollback()
    finally:
        db.close()

if __name__ == "__main__":
    seed_database()