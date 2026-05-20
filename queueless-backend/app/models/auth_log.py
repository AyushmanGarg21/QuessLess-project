from sqlalchemy import DateTime, ForeignKey, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship
from datetime import datetime, timezone
import uuid

from app.core.database import Base

class AuthLog(Base):
    __tablename__ = "auth_logs"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)

    user_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"))
    identity_id: Mapped[uuid.UUID | None] = mapped_column(ForeignKey("auth_identities.id", ondelete="SET NULL"))

    event_type: Mapped[str] = mapped_column(String(50), nullable=False)

    ip_address: Mapped[str | None] = mapped_column(String(100))
    user_agent: Mapped[str | None] = mapped_column(Text)

    created_at: Mapped[datetime] = mapped_column(DateTime, default= lambda:datetime.now(timezone.utc), nullable=False)

    user = relationship("User", back_populates="auth_logs")
    identity = relationship("AuthIdentity", back_populates="auth_logs")