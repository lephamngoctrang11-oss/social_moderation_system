# Xây dựng Bộ máy Đánh giá Rủi ro Tài khoản
def calculate_user_risk_score(total_violations: int, high_severity_count: int, recent_toxic_comments: int) -> dict:
    """
    Công thức tính điểm rủi ro tài khoản (Risk Score 0.0 - 100.0):
    - Điểm cơ bản: 15 điểm cho mỗi lần vi phạm xác nhận
    - Mức độ nghiêm trọng cao: +20 điểm/lần
    - Tần suất vi phạm gần đây: +10 điểm/lần
    """
    base_score = total_violations * 15.0
    severity_penalty = high_severity_count * 20.0
    frequency_penalty = recent_toxic_comments * 10.0

    total_score = min(100.0, base_score + severity_penalty + frequency_penalty)

    if total_score >= 75.0:
        risk_level = "CRITICAL"
    elif total_score >= 50.0:
        risk_level = "HIGH"
    elif total_score >= 25.0:
        risk_level = "MEDIUM"
    else:
        risk_level = "LOW"

    return {
        "risk_score": round(total_score, 2),
        "risk_level": risk_level
    }