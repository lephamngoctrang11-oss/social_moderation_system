import smtplib
import ssl
from email.message import EmailMessage

from fastapi import HTTPException

from backend.app.core import settings


def send_registration_otp(email: str, code: str) -> None:
    if not all((settings.SMTP_HOST, settings.SMTP_USER, settings.SMTP_PASSWORD, settings.SMTP_FROM)):
        raise HTTPException(
            status_code=503,
            detail="Chưa cấu hình SMTP để gửi mã xác nhận email.",
        )

    message = EmailMessage()
    message["Subject"] = "Mã xác nhận tài khoản Social Moderation"
    message["From"] = settings.SMTP_FROM
    message["To"] = email
    message.set_content(
        f"Mã xác nhận đăng ký của bạn là: {code}\n"
        "Mã có hiệu lực trong 10 phút. Nếu bạn không yêu cầu đăng ký, hãy bỏ qua email này."
    )

    try:
        if settings.SMTP_USE_SSL:
            with smtplib.SMTP_SSL(
                settings.SMTP_HOST,
                settings.SMTP_PORT,
                context=ssl.create_default_context(),
                timeout=15,
            ) as server:
                server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
                server.send_message(message)
        else:
            with smtplib.SMTP(settings.SMTP_HOST, settings.SMTP_PORT, timeout=15) as server:
                server.ehlo()
                server.starttls(context=ssl.create_default_context())
                server.ehlo()
                server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
                server.send_message(message)
    except (OSError, smtplib.SMTPException) as exc:
        raise HTTPException(status_code=502, detail="Không gửi được email OTP. Kiểm tra cấu hình SMTP.") from exc

