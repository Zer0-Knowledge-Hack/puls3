BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "agent_page_revision" (
    "id" bigserial PRIMARY KEY,
    "registryAgentId" bigint NOT NULL,
    "revision" bigint NOT NULL,
    "owner" text NOT NULL,
    "longDescription" text,
    "exampleInput" text,
    "exampleOutput" text,
    "authorName" text,
    "createdAt" timestamp without time zone NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "agent_page_revision_agent_idx" ON "agent_page_revision" USING btree ("registryAgentId", "revision");


--
-- MIGRATION VERSION FOR puls3
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('puls3', '20261231202924871-agent-page', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261231202924871-agent-page', "timestamp" = now();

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
