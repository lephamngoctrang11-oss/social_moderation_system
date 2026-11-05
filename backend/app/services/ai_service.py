import os
import joblib

LABEL_MAPPING = {
    0: "CLEAN",
    1: "INSULT",
    2: "BULLYING",
    3: "HATE_SPEECH"
}

SEVERITY_MAPPING = {
    "CLEAN": 0,
    "INSULT": 1,
    "BULLYING": 2,
    "HATE_SPEECH": 3
}

class AIService:
    def __init__(self):
        model_path = "ai_models/saved_models/baseline_model.pkl"
        vec_path = "ai_models/saved_models/tfidf_vectorizer.pkl"
        
        if os.path.exists(model_path) and os.path.exists(vec_path):
            self.model = joblib.load(model_path)
            self.vectorizer = joblib.load(vec_path)
            self.is_ready = True
        else:
            self.is_ready = False
            print("Cảnh báo: Chưa tìm thấy file mô hình AI!")

    def analyze_text(self, text: str):
        if not self.is_ready or not text.strip():
            return {
                "predicted_label": "CLEAN",
                "toxic_score": 0.0,
                "confidence": 1.0,
                "is_flagged": False,
                "severity": 0
            }

        text_vec = self.vectorizer.transform([text])
        
        # KIỂM TRA OOV: Nếu câu không chứa từ nào trong từ điển TF-IDF -> Mặc định là CLEAN
        if text_vec.nnz == 0:
            return {
                "predicted_label": "CLEAN",
                "toxic_score": 0.0,
                "confidence": 1.0,
                "is_flagged": False,
                "severity": 0
            }

        prediction = self.model.predict(text_vec)[0]
        probabilities = self.model.predict_proba(text_vec)[0]

        predicted_label = LABEL_MAPPING.get(prediction, "CLEAN")
        confidence = float(max(probabilities))
        
        # Toxic score là tổng xác suất của các nhãn vi phạm (1, 2, 3)
        toxic_score = float(sum(probabilities[1:]))
        
        # Chỉ gắn cờ nếu Toxic Score vượt ngưỡng 0.5 và không phải nhãn CLEAN
        is_flagged = (predicted_label != "CLEAN") and (toxic_score > 0.50)

        return {
            "predicted_label": predicted_label,
            "toxic_score": round(toxic_score, 4),
            "confidence": round(confidence, 4),
            "is_flagged": is_flagged,
            "severity": SEVERITY_MAPPING.get(predicted_label, 0)
        }

ai_service = AIService()