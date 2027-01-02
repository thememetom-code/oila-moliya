BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "telegram_alert" (
    "id" bigserial PRIMARY KEY,
    "userId" uuid NOT NULL,
    "key" text NOT NULL,
    "dueDay" text,
    "sentAt" timestamp without time zone,
    "createdAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "telegram_alert_key_idx" ON "telegram_alert" USING btree ("userId", "key");


--
-- MIGRATION VERSION FOR oila_moliya
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('oila_moliya', '20270102071328735', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20270102071328735', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20261125164232178', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261125164232178', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20261016112140362', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112140362', "timestamp" = now();


COMMIT;
