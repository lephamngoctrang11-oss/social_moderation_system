import os
import joblib
from pyvi import ViTokenizer

class AIService:
    def __init__(self):
        # Đường dẫn tới thư mục chứa model
        base_dir = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
        model_path = os.path.join(base_dir, "ai_models", "saved_models", "baseline_model.pkl")
        vec_path = os.path.join(base_dir, "ai_models", "saved_models", "tfidf_vectorizer.pkl")

        # Load model và vectorizer
        try:
            self.model = joblib.load(model_path)
            self.vectorizer = joblib.load(vec_path)
            self.is_ready = True
        except Exception as e:
            print(f"Lỗi load AI model: {e}")
            self.is_ready = False

        self.labels_map = {0: 'CLEAN', 1: 'INSULT', 2: 'BULLYING', 3: 'HATE_SPEECH'}
        self.severity_map = {'CLEAN': 0, 'INSULT': 1, 'BULLYING': 2, 'HATE_SPEECH': 3}

    def analyze_text(self, text: str) -> dict:
        if not self.is_ready:
            return {"error": "Mô hình AI chưa được load."}

        # 1. TIỀN XỬ LÝ (NẰM TRONG HÀM NÀY, CÓ BIẾN 'text' ĐƯỢC TRUYỀN VÀO)
        processed_text = ViTokenizer.tokenize(text.lower().strip())
        
        # 2. VECTOR HÓA BẰNG MODEL ĐÃ TRAIN
        text_vec = self.vectorizer.transform([processed_text])
        
        # 3. DỰ ĐOÁN
        pred_idx = self.model.predict(text_vec)[0]
        pred_label = self.labels_map[pred_idx]
        
        # Lấy xác suất của nhãn cao nhất
        probs = self.model.predict_proba(text_vec)[0]
        confidence = float(probs[pred_idx])
        
        # Tính Toxic Score (tổng xác suất của các nhãn vi phạm 1, 2, 3)
        toxic_score = float(sum(probs[1:]))
        
        # Gắn cờ nếu điểm độc hại >= 0.50
        is_flagged = toxic_score >= 0.50

        return {
            "predicted_label": pred_label,
            "toxic_score": toxic_score,
            "confidence": confidence,
            "is_flagged": is_flagged,
            "severity": self.severity_map[pred_label]
        }

# Khởi tạo instance duy nhất (Singleton) để dùng chung trong FastAPI
ai_service = AIService()