import os
import pandas as pd
import joblib
from sklearn.model_selection import train_test_split
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report, confusion_matrix

def train_baseline_model():
    # 1. Đảm bảo thư mục lưu model tồn tại
    os.makedirs("ai_models/saved_models", exist_ok=True)
    
    # 2. Đọc dữ liệu
    data_path = "ai_models/data/sample_comments.csv"
    if not os.path.exists(data_path):
        print(f"Lỗi: Không tìm thấy file dữ liệu tại {data_path}")
        return

    df = pd.read_csv(data_path)
    X = df['text']
    y = df['label']

    # 3. Chia tập Train (75%) và Test (25%) có cân bằng nhãn (stratify)
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.25, random_state=42, stratify=y
    )

    # 4. Trích xuất đặc trưng văn bản bằng TF-IDF
    vectorizer = TfidfVectorizer(ngram_range=(1, 2), max_features=5000)
    X_train_vec = vectorizer.fit_transform(X_train)
    X_test_vec = vectorizer.transform(X_test)

    # 5. Huấn luyện mô hình Logistic Regression
    model = LogisticRegression(C=1.0, max_iter=1000)
    model.fit(X_train_vec, y_train)

    # 6. Đánh giá hiệu năng mô hình
    y_pred = model.predict(X_test_vec)
    labels = [0, 1, 2, 3]
    target_names = ['CLEAN', 'INSULT', 'BULLYING', 'HATE_SPEECH']

    print("=== BÁO CÁO ĐÁNH GIÁ MÔ HÌNH BASELINE ===")
    print(classification_report(y_test, y_pred, labels=labels, target_names=target_names, zero_division=0))
    print("Confusion Matrix:")
    print(confusion_matrix(y_test, y_pred, labels=labels))

    # 7. Lưu mô hình & Vectorizer ra đĩa
    model_path = "ai_models/saved_models/baseline_model.pkl"
    vec_path = "ai_models/saved_models/tfidf_vectorizer.pkl"
    
    joblib.dump(model, model_path)
    joblib.dump(vectorizer, vec_path)
    print("\n=> ĐÃ LƯU MÔ HÌNH THÀNH CÔNG:")
    print(f"   - Model: {model_path}")
    print(f"   - Vectorizer: {vec_path}")

if __name__ == "__main__":
    train_baseline_model()