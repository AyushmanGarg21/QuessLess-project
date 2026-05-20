from sqlalchemy import String, Text, DateTime, Boolean, ForeignKey, Integer, Time, DECIMAL
from sqlalchemy.orm import Mapped, mapped_column, relationship
from datetime import datetime, time ,timezone
import uuid

from app.core.database import Base

class Shop(Base):
    __tablename__ = "shops"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)

    owner_user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)

    name: Mapped[str] = mapped_column(String(200), nullable=False)
    description: Mapped[str | None] = mapped_column(Text)

    category: Mapped[str] = mapped_column(String(100), nullable=False)

    address: Mapped[str] = mapped_column(Text, nullable=False)
    city: Mapped[str | None] = mapped_column(String(100))
    state: Mapped[str | None] = mapped_column(String(100))
    pincode: Mapped[str | None] = mapped_column(String(20))

    latitude: Mapped[float] = mapped_column(DECIMAL(9, 6), nullable=False)
    longitude: Mapped[float] = mapped_column(DECIMAL(9, 6), nullable=False)

    opening_time: Mapped[time] = mapped_column(Time, nullable=False)
    closing_time: Mapped[time] = mapped_column(Time, nullable=False)

    avg_service_time_min: Mapped[int] = mapped_column(Integer, default=10, nullable=False)

    shop_status: Mapped[str] = mapped_column(String(40), default="DRAFT", nullable=False)

    is_priority_enabled: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    priority_fee: Mapped[int] = mapped_column(Integer, default=0)

    created_at: Mapped[datetime] = mapped_column(DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)

    # Relationships
    owner = relationship("User", back_populates="shops")

    settings = relationship("ShopSettings", back_populates="shop", uselist=False, cascade="all, delete")
    capacity_overrides = relationship("ShopCapacityOverride", back_populates="shop", cascade="all, delete")
    stripe_account = relationship("StripeAccount", back_populates="shop", uselist=False, cascade="all, delete")

    slots = relationship("SlotSchedule", back_populates="shop", cascade="all, delete")
    tokens = relationship("Token", back_populates="shop", cascade="all, delete")

    qr_code = relationship("QRCode", back_populates="shop", uselist=False, cascade="all, delete")
    qr_scans = relationship("QRScanLog", back_populates="shop", cascade="all, delete")

    payments = relationship("Payment", back_populates="shop", cascade="all, delete")
    disputes = relationship("Dispute", back_populates="shop", cascade="all, delete")
    reviews = relationship("Review", back_populates="shop", cascade="all, delete")
    daily_stats = relationship("ShopDailyStat", back_populates="shop", cascade="all, delete")