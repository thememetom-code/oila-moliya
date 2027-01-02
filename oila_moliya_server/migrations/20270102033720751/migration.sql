BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "telegram_link" (
    "id" bigserial PRIMARY KEY,
    "telegramUserId" bigint NOT NULL,
    "chatId" bigint NOT NULL,
    "userId" uuid NOT NULL,
    "familyId" bigint NOT NULL,
    "telegramName" text NOT NULL,
    "defaultAccountId" text,
    "linkedAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "telegram_link_tg_idx" ON "telegram_link" USING btree ("telegramUserId");
CREATE UNIQUE INDEX "telegram_link_user_idx" ON "telegram_link" USING btree ("userId");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "telegram_link_code" (
    "id" bigserial PRIMARY KEY,
    "code" text NOT NULL,
    "userId" uuid NOT NULL,
    "expiresAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "telegram_link_code_code_idx" ON "telegram_link_code" USING btree ("code");
CREATE INDEX "telegram_link_code_user_idx" ON "telegram_link_code" USING btree ("userId");


--
-- MIGRATION VERSION FOR oila_moliya
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('oila_moliya', '20270102033720751', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20270102033720751', "timestamp" = now();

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
