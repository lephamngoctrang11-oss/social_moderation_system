import os
import pandas as pd
import joblib
from pyvi import ViTokenizer
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.pipeline import FeatureUnion
from sklearn.metrics import classification_report
import xgboost as xgb

def preprocess_vietnamese(text: str) -> str:
    text = str(text).lower().strip()
    return ViTokenizer.tokenize(text)

def train_advanced_model():
    os.makedirs("ai_models/saved_models", exist_ok=True)
    
    data_path = "ai_models/data/sample_comments.csv"
    if not os.path.exists(data_path):
        print(f"Lỗi: Không tìm thấy {data_path}")
        return

    # 1. Đọc dữ liệu
    df = pd.read_csv(data_path)
    X_clean = df['text'].apply(preprocess_vietnamese)
    y = df['label']

    # 2. Xây dựng Bộ Vector hóa siêu nhạy
    word_vec = TfidfVectorizer(
        ngram_range=(1, 3),
        max_features=15000,
        token_pattern=r"(?u)\b\w+\b"
    )
    
    char_vec = TfidfVectorizer(
        analyzer='char_wb',
        ngram_range=(3, 6), # Tăng N-gram ký tự lên 6 để bắt teencode dài
        max_features=15000
    )

    union_vectorizer = FeatureUnion([
        ("word_tfidf", word_vec),
        ("char_tfidf", char_vec)
    ])
    
    X_vec = union_vectorizer.fit_transform(X_clean)

    # 3. Khởi tạo XGBoost Classifier (Thuật toán cây quyết định cực mạnh)
    # Objective 'multi:softprob' trả về xác suất % cho từng nhãn
    model = xgb.XGBClassifier(
        objective='multi:softprob',
        num_class=4,
        max_depth=6,             # Độ sâu của cây để học các cụm từ phức tạp
        learning_rate=0.1,       # Tốc độ học tối ưu
        n_estimators=200,        # Xây dựng 200 cây quyết định
        subsample=0.8,           # Tránh học vẹt (overfitting)
        colsample_bytree=0.8,
        random_state=42
    )

    print("Đang huấn luyện mô hình XGBoost. Quá trình này sẽ mất vài giây...")
    model.fit(X_vec, y)

    # 4. Đánh giá chất lượng
    y_pred = model.predict(X_vec)
    target_names = ['CLEAN', 'INSULT', 'BULLYING', 'HATE_SPEECH']
    print("\n=== BÁO CÁO CHẤT LƯỢNG MÔ HÌNH XGBOOST ===")
    print(classification_report(y, y_pred, target_names=target_names, zero_division=0))

    # 5. Ghi đè file model cũ để API Backend tự động xài
    joblib.dump(model, "ai_models/saved_models/baseline_model.pkl")
    joblib.dump(union_vectorizer, "ai_models/saved_models/tfidf_vectorizer.pkl")
    print("\n=> ĐÃ NÂNG CẤP LÊN XGBOOST VÀ LƯU MÔ HÌNH THÀNH CÔNG!")

if __name__ == "__main__":
    train_advanced_model()