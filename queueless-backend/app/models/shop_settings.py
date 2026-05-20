from sqlalchemy import String, DateTime, Boolean, ForeignKey, Integer
from sqlalchemy.orm import Mapped, mapped_column, relationship
from datetime import datetime, timezone
import uuid

from app.core.database import Base

class ShopSettings(Base):
    __tablename__ = "shop_settings"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)

    shop_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("shops.id", ondelete="CASCADE"), nullable=False, unique=True)

    token_mode: Mapped[str] = mapped_column(String(50), default="UNLIMITED", nullable=False)
    max_tokens_per_day: Mapped[int | None] = mapped_column(Integer)

    allow_walkin: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    allow_appointments: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    allow_cancellation: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    cancellation_deadline_min: Mapped[int] = mapped_column(Integer, default=30, nullable=False)

    checkin_required: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    no_show_expiry_min: Mapped[int] = mapped_column(Integer, default=15, nullable=False)

    priority_serving_rule: Mapped[str] = mapped_column(String(50), default="AFTER_N_NORMAL", nullable=False)
    priority_after_n: Mapped[int] = mapped_column(Integer, default=3)

    created_at: Mapped[datetime] = mapped_column(DateTime, default= lambda:datetime.now(timezone.utc), nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default= lambda:datetime.now(timezone.utc), nullable=False)

    shop = relationship("Shop", back_populates="settings")