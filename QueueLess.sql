CREATE TABLE "users" (
  "id" uuid PRIMARY KEY,
  "name" varchar,
  "email" varchar UNIQUE,
  "phone" varchar,
  "password_hash" text,
  "role" varchar,
  "is_active" boolean,
  "created_at" timestamp,
  "updated_at" timestamp
);

CREATE TABLE "user_sessions" (
  "id" uuid PRIMARY KEY,
  "user_id" uuid NOT NULL,
  "refresh_token_hash" text,
  "user_agent" text,
  "ip_address" varchar,
  "is_revoked" boolean,
  "expires_at" timestamp,
  "created_at" timestamp,
  "updated_at" timestamp
);

CREATE TABLE "auth_logs" (
  "id" uuid PRIMARY KEY,
  "user_id" uuid,
  "event_type" varchar,
  "ip_address" varchar,
  "user_agent" text,
  "created_at" timestamp
);

CREATE TABLE "password_reset_tokens" (
  "id" uuid PRIMARY KEY,
  "user_id" uuid NOT NULL,
  "reset_token_hash" text,
  "expires_at" timestamp,
  "used" boolean,
  "created_at" timestamp
);

CREATE TABLE "shops" (
  "id" uuid PRIMARY KEY,
  "owner_user_id" uuid NOT NULL,
  "name" varchar,
  "description" text,
  "category" varchar,
  "address" text,
  "city" varchar,
  "state" varchar,
  "pincode" varchar,
  "latitude" decimal,
  "longitude" decimal,
  "opening_time" time,
  "closing_time" time,
  "avg_service_time_min" int,
  "shop_status" varchar,
  "is_priority_enabled" boolean,
  "priority_fee" int,
  "created_at" timestamp,
  "updated_at" timestamp
);

CREATE TABLE "shop_settings" (
  "id" uuid PRIMARY KEY,
  "shop_id" uuid UNIQUE NOT NULL,
  "token_mode" varchar,
  "max_tokens_per_day" int,
  "allow_walkin" boolean,
  "allow_appointments" boolean,
  "allow_cancellation" boolean,
  "cancellation_deadline_min" int,
  "checkin_required" boolean,
  "no_show_expiry_min" int,
  "priority_serving_rule" varchar,
  "priority_after_n" int,
  "created_at" timestamp,
  "updated_at" timestamp
);

CREATE TABLE "shop_capacity_overrides" (
  "id" uuid PRIMARY KEY,
  "shop_id" uuid NOT NULL,
  "date" date,
  "max_tokens_override" int,
  "is_holiday" boolean,
  "created_at" timestamp
);

CREATE TABLE "stripe_accounts" (
  "id" uuid PRIMARY KEY,
  "shop_id" uuid UNIQUE NOT NULL,
  "stripe_account_id" varchar UNIQUE,
  "onboarding_completed" boolean,
  "payouts_enabled" boolean,
  "charges_enabled" boolean,
  "created_at" timestamp,
  "updated_at" timestamp
);

CREATE TABLE "slot_schedule" (
  "id" uuid PRIMARY KEY,
  "shop_id" uuid NOT NULL,
  "date" date,
  "start_time" time,
  "end_time" time,
  "capacity" int,
  "booked_count" int,
  "created_at" timestamp
);

CREATE TABLE "tokens" (
  "id" uuid PRIMARY KEY,
  "shop_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "token_number" int,
  "token_type" varchar,
  "slot_id" uuid,
  "status" varchar,
  "is_checked_in" boolean,
  "checked_in_at" timestamp,
  "created_at" timestamp,
  "updated_at" timestamp
);

CREATE TABLE "token_status_history" (
  "id" uuid PRIMARY KEY,
  "token_id" uuid NOT NULL,
  "old_status" varchar,
  "new_status" varchar,
  "updated_by" uuid,
  "reason" text,
  "created_at" timestamp
);

CREATE TABLE "qr_codes" (
  "id" uuid PRIMARY KEY,
  "shop_id" uuid UNIQUE NOT NULL,
  "qr_token" varchar UNIQUE,
  "created_at" timestamp
);

