import os
import pandas as pd
import joblib
from pyvi import ViTokenizer
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.pipeline import FeatureUnion

# Hàm tiền xử lý: Tách từ tiếng Việt chuẩn
def preprocess_vietnamese(text: str) -> str:
    text = str(text).lower().strip()
    return ViTokenizer.tokenize(text)

def train_baseline_model():
    os.makedirs("ai_models/saved_models", exist_ok=True)
    
    data_path = "ai_models/data/sample_comments.csv"
    if not os.path.exists(data_path):
        print(f"Lỗi: Không tìm thấy file {data_path}")
        return

    df = pd.read_csv(data_path)
    
    # 1. Tiền xử lý tách từ ghép tiếng Việt cho toàn bộ dataset
    X_clean = df['text'].apply(preprocess_vietnamese)
    y = df['label']

    # 2. Kết hợp 2 bộ soi: Soi theo từ ghép (Word-level) + Soi theo cụm ký tự (Char-level)
    word_vec = TfidfVectorizer(
        ngram_range=(1, 3),
        max_features=10000,
        token_pattern=r"(?u)\b\w+\b"
    )
    
    char_vec = TfidfVectorizer(
        analyzer='char_wb',
        ngram_range=(3, 5),
        max_features=10000
    )

    # Gộp 2 bộ Vectorizer lại thành 1 bộ tính điểm duy nhất
    union_vectorizer = FeatureUnion([
        ("word_tfidf", word_vec),
        ("char_tfidf", char_vec)
    ])
    
    X_vec = union_vectorizer.fit_transform(X_clean)

    # 3. Huấn luyện LogisticRegression với trọng số cân bằng
    model = LogisticRegression(
        C=3.5, 
        max_iter=1000, 
        class_weight='balanced'
    )
    model.fit(X_vec, y)

    # 4. Lưu mô hình và vectorizer đã nâng cấp
    joblib.dump(model, "ai_models/saved_models/baseline_model.pkl")
    joblib.dump(union_vectorizer, "ai_models/saved_models/tfidf_vectorizer.pkl")
    print("=> ĐÃ HUẤN LUYỆN VÀ LƯU MÔ HÌNH THÔNG MINH HƠN THÀNH CÔNG!")

if __name__ == "__main__":
    train_baseline_model()