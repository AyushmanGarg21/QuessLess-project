from sqlalchemy import String, Boolean, DateTime
from sqlalchemy.orm import Mapped, mapped_column, relationship
from datetime import datetime, timezone
import uuid

from app.core.database import Base

class User(Base):
    __tablename__ = "users"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)
    name: Mapped[str] = mapped_column(String(150), nullable=False)

    role: Mapped[str] = mapped_column(String(30), nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)

    created_at: Mapped[datetime] = mapped_column(DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)

    # Relationships
    identities = relationship("AuthIdentity", back_populates="user", cascade="all, delete")
    sessions = relationship("UserSession", back_populates="user", cascade="all, delete")
    auth_logs = relationship("AuthLog", back_populates="user")

    shops = relationship("Shop", back_populates="owner", cascade="all, delete")

    tokens = relationship("Token", back_populates="user", cascade="all, delete")
    payments = relationship("Payment", back_populates="user")
    refunds_requested = relationship("Refund", foreign_keys="Refund.requested_by", back_populates="requested_by_user")
    refunds_processed = relationship("Refund", foreign_keys="Refund.processed_by", back_populates="processed_by_user")

    disputes = relationship("Dispute", back_populates="user")

    support_tickets = relationship("SupportTicket", back_populates="created_by_user")
    ticket_messages = relationship("TicketMessage", back_populates="sender")

    reviews = relationship("Review", back_populates="user")

    admin_actions = relationship("AdminAction", back_populates="admin")