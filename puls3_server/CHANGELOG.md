# Changelog

`puls3_server` deploys to Serverpod Cloud on every push to `main`, so it has no
releases and no version bumps. Each deploy is versioned with CalVer
`YYYY.M.D+<short_sha>`, with no leading zeros (for example
`2026.11.30+381db80`), per
[ADR-0015](../docs/adr/0015-branching-and-artifact-versioning.md), decision 1.
The server image built by CI carries that version and the full commit in its
`org.opencontainers.image.version` and `org.opencontainers.image.revision`
labels. `/health/check` reports the deployed commit through `PULS3_GIT_SHA`.

The change history is the squash-merged commit log on `main`. Every commit
follows `<type>(<scope>): <summary> (#<issue>) (#<pr>)`, so the server's
changes are:

```bash
git log --oneline main -- puls3_server
```

or [the history of `puls3_server` on GitHub](https://github.com/Zer0-Knowledge-Hack/puls3/commits/main/puls3_server).
