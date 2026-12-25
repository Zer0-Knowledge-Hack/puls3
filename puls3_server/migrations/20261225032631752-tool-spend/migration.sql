BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "tool_spend" (
    "id" bigserial PRIMARY KEY,
    "agentWallet" text NOT NULL,
    "hireId" bigint NOT NULL,
    "integrationId" text NOT NULL,
    "operationId" text NOT NULL,
    "amount" bigint NOT NULL,
    "status" text NOT NULL,
    "createdAt" timestamp without time zone NOT NULL,
    "payTo" text,
    "transaction" text,
    "ledgerAtSigning" bigint,
    "expirationLedger" bigint,
    "requestHash" text,
    "answered" boolean NOT NULL,
    "authNonce" text,
    "checkedAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE INDEX "tool_spend_hire_idx" ON "tool_spend" USING btree ("hireId");
CREATE INDEX "tool_spend_agent_created_idx" ON "tool_spend" USING btree ("agentWallet", "createdAt");
CREATE INDEX "tool_spend_status_idx" ON "tool_spend" USING btree ("status", "checkedAt");
CREATE UNIQUE INDEX "tool_spend_transaction_idx" ON "tool_spend" USING btree ("transaction");


--
-- MIGRATION VERSION FOR puls3
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('puls3', '20261225032631752-tool-spend', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261225032631752-tool-spend', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20260824182259319', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260824182259319', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20261015164015382', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261015164015382', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20260924105232991', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20260924105232991', "timestamp" = now();


COMMIT;
