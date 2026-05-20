from sqlalchemy import Date, DateTime, Boolean, ForeignKey, Integer
from sqlalchemy.orm import Mapped, mapped_column, relationship
from datetime import datetime, date, timezone
import uuid

from app.core.database import Base

class ShopCapacityOverride(Base):
    __tablename__ = "shop_capacity_overrides"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)

    shop_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("shops.id", ondelete="CASCADE"), nullable=False)

    date: Mapped[date] = mapped_column(Date, nullable=False)

    max_tokens_override: Mapped[int | None] = mapped_column(Integer)
    is_holiday: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    created_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.now(timezone.utc), nullable=False)

    shop = relationship("Shop", back_populates="capacity_overrides")