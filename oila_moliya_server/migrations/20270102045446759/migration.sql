BEGIN;

--
-- ACTION ALTER TABLE
--
ALTER TABLE "family_member" ADD COLUMN "telegramOnly" boolean NOT NULL DEFAULT false;
--
-- ACTION CREATE TABLE
--
CREATE TABLE "telegram_pending" (
    "id" bigserial PRIMARY KEY,
    "telegramUserId" bigint NOT NULL,
    "kind" text NOT NULL,
    "data" text NOT NULL,
    "createdAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "telegram_pending_user_idx" ON "telegram_pending" USING btree ("telegramUserId");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "telegram_word" (
    "id" bigserial PRIMARY KEY,
    "familyId" bigint NOT NULL,
    "word" text NOT NULL,
    "categoryId" text NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "telegram_word_family_word_idx" ON "telegram_word" USING btree ("familyId", "word");


--
-- MIGRATION VERSION FOR oila_moliya
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('oila_moliya', '20270102045446759', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20270102045446759', "timestamp" = now();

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
