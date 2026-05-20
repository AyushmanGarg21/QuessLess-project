from sqlalchemy import DateTime, ForeignKey, Text, Boolean
from sqlalchemy.orm import Mapped, mapped_column, relationship
from datetime import datetime, timezone
import uuid

from app.core.database import Base

class PasswordResetToken(Base):
    __tablename__ = "password_reset_tokens"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)

    identity_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("auth_identities.id", ondelete="CASCADE"),
        nullable=False
    )

    reset_token_hash: Mapped[str] = mapped_column(Text, nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime, nullable=False)

    used: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    created_at: Mapped[datetime] = mapped_column(DateTime, default=lambda:datetime.now(timezone.utc), nullable=False)

    identity = relationship("AuthIdentity", back_populates="reset_tokens")