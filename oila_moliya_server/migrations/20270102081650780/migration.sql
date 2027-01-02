BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "cheque_seen" (
    "id" bigserial PRIMARY KEY,
    "familyId" bigint NOT NULL,
    "key" text NOT NULL,
    "userId" uuid NOT NULL,
    "createdAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "cheque_seen_idx" ON "cheque_seen" USING btree ("familyId", "key");


--
-- MIGRATION VERSION FOR oila_moliya
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('oila_moliya', '20270102081650780', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20270102081650780', "timestamp" = now();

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