CREATE TABLE "qr_scan_logs" (
  "id" uuid PRIMARY KEY,
  "shop_id" uuid NOT NULL,
  "user_id" uuid,
  "scanned_at" timestamp,
  "ip_address" varchar,
  "device_info" text
);

CREATE TABLE "checkins" (
  "id" uuid PRIMARY KEY,
  "token_id" uuid UNIQUE NOT NULL,
  "shop_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "checkin_time" timestamp,
  "checkout_time" timestamp
);

CREATE TABLE "payments" (
  "id" uuid PRIMARY KEY,
  "shop_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "token_id" uuid,
  "stripe_payment_intent_id" varchar,
  "stripe_checkout_session_id" varchar,
  "amount" int,
  "platform_fee" int,
  "currency" varchar,
  "payment_status" varchar,
  "created_at" timestamp,
  "updated_at" timestamp
);

CREATE TABLE "refunds" (
  "id" uuid PRIMARY KEY,
  "payment_id" uuid NOT NULL,
  "stripe_refund_id" varchar,
  "refund_amount" int,
  "refund_status" varchar,
  "reason" text,
  "requested_by" uuid NOT NULL,
  "processed_by" uuid,
  "created_at" timestamp,
  "updated_at" timestamp
);

CREATE TABLE "disputes" (
  "id" uuid PRIMARY KEY,
  "shop_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "token_id" uuid,
  "payment_id" uuid,
  "dispute_type" varchar,
  "description" text,
  "status" varchar,
  "resolution_note" text,
  "created_at" timestamp,
  "updated_at" timestamp
);

CREATE TABLE "support_tickets" (
  "id" uuid PRIMARY KEY,
  "created_by" uuid NOT NULL,
  "shop_id" uuid,
  "token_id" uuid,
  "payment_id" uuid,
  "category" varchar,
  "subject" varchar,
  "status" varchar,
  "priority" varchar,
  "created_at" timestamp,
  "updated_at" timestamp
);

CREATE TABLE "ticket_messages" (
  "id" uuid PRIMARY KEY,
  "ticket_id" uuid NOT NULL,
  "sender_id" uuid NOT NULL,
  "message" text,
  "attachment_url" text,
  "created_at" timestamp
);

CREATE TABLE "reviews" (
  "id" uuid PRIMARY KEY,
  "shop_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "token_id" uuid NOT NULL,
  "rating" int,
  "review_text" text,
  "is_hidden" boolean,
  "created_at" timestamp
);

CREATE TABLE "review_tags" (
  "id" uuid PRIMARY KEY,
  "review_id" uuid NOT NULL,
  "tag" varchar
);

CREATE TABLE "admin_actions" (
  "id" uuid PRIMARY KEY,
  "admin_id" uuid NOT NULL,
  "action_type" varchar,
  "entity_type" varchar,
  "entity_id" uuid,
  "reason" text,
  "created_at" timestamp
);

CREATE TABLE "shop_daily_stats" (
  "id" uuid PRIMARY KEY,
  "shop_id" uuid NOT NULL,
  "date" date,
  "total_tokens_issued" int,
  "total_tokens_served" int,
  "total_tokens_canceled" int,
  "total_tokens_no_show" int,
  "avg_wait_time_min" float,
  "qr_scans" int,
  "unique_visitors" int,
  "priority_revenue" int,
  "refunds_count" int,
  "created_at" timestamp
);

COMMENT ON COLUMN "users"."role" IS 'CUSTOMER | SHOPKEEPER | ADMIN';

COMMENT ON COLUMN "auth_logs"."event_type" IS 'LOGIN_SUCCESS | LOGIN_FAILED | LOGOUT | REFRESH_SUCCESS | REFRESH_FAILED | SESSION_REVOKED | PASSWORD_CHANGED';

COMMENT ON COLUMN "shops"."shop_status" IS 'DRAFT | PENDING_APPROVAL | APPROVED | REJECTED | BLOCKED | CLOSED_TEMPORARILY | DELETED';

COMMENT ON COLUMN "shop_settings"."token_mode" IS 'UNLIMITED | DAILY_LIMIT | SLOT_BASED | HYBRID';

COMMENT ON COLUMN "shop_settings"."priority_serving_rule" IS 'PRIORITY_FIRST | AFTER_N_NORMAL';

