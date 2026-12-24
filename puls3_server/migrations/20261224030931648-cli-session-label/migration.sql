BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "cli_session_label" (
    "id" bigserial PRIMARY KEY,
    "refreshTokenId" uuid NOT NULL,
    "label" text NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "cli_session_label_refresh_token_idx" ON "cli_session_label" USING btree ("refreshTokenId");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "cli_session_label"
    ADD CONSTRAINT "cli_session_label_fk_0"
    FOREIGN KEY("refreshTokenId")
    REFERENCES "serverpod_auth_core_jwt_refresh_token"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR puls3
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('puls3', '20261224030931648-cli-session-label', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261224030931648-cli-session-label', "timestamp" = now();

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
