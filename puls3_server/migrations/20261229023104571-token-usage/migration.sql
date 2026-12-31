BEGIN;

--
-- ACTION ALTER TABLE
--
ALTER TABLE "hire_run" ADD COLUMN "modelProvider" text;
ALTER TABLE "hire_run" ADD COLUMN "modelId" text;
ALTER TABLE "hire_run" ADD COLUMN "inputTokens" bigint;
ALTER TABLE "hire_run" ADD COLUMN "outputTokens" bigint;
--
-- ACTION CREATE TABLE
--
CREATE TABLE "test_run_usage" (
    "id" bigserial PRIMARY KEY,
    "draftId" bigint NOT NULL,
    "modelProvider" text NOT NULL,
    "modelId" text NOT NULL,
    "inputTokens" bigint,
    "outputTokens" bigint,
    "createdAt" timestamp without time zone NOT NULL
);


--
-- MIGRATION VERSION FOR puls3
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('puls3', '20261229023104571-token-usage', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261229023104571-token-usage', "timestamp" = now();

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
