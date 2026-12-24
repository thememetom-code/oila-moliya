BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "account_access" (
    "id" bigserial PRIMARY KEY,
    "familyId" bigint NOT NULL,
    "memberId" bigint NOT NULL,
    "accountId" text NOT NULL,
    "level" text NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "account_access_member_account_idx" ON "account_access" USING btree ("memberId", "accountId");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "family" (
    "id" bigserial PRIMARY KEY,
    "name" text NOT NULL,
    "ownerUserId" uuid NOT NULL,
    "inviteCode" text NOT NULL,
    "mainCurrencyId" text,
    "changeCounter" bigint NOT NULL DEFAULT 0,
    "createdAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "family_invite_code_idx" ON "family" USING btree ("inviteCode");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "family_member" (
    "id" bigserial PRIMARY KEY,
    "familyId" bigint NOT NULL,
    "userId" uuid NOT NULL,
    "displayName" text NOT NULL,
    "preset" text NOT NULL,
    "seesAllAccounts" boolean NOT NULL,
    "sharedAccountsLevel" text NOT NULL,
    "canAddEntries" boolean NOT NULL,
    "canEditOthers" boolean NOT NULL,
    "canManageSetup" boolean NOT NULL,
    "canManageMembers" boolean NOT NULL,
    "canManageBudgets" boolean NOT NULL,
    "canSeeFullReport" boolean NOT NULL,
    "permissionsVersion" bigint NOT NULL DEFAULT 1,
    "joinedAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "family_member_user_idx" ON "family_member" USING btree ("userId");
CREATE INDEX "family_member_family_idx" ON "family_member" USING btree ("familyId");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "sync_record" (
    "id" bigserial PRIMARY KEY,
    "familyId" bigint NOT NULL,
    "kind" text NOT NULL,
    "recordId" text NOT NULL,
    "data" text NOT NULL,
    "seq" bigint NOT NULL,
    "deleted" boolean NOT NULL,
    "createdBy" text NOT NULL,
    "accountId" text,
    "toAccountId" text,
    "ownerUserId" text,
    "updatedAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "sync_record_key_idx" ON "sync_record" USING btree ("familyId", "kind", "recordId");
CREATE INDEX "sync_record_seq_idx" ON "sync_record" USING btree ("familyId", "seq");


--
-- MIGRATION VERSION FOR oila_moliya
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('oila_moliya', '20261224010920241', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261224010920241', "timestamp" = now();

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
