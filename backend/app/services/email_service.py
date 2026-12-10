import asyncio
import logging
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText

from app.config import get_settings

logger = logging.getLogger("homeease.email")


def _send_otp_sync(to_email: str, otp_code: str, recipient_name: str = "", purpose: str = "register") -> None:
    settings = get_settings()
    smtp_email = settings.SMTP_EMAIL
    smtp_password = settings.SMTP_APP_PASSWORD
    smtp_host = settings.SMTP_HOST
    smtp_port = settings.SMTP_PORT
    from_name = settings.SMTP_FROM_NAME or "HomeEase"

    if not smtp_email or not smtp_password:
        raise RuntimeError(
            "Email SMTP is not configured. Set SMTP_EMAIL and SMTP_APP_PASSWORD in backend environment variables."
        )

    greeting = f"Hi {recipient_name.strip()}," if recipient_name and recipient_name.strip() else "Hello,"
    subject = "Your HomeEase Email Verification Code"

    plain_body = (
        f"{greeting}\n\n"
        f"Your HomeEase verification code is: {otp_code}\n\n"
        f"This code will expire in 10 minutes. If you did not request this code, please ignore this email.\n\n"
        f"— HomeEase Team"
    )

    html_body = f"""
    <div style="font-family: 'Segoe UI', Arial, sans-serif; max-width: 520px; margin: 0 auto; background: #F8FAFC; padding: 24px; border-radius: 16px;">
      <div style="background: #0B132B; color: #FFFFFF; padding: 20px 24px; border-radius: 12px 12px 0 0; text-align: center;">
        <h2 style="margin: 0; font-size: 22px; letter-spacing: 0.5px;">HomeEase</h2>
        <p style="margin: 6px 0 0; font-size: 13px; color: #CBD5E1;">Email Verification</p>
      </div>
      <div style="background: #FFFFFF; padding: 28px 24px; border-radius: 0 0 12px 12px; border: 1px solid #E2E8F0; border-top: none;">
        <p style="margin: 0 0 14px; font-size: 15px; color: #1E293B;">{greeting}</p>
        <p style="margin: 0 0 20px; font-size: 14px; color: #475569; line-height: 1.6;">
          Use the 6-digit verification code below to verify your email address and complete your HomeEase registration:
        </p>
        <div style="background: #F1F5F9; border: 2px dashed #1C2541; border-radius: 12px; padding: 18px; text-align: center; margin: 0 0 20px;">
          <span style="font-size: 32px; font-weight: 800; letter-spacing: 10px; color: #0B132B;">{otp_code}</span>
        </div>
        <p style="margin: 0 0 8px; font-size: 13px; color: #64748B;">
          This code is valid for <strong>10 minutes</strong>. Never share this code with anyone.
        </p>
        <p style="margin: 16px 0 0; font-size: 12px; color: #94A3B8;">
          If you didn't request this verification code, you can safely ignore this email.
        </p>
      </div>
    </div>
    """

    msg = MIMEMultipart("alternative")
    msg["Subject"] = subject
    msg["From"] = f"{from_name} <{smtp_email}>"
    msg["To"] = to_email
    msg.attach(MIMEText(plain_body, "plain", "utf-8"))
    msg.attach(MIMEText(html_body, "html", "utf-8"))

    with smtplib.SMTP(smtp_host, smtp_port, timeout=20) as server:
        server.ehlo()
        server.starttls()
        server.ehlo()
        server.login(smtp_email, smtp_password)
        server.sendmail(smtp_email, [to_email], msg.as_string())

    logger.info("Sent OTP verification email to %s", to_email)


async def send_otp_email(to_email: str, otp_code: str, recipient_name: str = "", purpose: str = "register") -> None:
    await asyncio.to_thread(_send_otp_sync, to_email, otp_code, recipient_name, purpose)
