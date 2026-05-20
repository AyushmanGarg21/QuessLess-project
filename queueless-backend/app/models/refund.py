import uuid
from datetime import datetime, timezone

from sqlalchemy import DateTime, ForeignKey, String, Integer, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base


def utc_now():
    return datetime.now(timezone.utc)


class Refund(Base):
    __tablename__ = "refunds"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)

    payment_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("payments.id", ondelete="CASCADE"),
        nullable=False
    )

    stripe_refund_id: Mapped[str | None] = mapped_column(String(255))

    refund_amount: Mapped[int] = mapped_column(Integer, nullable=False)

    refund_status: Mapped[str] = mapped_column(
        String(30),
        default="PENDING",
        nullable=False
    )  # PENDING | APPROVED | REJECTED | PROCESSED | FAILED

    reason: Mapped[str | None] = mapped_column(Text)

    requested_by: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False
    )

    processed_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"),
        nullable=True
    )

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

    payment = relationship("Payment", back_populates="refunds")

    requested_by_user = relationship(
        "User",
        foreign_keys=[requested_by],
        back_populates="refunds_requested"
    )

    processed_by_user = relationship(
        "User",
        foreign_keys=[processed_by],
        back_populates="refunds_processed"
    )