COMMENT ON COLUMN "tokens"."token_type" IS 'NORMAL | PRIORITY | SLOT';

COMMENT ON COLUMN "tokens"."status" IS 'CREATED | WAITING | IN_PROGRESS | SERVED | SKIPPED | CANCELED_BY_USER | CANCELED_BY_SHOP | NO_SHOW | EXPIRED | RESCHEDULED | REFUNDED';

COMMENT ON COLUMN "payments"."payment_status" IS 'PENDING | SUCCEEDED | FAILED | REFUNDED';

COMMENT ON COLUMN "refunds"."refund_status" IS 'PENDING | APPROVED | REJECTED | PROCESSED | FAILED';

COMMENT ON COLUMN "disputes"."dispute_type" IS 'PAYMENT | TOKEN | BEHAVIOR | DELAY | OTHER';

COMMENT ON COLUMN "disputes"."status" IS 'OPEN | IN_REVIEW | RESOLVED | CLOSED';

COMMENT ON COLUMN "support_tickets"."category" IS 'PAYMENT_ISSUE | TOKEN_ISSUE | REFUND_REQUEST | QUEUE_DELAY | SHOP_MISBEHAVIOR | TECHNICAL_BUG | OTHER';

COMMENT ON COLUMN "support_tickets"."status" IS 'OPEN | IN_PROGRESS | RESOLVED | CLOSED';

COMMENT ON COLUMN "support_tickets"."priority" IS 'LOW | MEDIUM | HIGH';

ALTER TABLE "user_sessions" ADD FOREIGN KEY ("user_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "auth_logs" ADD FOREIGN KEY ("user_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "password_reset_tokens" ADD FOREIGN KEY ("user_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "shops" ADD FOREIGN KEY ("owner_user_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "shop_settings" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "shop_capacity_overrides" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "stripe_accounts" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "slot_schedule" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "tokens" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "tokens" ADD FOREIGN KEY ("user_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "tokens" ADD FOREIGN KEY ("slot_id") REFERENCES "slot_schedule" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "token_status_history" ADD FOREIGN KEY ("token_id") REFERENCES "tokens" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "token_status_history" ADD FOREIGN KEY ("updated_by") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "qr_codes" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "qr_scan_logs" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "qr_scan_logs" ADD FOREIGN KEY ("user_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "checkins" ADD FOREIGN KEY ("token_id") REFERENCES "tokens" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "checkins" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "checkins" ADD FOREIGN KEY ("user_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "payments" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "payments" ADD FOREIGN KEY ("user_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "payments" ADD FOREIGN KEY ("token_id") REFERENCES "tokens" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "refunds" ADD FOREIGN KEY ("payment_id") REFERENCES "payments" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "refunds" ADD FOREIGN KEY ("requested_by") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "refunds" ADD FOREIGN KEY ("processed_by") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "disputes" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "disputes" ADD FOREIGN KEY ("user_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "disputes" ADD FOREIGN KEY ("token_id") REFERENCES "tokens" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "disputes" ADD FOREIGN KEY ("payment_id") REFERENCES "payments" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "support_tickets" ADD FOREIGN KEY ("created_by") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "support_tickets" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "support_tickets" ADD FOREIGN KEY ("token_id") REFERENCES "tokens" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "support_tickets" ADD FOREIGN KEY ("payment_id") REFERENCES "payments" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "ticket_messages" ADD FOREIGN KEY ("ticket_id") REFERENCES "support_tickets" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "ticket_messages" ADD FOREIGN KEY ("sender_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "reviews" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "reviews" ADD FOREIGN KEY ("user_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "reviews" ADD FOREIGN KEY ("token_id") REFERENCES "tokens" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "review_tags" ADD FOREIGN KEY ("review_id") REFERENCES "reviews" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "admin_actions" ADD FOREIGN KEY ("admin_id") REFERENCES "users" ("id") DEFERRABLE INITIALLY IMMEDIATE;

ALTER TABLE "shop_daily_stats" ADD FOREIGN KEY ("shop_id") REFERENCES "shops" ("id") DEFERRABLE INITIALLY IMMEDIATE;
