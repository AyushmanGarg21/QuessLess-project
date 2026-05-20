-- =========================================================
-- QueueLess PostgreSQL Full Schema
-- Database Name: queueless
-- File: QueueLess.sql
-- =========================================================

-- -----------------------------
-- Extensions
-- -----------------------------
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- -----------------------------
-- Common Trigger Function
-- -----------------------------
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- =========================================================
-- AUTH + USER SYSTEM
-- =========================================================

-- USERS (Profile only)
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(150) NOT NULL,
    role VARCHAR(30) NOT NULL CHECK (role IN ('CUSTOMER', 'SHOPKEEPER', 'ADMIN')),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);

DROP TRIGGER IF EXISTS trg_users_updated ON users;
CREATE TRIGGER trg_users_updated
BEFORE UPDATE ON users
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- AUTH IDENTITIES (Multi-provider)
CREATE TABLE IF NOT EXISTS auth_identities (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    provider VARCHAR(30) NOT NULL
        CHECK (provider IN ('EMAIL', 'PHONE', 'GOOGLE')),

    identifier VARCHAR(255) NOT NULL,

    email VARCHAR(255),
    phone VARCHAR(20),

    password_hash TEXT,

    is_verified BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_auth_identity_provider_identifier
ON auth_identities(provider, identifier);

CREATE INDEX IF NOT EXISTS idx_auth_identity_user ON auth_identities(user_id);
CREATE INDEX IF NOT EXISTS idx_auth_identity_email ON auth_identities(email);
CREATE INDEX IF NOT EXISTS idx_auth_identity_phone ON auth_identities(phone);

DROP TRIGGER IF EXISTS trg_auth_identities_updated ON auth_identities;
CREATE TRIGGER trg_auth_identities_updated
BEFORE UPDATE ON auth_identities
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- OTP VERIFICATIONS
CREATE TABLE IF NOT EXISTS otp_verifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    identity_id UUID REFERENCES auth_identities(id) ON DELETE CASCADE,

    provider VARCHAR(30) NOT NULL
        CHECK (provider IN ('EMAIL', 'PHONE')),

    destination VARCHAR(255) NOT NULL,

    otp_hash TEXT NOT NULL,
    expires_at TIMESTAMP NOT NULL,

    attempts INT NOT NULL DEFAULT 0 CHECK (attempts >= 0),
    max_attempts INT NOT NULL DEFAULT 5 CHECK (max_attempts > 0),

    is_used BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_otp_destination ON otp_verifications(destination);
CREATE INDEX IF NOT EXISTS idx_otp_expires ON otp_verifications(expires_at);
CREATE INDEX IF NOT EXISTS idx_otp_identity ON otp_verifications(identity_id);


-- USER SESSIONS
CREATE TABLE IF NOT EXISTS user_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    refresh_token_hash TEXT NOT NULL,

    user_agent TEXT,
    ip_address VARCHAR(100),

    is_revoked BOOLEAN NOT NULL DEFAULT FALSE,

    expires_at TIMESTAMP NOT NULL,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_user_sessions_user ON user_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_user_sessions_expires ON user_sessions(expires_at);
CREATE INDEX IF NOT EXISTS idx_user_sessions_revoked ON user_sessions(is_revoked);

DROP TRIGGER IF EXISTS trg_user_sessions_updated ON user_sessions;
CREATE TRIGGER trg_user_sessions_updated
BEFORE UPDATE ON user_sessions
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- AUTH LOGS
CREATE TABLE IF NOT EXISTS auth_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    identity_id UUID REFERENCES auth_identities(id) ON DELETE SET NULL,

    event_type VARCHAR(50) NOT NULL
        CHECK (event_type IN (
            'LOGIN_SUCCESS',
            'LOGIN_FAILED',
            'OTP_SENT',
            'OTP_VERIFIED',
            'LOGOUT',
            'REFRESH_SUCCESS',
            'REFRESH_FAILED',
            'SESSION_REVOKED',
            'PASSWORD_CHANGED'
        )),

    ip_address VARCHAR(100),
    user_agent TEXT,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_auth_logs_user ON auth_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_auth_logs_identity ON auth_logs(identity_id);
CREATE INDEX IF NOT EXISTS idx_auth_logs_event ON auth_logs(event_type);
CREATE INDEX IF NOT EXISTS idx_auth_logs_time ON auth_logs(created_at);


-- PASSWORD RESET TOKENS
CREATE TABLE IF NOT EXISTS password_reset_tokens (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    identity_id UUID NOT NULL REFERENCES auth_identities(id) ON DELETE CASCADE,

    reset_token_hash TEXT NOT NULL,
    expires_at TIMESTAMP NOT NULL,

    used BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_password_reset_identity ON password_reset_tokens(identity_id);
CREATE INDEX IF NOT EXISTS idx_password_reset_expires ON password_reset_tokens(expires_at);


-- =========================================================
-- SHOP SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS shops (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    owner_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    name VARCHAR(200) NOT NULL,
    description TEXT,

    category VARCHAR(100) NOT NULL,

    address TEXT NOT NULL,
    city VARCHAR(100),
    state VARCHAR(100),
    pincode VARCHAR(20),

    latitude DECIMAL(9,6) NOT NULL,
    longitude DECIMAL(9,6) NOT NULL,

    opening_time TIME NOT NULL,
    closing_time TIME NOT NULL,

    avg_service_time_min INT NOT NULL DEFAULT 10 CHECK (avg_service_time_min > 0),

    shop_status VARCHAR(40) NOT NULL DEFAULT 'DRAFT'
        CHECK (shop_status IN (
            'DRAFT',
            'PENDING_APPROVAL',
            'APPROVED',
            'REJECTED',
            'BLOCKED',
            'CLOSED_TEMPORARILY',
            'DELETED'
        )),

    is_priority_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    priority_fee INT DEFAULT 0 CHECK (priority_fee >= 0),

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_shops_owner ON shops(owner_user_id);
CREATE INDEX IF NOT EXISTS idx_shops_status ON shops(shop_status);
CREATE INDEX IF NOT EXISTS idx_shops_category ON shops(category);
CREATE INDEX IF NOT EXISTS idx_shops_location ON shops(latitude, longitude);

DROP TRIGGER IF EXISTS trg_shops_updated ON shops;
CREATE TRIGGER trg_shops_updated
BEFORE UPDATE ON shops
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS shop_settings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL UNIQUE REFERENCES shops(id) ON DELETE CASCADE,

    token_mode VARCHAR(50) NOT NULL DEFAULT 'UNLIMITED'
        CHECK (token_mode IN ('UNLIMITED', 'DAILY_LIMIT', 'SLOT_BASED', 'HYBRID')),

    max_tokens_per_day INT CHECK (max_tokens_per_day >= 0),

    allow_walkin BOOLEAN NOT NULL DEFAULT TRUE,
    allow_appointments BOOLEAN NOT NULL DEFAULT FALSE,

    allow_cancellation BOOLEAN NOT NULL DEFAULT TRUE,
    cancellation_deadline_min INT NOT NULL DEFAULT 30 CHECK (cancellation_deadline_min >= 0),

    checkin_required BOOLEAN NOT NULL DEFAULT TRUE,
    no_show_expiry_min INT NOT NULL DEFAULT 15 CHECK (no_show_expiry_min >= 0),

    priority_serving_rule VARCHAR(50) NOT NULL DEFAULT 'AFTER_N_NORMAL'
        CHECK (priority_serving_rule IN ('PRIORITY_FIRST', 'AFTER_N_NORMAL')),

    priority_after_n INT DEFAULT 3 CHECK (priority_after_n >= 1),

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_shop_settings_mode ON shop_settings(token_mode);

DROP TRIGGER IF EXISTS trg_shop_settings_updated ON shop_settings;
CREATE TRIGGER trg_shop_settings_updated
BEFORE UPDATE ON shop_settings
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS shop_capacity_overrides (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,

    date DATE NOT NULL,
    max_tokens_override INT CHECK (max_tokens_override >= 0),
    is_holiday BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_shop_capacity_override UNIQUE (shop_id, date)
);

CREATE INDEX IF NOT EXISTS idx_capacity_shop_date ON shop_capacity_overrides(shop_id, date);


CREATE TABLE IF NOT EXISTS stripe_accounts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL UNIQUE REFERENCES shops(id) ON DELETE CASCADE,

    stripe_account_id VARCHAR(255) UNIQUE NOT NULL,

    onboarding_completed BOOLEAN NOT NULL DEFAULT FALSE,
    payouts_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    charges_enabled BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_stripe_accounts_shop ON stripe_accounts(shop_id);

DROP TRIGGER IF EXISTS trg_stripe_accounts_updated ON stripe_accounts;
CREATE TRIGGER trg_stripe_accounts_updated
BEFORE UPDATE ON stripe_accounts
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- =========================================================
-- SLOT SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS slot_schedule (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,

    date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,

    capacity INT NOT NULL CHECK (capacity >= 0),
    booked_count INT NOT NULL DEFAULT 0 CHECK (booked_count >= 0),

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_slot UNIQUE (shop_id, date, start_time, end_time)
);

CREATE INDEX IF NOT EXISTS idx_slots_shop_date ON slot_schedule(shop_id, date);


-- =========================================================
-- TOKENS + QUEUE SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS tokens (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    token_number INT NOT NULL CHECK (token_number > 0),

    token_type VARCHAR(30) NOT NULL
        CHECK (token_type IN ('NORMAL', 'PRIORITY', 'SLOT')),

    slot_id UUID REFERENCES slot_schedule(id) ON DELETE SET NULL,

    status VARCHAR(40) NOT NULL DEFAULT 'WAITING'
        CHECK (status IN (
            'CREATED',
            'WAITING',
            'IN_PROGRESS',
            'SERVED',
            'SKIPPED',
            'CANCELED_BY_USER',
            'CANCELED_BY_SHOP',
            'NO_SHOW',
            'EXPIRED',
            'RESCHEDULED',
            'REFUNDED'
        )),

    is_checked_in BOOLEAN NOT NULL DEFAULT FALSE,
    checked_in_at TIMESTAMP,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_tokens_shop_status ON tokens(shop_id, status);
CREATE INDEX IF NOT EXISTS idx_tokens_shop_created ON tokens(shop_id, created_at);
CREATE INDEX IF NOT EXISTS idx_tokens_user_shop ON tokens(user_id, shop_id);
CREATE INDEX IF NOT EXISTS idx_tokens_slot ON tokens(slot_id);

CREATE UNIQUE INDEX IF NOT EXISTS uq_active_token_per_shop
ON tokens(user_id, shop_id)
WHERE status IN ('WAITING', 'IN_PROGRESS');

DROP TRIGGER IF EXISTS trg_tokens_updated ON tokens;
CREATE TRIGGER trg_tokens_updated
BEFORE UPDATE ON tokens
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS token_status_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    token_id UUID NOT NULL REFERENCES tokens(id) ON DELETE CASCADE,

    old_status VARCHAR(40),
    new_status VARCHAR(40) NOT NULL,

    updated_by UUID REFERENCES users(id) ON DELETE SET NULL,

    reason TEXT,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_token_history_token ON token_status_history(token_id);
CREATE INDEX IF NOT EXISTS idx_token_history_created ON token_status_history(created_at);


-- =========================================================
-- QR SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS qr_codes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL UNIQUE REFERENCES shops(id) ON DELETE CASCADE,

    qr_token VARCHAR(255) NOT NULL UNIQUE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_qr_codes_shop ON qr_codes(shop_id);


CREATE TABLE IF NOT EXISTS qr_scan_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,

    scanned_at TIMESTAMP NOT NULL DEFAULT NOW(),

    ip_address VARCHAR(100),
    device_info TEXT
);

CREATE INDEX IF NOT EXISTS idx_qr_scan_shop ON qr_scan_logs(shop_id);
CREATE INDEX IF NOT EXISTS idx_qr_scan_user ON qr_scan_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_qr_scan_time ON qr_scan_logs(scanned_at);


-- =========================================================
-- CHECKIN SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS checkins (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    token_id UUID NOT NULL UNIQUE REFERENCES tokens(id) ON DELETE CASCADE,

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    checkin_time TIMESTAMP NOT NULL DEFAULT NOW(),
    checkout_time TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_checkins_shop ON checkins(shop_id);
CREATE INDEX IF NOT EXISTS idx_checkins_user ON checkins(user_id);


-- =========================================================
-- PAYMENTS SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS payments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    token_id UUID REFERENCES tokens(id) ON DELETE SET NULL,

    stripe_payment_intent_id VARCHAR(255),
    stripe_checkout_session_id VARCHAR(255),

    amount INT NOT NULL CHECK (amount >= 0),
    platform_fee INT NOT NULL DEFAULT 0 CHECK (platform_fee >= 0),

    currency VARCHAR(10) NOT NULL DEFAULT 'INR',

    payment_status VARCHAR(30) NOT NULL DEFAULT 'PENDING'
        CHECK (payment_status IN ('PENDING', 'SUCCEEDED', 'FAILED', 'REFUNDED')),

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_payments_shop ON payments(shop_id);
CREATE INDEX IF NOT EXISTS idx_payments_user ON payments(user_id);
CREATE INDEX IF NOT EXISTS idx_payments_token ON payments(token_id);
CREATE INDEX IF NOT EXISTS idx_payments_intent ON payments(stripe_payment_intent_id);

DROP TRIGGER IF EXISTS trg_payments_updated ON payments;
CREATE TRIGGER trg_payments_updated
BEFORE UPDATE ON payments
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS refunds (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    payment_id UUID NOT NULL REFERENCES payments(id) ON DELETE CASCADE,

    stripe_refund_id VARCHAR(255),

    refund_amount INT NOT NULL CHECK (refund_amount >= 0),

    refund_status VARCHAR(30) NOT NULL DEFAULT 'PENDING'
        CHECK (refund_status IN ('PENDING', 'APPROVED', 'REJECTED', 'PROCESSED', 'FAILED')),

    reason TEXT,

    requested_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    processed_by UUID REFERENCES users(id) ON DELETE SET NULL,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_refunds_payment ON refunds(payment_id);
CREATE INDEX IF NOT EXISTS idx_refunds_status ON refunds(refund_status);

DROP TRIGGER IF EXISTS trg_refunds_updated ON refunds;
CREATE TRIGGER trg_refunds_updated
BEFORE UPDATE ON refunds
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- =========================================================
-- DISPUTES + SUPPORT SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS disputes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    token_id UUID REFERENCES tokens(id) ON DELETE SET NULL,
    payment_id UUID REFERENCES payments(id) ON DELETE SET NULL,

    dispute_type VARCHAR(50) NOT NULL
        CHECK (dispute_type IN ('PAYMENT', 'TOKEN', 'BEHAVIOR', 'DELAY', 'OTHER')),

    description TEXT NOT NULL,

    status VARCHAR(30) NOT NULL DEFAULT 'OPEN'
        CHECK (status IN ('OPEN', 'IN_REVIEW', 'RESOLVED', 'CLOSED')),

    resolution_note TEXT,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_disputes_shop ON disputes(shop_id);
CREATE INDEX IF NOT EXISTS idx_disputes_user ON disputes(user_id);
CREATE INDEX IF NOT EXISTS idx_disputes_status ON disputes(status);

DROP TRIGGER IF EXISTS trg_disputes_updated ON disputes;
CREATE TRIGGER trg_disputes_updated
BEFORE UPDATE ON disputes
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS support_tickets (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    created_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    shop_id UUID REFERENCES shops(id) ON DELETE SET NULL,
    token_id UUID REFERENCES tokens(id) ON DELETE SET NULL,
    payment_id UUID REFERENCES payments(id) ON DELETE SET NULL,

    category VARCHAR(50) NOT NULL
        CHECK (category IN (
            'PAYMENT_ISSUE',
            'TOKEN_ISSUE',
            'REFUND_REQUEST',
            'QUEUE_DELAY',
            'SHOP_MISBEHAVIOR',
            'TECHNICAL_BUG',
            'OTHER'
        )),

    subject VARCHAR(255) NOT NULL,

    status VARCHAR(30) NOT NULL DEFAULT 'OPEN'
        CHECK (status IN ('OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED')),

    priority VARCHAR(20) NOT NULL DEFAULT 'MEDIUM'
        CHECK (priority IN ('LOW', 'MEDIUM', 'HIGH')),

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_support_tickets_user ON support_tickets(created_by);
CREATE INDEX IF NOT EXISTS idx_support_tickets_status ON support_tickets(status);

DROP TRIGGER IF EXISTS trg_support_tickets_updated ON support_tickets;
CREATE TRIGGER trg_support_tickets_updated
BEFORE UPDATE ON support_tickets
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS ticket_messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    ticket_id UUID NOT NULL REFERENCES support_tickets(id) ON DELETE CASCADE,
    sender_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    message TEXT NOT NULL,
    attachment_url TEXT,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ticket_messages_ticket ON ticket_messages(ticket_id);


-- =========================================================
-- REVIEW SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS reviews (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    token_id UUID NOT NULL REFERENCES tokens(id) ON DELETE CASCADE,

    rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_text TEXT,

    is_hidden BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

ALTER TABLE reviews
DROP CONSTRAINT IF EXISTS uq_review;

ALTER TABLE reviews
ADD CONSTRAINT uq_review UNIQUE (shop_id, user_id, token_id);

CREATE INDEX IF NOT EXISTS idx_reviews_shop ON reviews(shop_id);
CREATE INDEX IF NOT EXISTS idx_reviews_rating ON reviews(shop_id, rating);


CREATE TABLE IF NOT EXISTS review_tags (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    review_id UUID NOT NULL REFERENCES reviews(id) ON DELETE CASCADE,

    tag VARCHAR(100) NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_review_tags_review ON review_tags(review_id);


-- =========================================================
-- ADMIN SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS admin_actions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    admin_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    action_type VARCHAR(50) NOT NULL,
    entity_type VARCHAR(50) NOT NULL,
    entity_id UUID NOT NULL,

    reason TEXT,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_admin_actions_admin ON admin_actions(admin_id);
CREATE INDEX IF NOT EXISTS idx_admin_actions_entity ON admin_actions(entity_type, entity_id);


-- =========================================================
-- ANALYTICS SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS shop_daily_stats (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,

    date DATE NOT NULL,

    total_tokens_issued INT NOT NULL DEFAULT 0,
    total_tokens_served INT NOT NULL DEFAULT 0,
    total_tokens_canceled INT NOT NULL DEFAULT 0,
    total_tokens_no_show INT NOT NULL DEFAULT 0,

    avg_wait_time_min FLOAT DEFAULT 0,

    qr_scans INT NOT NULL DEFAULT 0,
    unique_visitors INT NOT NULL DEFAULT 0,

    priority_revenue INT NOT NULL DEFAULT 0,
    refunds_count INT NOT NULL DEFAULT 0,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_shop_daily UNIQUE (shop_id, date)
);

CREATE INDEX IF NOT EXISTS idx_shop_daily_stats_shop_date ON shop_daily_stats(shop_id, date);
-- =========================================================
-- QueueLess PostgreSQL Full Schema
-- Database Name: queueless
-- File: QueueLess.sql
-- =========================================================

-- -----------------------------
-- Extensions
-- -----------------------------
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- -----------------------------
-- Common Trigger Function
-- -----------------------------
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- =========================================================
-- AUTH + USER SYSTEM
-- =========================================================

-- USERS (Profile only)
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(150) NOT NULL,
    role VARCHAR(30) NOT NULL CHECK (role IN ('CUSTOMER', 'SHOPKEEPER', 'ADMIN')),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);

DROP TRIGGER IF EXISTS trg_users_updated ON users;
CREATE TRIGGER trg_users_updated
BEFORE UPDATE ON users
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- AUTH IDENTITIES (Multi-provider)
CREATE TABLE IF NOT EXISTS auth_identities (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    provider VARCHAR(30) NOT NULL
        CHECK (provider IN ('EMAIL', 'PHONE', 'GOOGLE')),

    identifier VARCHAR(255) NOT NULL,

    email VARCHAR(255),
    phone VARCHAR(20),

    password_hash TEXT,

    is_verified BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_auth_identity_provider_identifier
ON auth_identities(provider, identifier);

CREATE INDEX IF NOT EXISTS idx_auth_identity_user ON auth_identities(user_id);
CREATE INDEX IF NOT EXISTS idx_auth_identity_email ON auth_identities(email);
CREATE INDEX IF NOT EXISTS idx_auth_identity_phone ON auth_identities(phone);

DROP TRIGGER IF EXISTS trg_auth_identities_updated ON auth_identities;
CREATE TRIGGER trg_auth_identities_updated
BEFORE UPDATE ON auth_identities
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- OTP VERIFICATIONS
CREATE TABLE IF NOT EXISTS otp_verifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    identity_id UUID REFERENCES auth_identities(id) ON DELETE CASCADE,

    provider VARCHAR(30) NOT NULL
        CHECK (provider IN ('EMAIL', 'PHONE')),

    destination VARCHAR(255) NOT NULL,

    otp_hash TEXT NOT NULL,
    expires_at TIMESTAMP NOT NULL,

    attempts INT NOT NULL DEFAULT 0 CHECK (attempts >= 0),
    max_attempts INT NOT NULL DEFAULT 5 CHECK (max_attempts > 0),

    is_used BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_otp_destination ON otp_verifications(destination);
CREATE INDEX IF NOT EXISTS idx_otp_expires ON otp_verifications(expires_at);
CREATE INDEX IF NOT EXISTS idx_otp_identity ON otp_verifications(identity_id);


-- USER SESSIONS
CREATE TABLE IF NOT EXISTS user_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    refresh_token_hash TEXT NOT NULL,

    user_agent TEXT,
    ip_address VARCHAR(100),

    is_revoked BOOLEAN NOT NULL DEFAULT FALSE,

    expires_at TIMESTAMP NOT NULL,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_user_sessions_user ON user_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_user_sessions_expires ON user_sessions(expires_at);
CREATE INDEX IF NOT EXISTS idx_user_sessions_revoked ON user_sessions(is_revoked);

DROP TRIGGER IF EXISTS trg_user_sessions_updated ON user_sessions;
CREATE TRIGGER trg_user_sessions_updated
BEFORE UPDATE ON user_sessions
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- AUTH LOGS
CREATE TABLE IF NOT EXISTS auth_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    identity_id UUID REFERENCES auth_identities(id) ON DELETE SET NULL,

    event_type VARCHAR(50) NOT NULL
        CHECK (event_type IN (
            'LOGIN_SUCCESS',
            'LOGIN_FAILED',
            'OTP_SENT',
            'OTP_VERIFIED',
            'LOGOUT',
            'REFRESH_SUCCESS',
            'REFRESH_FAILED',
            'SESSION_REVOKED',
            'PASSWORD_CHANGED'
        )),

    ip_address VARCHAR(100),
    user_agent TEXT,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_auth_logs_user ON auth_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_auth_logs_identity ON auth_logs(identity_id);
CREATE INDEX IF NOT EXISTS idx_auth_logs_event ON auth_logs(event_type);
CREATE INDEX IF NOT EXISTS idx_auth_logs_time ON auth_logs(created_at);


-- PASSWORD RESET TOKENS
CREATE TABLE IF NOT EXISTS password_reset_tokens (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    identity_id UUID NOT NULL REFERENCES auth_identities(id) ON DELETE CASCADE,

    reset_token_hash TEXT NOT NULL,
    expires_at TIMESTAMP NOT NULL,

    used BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_password_reset_identity ON password_reset_tokens(identity_id);
CREATE INDEX IF NOT EXISTS idx_password_reset_expires ON password_reset_tokens(expires_at);


-- =========================================================
-- SHOP SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS shops (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    owner_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    name VARCHAR(200) NOT NULL,
    description TEXT,

    category VARCHAR(100) NOT NULL,

    address TEXT NOT NULL,
    city VARCHAR(100),
    state VARCHAR(100),
    pincode VARCHAR(20),

    latitude DECIMAL(9,6) NOT NULL,
    longitude DECIMAL(9,6) NOT NULL,

    opening_time TIME NOT NULL,
    closing_time TIME NOT NULL,

    avg_service_time_min INT NOT NULL DEFAULT 10 CHECK (avg_service_time_min > 0),

    shop_status VARCHAR(40) NOT NULL DEFAULT 'DRAFT'
        CHECK (shop_status IN (
            'DRAFT',
            'PENDING_APPROVAL',
            'APPROVED',
            'REJECTED',
            'BLOCKED',
            'CLOSED_TEMPORARILY',
            'DELETED'
        )),

    is_priority_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    priority_fee INT DEFAULT 0 CHECK (priority_fee >= 0),

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_shops_owner ON shops(owner_user_id);
CREATE INDEX IF NOT EXISTS idx_shops_status ON shops(shop_status);
CREATE INDEX IF NOT EXISTS idx_shops_category ON shops(category);
CREATE INDEX IF NOT EXISTS idx_shops_location ON shops(latitude, longitude);

DROP TRIGGER IF EXISTS trg_shops_updated ON shops;
CREATE TRIGGER trg_shops_updated
BEFORE UPDATE ON shops
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS shop_settings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL UNIQUE REFERENCES shops(id) ON DELETE CASCADE,

    token_mode VARCHAR(50) NOT NULL DEFAULT 'UNLIMITED'
        CHECK (token_mode IN ('UNLIMITED', 'DAILY_LIMIT', 'SLOT_BASED', 'HYBRID')),

    max_tokens_per_day INT CHECK (max_tokens_per_day >= 0),

    allow_walkin BOOLEAN NOT NULL DEFAULT TRUE,
    allow_appointments BOOLEAN NOT NULL DEFAULT FALSE,

    allow_cancellation BOOLEAN NOT NULL DEFAULT TRUE,
    cancellation_deadline_min INT NOT NULL DEFAULT 30 CHECK (cancellation_deadline_min >= 0),

    checkin_required BOOLEAN NOT NULL DEFAULT TRUE,
    no_show_expiry_min INT NOT NULL DEFAULT 15 CHECK (no_show_expiry_min >= 0),

    priority_serving_rule VARCHAR(50) NOT NULL DEFAULT 'AFTER_N_NORMAL'
        CHECK (priority_serving_rule IN ('PRIORITY_FIRST', 'AFTER_N_NORMAL')),

    priority_after_n INT DEFAULT 3 CHECK (priority_after_n >= 1),

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_shop_settings_mode ON shop_settings(token_mode);

DROP TRIGGER IF EXISTS trg_shop_settings_updated ON shop_settings;
CREATE TRIGGER trg_shop_settings_updated
BEFORE UPDATE ON shop_settings
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS shop_capacity_overrides (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,

    date DATE NOT NULL,
    max_tokens_override INT CHECK (max_tokens_override >= 0),
    is_holiday BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_shop_capacity_override UNIQUE (shop_id, date)
);

CREATE INDEX IF NOT EXISTS idx_capacity_shop_date ON shop_capacity_overrides(shop_id, date);


CREATE TABLE IF NOT EXISTS stripe_accounts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL UNIQUE REFERENCES shops(id) ON DELETE CASCADE,

    stripe_account_id VARCHAR(255) UNIQUE NOT NULL,

    onboarding_completed BOOLEAN NOT NULL DEFAULT FALSE,
    payouts_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    charges_enabled BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_stripe_accounts_shop ON stripe_accounts(shop_id);

DROP TRIGGER IF EXISTS trg_stripe_accounts_updated ON stripe_accounts;
CREATE TRIGGER trg_stripe_accounts_updated
BEFORE UPDATE ON stripe_accounts
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- =========================================================
-- SLOT SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS slot_schedule (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,

    date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,

    capacity INT NOT NULL CHECK (capacity >= 0),
    booked_count INT NOT NULL DEFAULT 0 CHECK (booked_count >= 0),

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_slot UNIQUE (shop_id, date, start_time, end_time)
);

CREATE INDEX IF NOT EXISTS idx_slots_shop_date ON slot_schedule(shop_id, date);


-- =========================================================
-- TOKENS + QUEUE SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS tokens (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    token_number INT NOT NULL CHECK (token_number > 0),

    token_type VARCHAR(30) NOT NULL
        CHECK (token_type IN ('NORMAL', 'PRIORITY', 'SLOT')),

    slot_id UUID REFERENCES slot_schedule(id) ON DELETE SET NULL,

    status VARCHAR(40) NOT NULL DEFAULT 'WAITING'
        CHECK (status IN (
            'CREATED',
            'WAITING',
            'IN_PROGRESS',
            'SERVED',
            'SKIPPED',
            'CANCELED_BY_USER',
            'CANCELED_BY_SHOP',
            'NO_SHOW',
            'EXPIRED',
            'RESCHEDULED',
            'REFUNDED'
        )),

    is_checked_in BOOLEAN NOT NULL DEFAULT FALSE,
    checked_in_at TIMESTAMP,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_tokens_shop_status ON tokens(shop_id, status);
CREATE INDEX IF NOT EXISTS idx_tokens_shop_created ON tokens(shop_id, created_at);
CREATE INDEX IF NOT EXISTS idx_tokens_user_shop ON tokens(user_id, shop_id);
CREATE INDEX IF NOT EXISTS idx_tokens_slot ON tokens(slot_id);

CREATE UNIQUE INDEX IF NOT EXISTS uq_active_token_per_shop
ON tokens(user_id, shop_id)
WHERE status IN ('WAITING', 'IN_PROGRESS');

DROP TRIGGER IF EXISTS trg_tokens_updated ON tokens;
CREATE TRIGGER trg_tokens_updated
BEFORE UPDATE ON tokens
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS token_status_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    token_id UUID NOT NULL REFERENCES tokens(id) ON DELETE CASCADE,

    old_status VARCHAR(40),
    new_status VARCHAR(40) NOT NULL,

    updated_by UUID REFERENCES users(id) ON DELETE SET NULL,

    reason TEXT,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_token_history_token ON token_status_history(token_id);
CREATE INDEX IF NOT EXISTS idx_token_history_created ON token_status_history(created_at);


-- =========================================================
-- QR SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS qr_codes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL UNIQUE REFERENCES shops(id) ON DELETE CASCADE,

    qr_token VARCHAR(255) NOT NULL UNIQUE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_qr_codes_shop ON qr_codes(shop_id);


CREATE TABLE IF NOT EXISTS qr_scan_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,

    scanned_at TIMESTAMP NOT NULL DEFAULT NOW(),

    ip_address VARCHAR(100),
    device_info TEXT
);

CREATE INDEX IF NOT EXISTS idx_qr_scan_shop ON qr_scan_logs(shop_id);
CREATE INDEX IF NOT EXISTS idx_qr_scan_user ON qr_scan_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_qr_scan_time ON qr_scan_logs(scanned_at);


-- =========================================================
-- CHECKIN SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS checkins (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    token_id UUID NOT NULL UNIQUE REFERENCES tokens(id) ON DELETE CASCADE,

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    checkin_time TIMESTAMP NOT NULL DEFAULT NOW(),
    checkout_time TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_checkins_shop ON checkins(shop_id);
CREATE INDEX IF NOT EXISTS idx_checkins_user ON checkins(user_id);


-- =========================================================
-- PAYMENTS SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS payments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    token_id UUID REFERENCES tokens(id) ON DELETE SET NULL,

    stripe_payment_intent_id VARCHAR(255),
    stripe_checkout_session_id VARCHAR(255),

    amount INT NOT NULL CHECK (amount >= 0),
    platform_fee INT NOT NULL DEFAULT 0 CHECK (platform_fee >= 0),

    currency VARCHAR(10) NOT NULL DEFAULT 'INR',

    payment_status VARCHAR(30) NOT NULL DEFAULT 'PENDING'
        CHECK (payment_status IN ('PENDING', 'SUCCEEDED', 'FAILED', 'REFUNDED')),

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_payments_shop ON payments(shop_id);
CREATE INDEX IF NOT EXISTS idx_payments_user ON payments(user_id);
CREATE INDEX IF NOT EXISTS idx_payments_token ON payments(token_id);
CREATE INDEX IF NOT EXISTS idx_payments_intent ON payments(stripe_payment_intent_id);

DROP TRIGGER IF EXISTS trg_payments_updated ON payments;
CREATE TRIGGER trg_payments_updated
BEFORE UPDATE ON payments
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS refunds (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    payment_id UUID NOT NULL REFERENCES payments(id) ON DELETE CASCADE,

    stripe_refund_id VARCHAR(255),

    refund_amount INT NOT NULL CHECK (refund_amount >= 0),

    refund_status VARCHAR(30) NOT NULL DEFAULT 'PENDING'
        CHECK (refund_status IN ('PENDING', 'APPROVED', 'REJECTED', 'PROCESSED', 'FAILED')),

    reason TEXT,

    requested_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    processed_by UUID REFERENCES users(id) ON DELETE SET NULL,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_refunds_payment ON refunds(payment_id);
CREATE INDEX IF NOT EXISTS idx_refunds_status ON refunds(refund_status);

DROP TRIGGER IF EXISTS trg_refunds_updated ON refunds;
CREATE TRIGGER trg_refunds_updated
BEFORE UPDATE ON refunds
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- =========================================================
-- DISPUTES + SUPPORT SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS disputes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    token_id UUID REFERENCES tokens(id) ON DELETE SET NULL,
    payment_id UUID REFERENCES payments(id) ON DELETE SET NULL,

    dispute_type VARCHAR(50) NOT NULL
        CHECK (dispute_type IN ('PAYMENT', 'TOKEN', 'BEHAVIOR', 'DELAY', 'OTHER')),

    description TEXT NOT NULL,

    status VARCHAR(30) NOT NULL DEFAULT 'OPEN'
        CHECK (status IN ('OPEN', 'IN_REVIEW', 'RESOLVED', 'CLOSED')),

    resolution_note TEXT,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_disputes_shop ON disputes(shop_id);
CREATE INDEX IF NOT EXISTS idx_disputes_user ON disputes(user_id);
CREATE INDEX IF NOT EXISTS idx_disputes_status ON disputes(status);

DROP TRIGGER IF EXISTS trg_disputes_updated ON disputes;
CREATE TRIGGER trg_disputes_updated
BEFORE UPDATE ON disputes
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS support_tickets (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    created_by UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    shop_id UUID REFERENCES shops(id) ON DELETE SET NULL,
    token_id UUID REFERENCES tokens(id) ON DELETE SET NULL,
    payment_id UUID REFERENCES payments(id) ON DELETE SET NULL,

    category VARCHAR(50) NOT NULL
        CHECK (category IN (
            'PAYMENT_ISSUE',
            'TOKEN_ISSUE',
            'REFUND_REQUEST',
            'QUEUE_DELAY',
            'SHOP_MISBEHAVIOR',
            'TECHNICAL_BUG',
            'OTHER'
        )),

    subject VARCHAR(255) NOT NULL,

    status VARCHAR(30) NOT NULL DEFAULT 'OPEN'
        CHECK (status IN ('OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED')),

    priority VARCHAR(20) NOT NULL DEFAULT 'MEDIUM'
        CHECK (priority IN ('LOW', 'MEDIUM', 'HIGH')),

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_support_tickets_user ON support_tickets(created_by);
CREATE INDEX IF NOT EXISTS idx_support_tickets_status ON support_tickets(status);

DROP TRIGGER IF EXISTS trg_support_tickets_updated ON support_tickets;
CREATE TRIGGER trg_support_tickets_updated
BEFORE UPDATE ON support_tickets
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


CREATE TABLE IF NOT EXISTS ticket_messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    ticket_id UUID NOT NULL REFERENCES support_tickets(id) ON DELETE CASCADE,
    sender_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    message TEXT NOT NULL,
    attachment_url TEXT,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ticket_messages_ticket ON ticket_messages(ticket_id);


-- =========================================================
-- REVIEW SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS reviews (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    token_id UUID NOT NULL REFERENCES tokens(id) ON DELETE CASCADE,

    rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_text TEXT,

    is_hidden BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

ALTER TABLE reviews
DROP CONSTRAINT IF EXISTS uq_review;

ALTER TABLE reviews
ADD CONSTRAINT uq_review UNIQUE (shop_id, user_id, token_id);

CREATE INDEX IF NOT EXISTS idx_reviews_shop ON reviews(shop_id);
CREATE INDEX IF NOT EXISTS idx_reviews_rating ON reviews(shop_id, rating);


CREATE TABLE IF NOT EXISTS review_tags (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    review_id UUID NOT NULL REFERENCES reviews(id) ON DELETE CASCADE,

    tag VARCHAR(100) NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_review_tags_review ON review_tags(review_id);


-- =========================================================
-- ADMIN SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS admin_actions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    admin_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    action_type VARCHAR(50) NOT NULL,
    entity_type VARCHAR(50) NOT NULL,
    entity_id UUID NOT NULL,

    reason TEXT,

    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_admin_actions_admin ON admin_actions(admin_id);
CREATE INDEX IF NOT EXISTS idx_admin_actions_entity ON admin_actions(entity_type, entity_id);


-- =========================================================
-- ANALYTICS SYSTEM
-- =========================================================

CREATE TABLE IF NOT EXISTS shop_daily_stats (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    shop_id UUID NOT NULL REFERENCES shops(id) ON DELETE CASCADE,

    date DATE NOT NULL,

    total_tokens_issued INT NOT NULL DEFAULT 0,
    total_tokens_served INT NOT NULL DEFAULT 0,
    total_tokens_canceled INT NOT NULL DEFAULT 0,
    total_tokens_no_show INT NOT NULL DEFAULT 0,

    avg_wait_time_min FLOAT DEFAULT 0,

    qr_scans INT NOT NULL DEFAULT 0,
    unique_visitors INT NOT NULL DEFAULT 0,

    priority_revenue INT NOT NULL DEFAULT 0,
    refunds_count INT NOT NULL DEFAULT 0,

    created_at TIMESTAMP NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_shop_daily UNIQUE (shop_id, date)
);

CREATE INDEX IF NOT EXISTS idx_shop_daily_stats_shop_date ON shop_daily_stats(shop_id, date);
