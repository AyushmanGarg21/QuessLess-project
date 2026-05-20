import uuid
from datetime import datetime, timezone, date

from sqlalchemy import DateTime, ForeignKey, Date, Integer, Float
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base


def utc_now():
    return datetime.now(timezone.utc)


class ShopDailyStat(Base):
    __tablename__ = "shop_daily_stats"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)

    shop_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("shops.id", ondelete="CASCADE"),
        nullable=False
    )

    date: Mapped[date] = mapped_column(Date, nullable=False)

    total_tokens_issued: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    total_tokens_served: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    total_tokens_canceled: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    total_tokens_no_show: Mapped[int] = mapped_column(Integer, default=0, nullable=False)

    avg_wait_time_min: Mapped[float] = mapped_column(Float, default=0)

    qr_scans: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    unique_visitors: Mapped[int] = mapped_column(Integer, default=0, nullable=False)

    priority_revenue: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    refunds_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=utc_now,
        nullable=False
    )

    shop = relationship("Shop", back_populates="daily_stats")