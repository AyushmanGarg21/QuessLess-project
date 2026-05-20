import uuid
from datetime import datetime, timezone

from sqlalchemy import DateTime, ForeignKey, Integer, Boolean, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base


def utc_now():
    return datetime.now(timezone.utc)


class Token(Base):
    __tablename__ = "tokens"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)

    shop_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("shops.id", ondelete="CASCADE"),
        nullable=False
    )

    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False
    )

    token_number: Mapped[int] = mapped_column(Integer, nullable=False)

    token_type: Mapped[str] = mapped_column(
        String(30),
        nullable=False
    )  # NORMAL | PRIORITY | SLOT

    slot_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("slot_schedule.id", ondelete="SET NULL"),
        nullable=True
    )

    status: Mapped[str] = mapped_column(
        String(40),
        default="WAITING",
        nullable=False
    )

    is_checked_in: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    checked_in_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=utc_now,
        nullable=False
    )

    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=utc_now,
        onupdate=utc_now,
        nullable=False
    )

    # Relationships
    shop = relationship("Shop", back_populates="tokens")
    user = relationship("User", back_populates="tokens")

    slot = relationship("SlotSchedule", back_populates="tokens")

    status_history = relationship(
        "TokenStatusHistory",
        back_populates="token",
        cascade="all, delete-orphan"
    )

    checkin = relationship(
        "Checkin",
        back_populates="token",
        uselist=False,
        cascade="all, delete-orphan"
    )

    payments = relationship("Payment", back_populates="token")
    disputes = relationship("Dispute", back_populates="token")
    reviews = relationship("Review", back_populates="token")