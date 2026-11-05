import os
import pandas as pd
import joblib
from sklearn.model_selection import train_test_split
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report, confusion_matrix

def train_baseline_model():
    os.makedirs("ai_models/saved_models", exist_ok=True)
    
    data_path = "ai_models/data/sample_comments.csv"
    if not os.path.exists(data_path):
        print(f"Lỗi: Không tìm thấy file dữ liệu tại {data_path}")
        return

    df = pd.read_csv(data_path)
    X = df['text']
    y = df['label']

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )

    # Tinh chỉnh TF-IDF hỗ trợ từ tiếng Anh, Hán Việt và Teencode/Nói láy
    vectorizer = TfidfVectorizer(
        ngram_range=(1, 3),        # Học từ đơn (1-gram), từ ghép (2-gram) và cụm 3 từ (3-gram)
        max_features=10000,
        token_pattern=r"(?u)\b\w+\b" # Giữ lại các từ teencode ngắn (như vl, dm, sub...)
    )
    
    X_train_vec = vectorizer.fit_transform(X_train)
    X_test_vec = vectorizer.transform(X_test)

    # Tăng tham số C=2.0 để mô hình học mạnh mẽ hơn các đặc trưng vi phạm
    model = LogisticRegression(C=2.0, max_iter=1000)
    model.fit(X_train_vec, y_train)

    y_pred = model.predict(X_test_vec)
    labels = [0, 1, 2, 3]
    target_names = ['CLEAN', 'INSULT', 'BULLYING', 'HATE_SPEECH']

    print("=== BÁO CÁO ĐÁNH GIÁ MÔ HÌNH BASELINE (MỞ RỘNG) ===")
    print(classification_report(y_test, y_pred, labels=labels, target_names=target_names, zero_division=0))
    print("Confusion Matrix:")
    print(confusion_matrix(y_test, y_pred, labels=labels))

    model_path = "ai_models/saved_models/baseline_model.pkl"
    vec_path = "ai_models/saved_models/tfidf_vectorizer.pkl"
    
    joblib.dump(model, model_path)
    joblib.dump(vectorizer, vec_path)
    print("\n=> ĐÃ LƯU MÔ HÌNH THÀNH CÔNG!")

if __name__ == "__main__":
    train_baseline_model()