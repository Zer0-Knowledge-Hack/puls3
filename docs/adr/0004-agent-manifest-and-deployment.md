# ADR-0004: Agent manifest and deployment

- **Status:** Accepted (2026-12-24), on the approval of #530. It was implemented while marked Proposed. Notes dated 2026-12-03 mark what changed since.
- **Implementation:** Partial (checked 2026-12-30). Prompt-only validation, versions, the test-run quota, the public registration file, salted SHA-256 manifest hashing (`SHA-256(salt || canonical_json)` with a 32-byte server-only salt stored in the Serverpod database), and the `puls3.manifestHash` / `puls3.manifestVersion` metadata keys are implemented. Existing testnet agents registered with legacy `manifestHash` remain readable without migration (catalog and hire never require the hash key). No server or SDK reader consumes the on-chain hash yet: `readManifestHash` is exercised only by tests. A retried version reuses the salt of an unchanged manifest, and the preimage of a hash already confirmed on chain is kept until a newer hash confirms. **Rollout note:** an older `@puls3_org/sdk` (0.2.2) refuses the new server's `register_full`. The SDK accepts either hash key, but not both, so it is published first and the server deploys later; in-flight deploy preparations created before this change carry the old `manifestHash` key and must be re-prepared. Re-check of the rollout note: `@puls3_org/sdk` `0.3.2` accepts either key, and a testnet deploy on 2026-12-26 wrote `puls3.manifestHash` (#531). Open: editing a published agent in the app registers a new agent instead of a new version (decision 4, #683); a new version keeps the old price in the catalog and in hires (decision 4, #684); on mainnet the server refuses to publish agents, because who funds the agent account is not decided (decision 5, #659).
- **Amended by:** [ADR-0011](0011-budget-bearing-escrow-and-agent-subcontracting.md) · [ADR-0022](0022-agent-marketplace-page.md) (public page data outside the manifest) · [ADR-0021](0021-network-availability-and-platform-costs.md) (networks and who pays)
- **Date:** 2026-09-26 · amended 2026-10 (#34)
- **Issue:** #33
- **Research:** [Spike: agent definition and deployment](../spikes/agent-definition.md)
- **Related:** [ADR-0001](0001-system-architecture.md) (who signs what) · [ADR-0002](0002-agent-registry-on-soroban.md) (Identity Registry) · ADR-0003 (#7, payment rail and custody — pending)

> **Note (2026-12-03):** [ADR-0003](0003-payment-rail-and-custody.md) is no longer pending: it records the payment rail and custody decision.

## Context

puls3 must create its own supply of agents, so the Agent Studio needs a precise definition of what an agent is and what "Deploy" does. Without it, the domain (#34), the endpoints (#35), the runtime (#20), the registration flow (#18) and the Studio UI (#37) would each invent their own shape. Builders may also not want their prompts to be public.

## Decision

1. **An agent is a manifest** (`puls3.agent-manifest/v1`): `version`, `name`, `description`, `skills`, `model`, `system_prompt`, `input`, `output`, `price`. Field rules are in the [spike, question 1](../spikes/agent-definition.md#1-agent-manifest-which-fields-define-an-agent); an example is in [`agent-manifest.example.json`](../architecture/examples/agent-manifest.example.json). Prices are integers in USDC stroops.
2. **MVP agents are prompt-only.** No tools. A `tools` field is reserved and rejected by validation.
3. **Hybrid storage, private prompt:**
   - the full manifest (with `system_prompt`) and its salt live only in the Serverpod database;
   - a public ERC-8004 registration file, **without the prompt**, is served over HTTPS and its URL is the agent's `agent_uri`;
   - on-chain metadata holds `puls3.manifestHash` (SHA-256 of `salt || canonical_json`, 32 bytes) and `puls3.manifestVersion`.
4. **Deployed versions are immutable.** Editing creates a new version; each hire records and runs the version it was paid for.
5. **Deploy steps:** validate → store version and hash → create agent wallet → `register_full` (builder signs) → `set_agent_wallet` (builder and agent wallet authorize) → confirm via RPC → publish the registration file and activate. Steps 3 and 5 follow [ADR-0003](0003-payment-rail-and-custody.md): the server creates a custodied agent account, and `set_agent_wallet` uses the agent account as transaction source plus the builder's `signAuthEntry`.
6. **Test runs** use the same runtime path with no payment and no on-chain writes; puls3 pays the LLM cost; 20 runs per builder per day to start.

## Consequences

| Issue                              | Impact                                                                                                                                                                                                                           |
| ---------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **#13** Identity Registry          | **No interface change.** Uses `register_full` and `set_metadata` with the keys `puls3.manifestHash` and `puls3.manifestVersion`, both within ADR-0002's limits (key ≤ 64 chars, value ≤ 4,096 bytes)                             |
| **#18** Register agent flow        | Implements deploy steps 3–7, with the signing described in ADR-0003                                                                                                                                                              |
| **#20** Agent runtime              | Loads the manifest by `(agent_id, manifestVersion)`, runs prompt-only tasks, enforces `input.max_chars` and `output.max_chars`, and exposes the test-run path without payment                                                    |
| **#34** AgentManifest domain model | Implements the manifest type, the validation rules (spike, question 1), and the canonical JSON form, in pure Dart (the salted hash moved to #18, see the [amendment](#amendment-34-model-choice-credentials-and-canonical-form)) |
| **#35** Agent Studio endpoints     | Drafts CRUD, test run (with the daily quota and typed "quota exceeded" error), deploy, and new version. Never returns `system_prompt` to anyone but the owner                                                                    |
| **#37** Agent Studio UI            | Form fields map 1:1 to the manifest. Shows the version and deploy status per step, and warns that edits create a new version                                                                                                     |
| **#15** Demo seed                  | Seeded agents must be prompt-only. _Ledger Scout_, _Market Pulse_ and _Remit Pilot_ need tools as described today: rewrite them to take data as input, or replace them                                                           |

- A builder can prove later which exact prompt an agent ran (reveal manifest + salt, recompute the hash), without publishing it now. Current limit (#531): the salt stays in the server database and no endpoint or SDK call returns it to the owner, so the proof depends on the operator keeping it and sharing it.
- The public registration file makes puls3 agents readable by ERC-8004 / Stellar 8004 tooling, as ADR-0002 intends.
- Our server is a single point of availability for registration files in the MVP; the on-chain hash keeps them verifiable if they move to IPFS later.

## Alternatives considered

1. **Whole manifest on-chain.** Maximally transparent, but publishes every prompt, costs rent on every byte (Soroban TTL), and makes edits expensive. Rejected: prompt privacy is a requirement.
2. **Fully off-chain, nothing on-chain.** Simplest, but nobody could verify that the agent they paid ran the version it advertised. Rejected: the on-chain commitment is cheap (two metadata entries).
3. **Unsalted hash.** Simpler, but short or templated prompts could be confirmed by brute force from the public hash. Rejected: a 32-byte salt costs nothing.
4. **Agents as generated code (BNB Agent Studio's model).** More powerful, but code is harder to review, version, and sandbox than a declarative manifest, and it would need a code runtime before the Serverpod deadline. Rejected for the MVP.
5. **Tools in the MVP.** Enables the chain-reading demo agents, but needs sandboxing and wallet spending limits before custody (#7) is decided. Deferred.

## Amendment (#34): model choice, credentials and canonical form

Made while implementing the domain model. It adds to the decisions above and changes one of them (marked below).

1. **The builder picks one model, once, on their own provider account.** The manifest holds `model: {provider, id}`. The provider is either `workers-ai` (Cloudflare Workers AI, only the ids puls3 enables) or a paid provider. In both cases the builder brings their own account: free means the builder's own Cloudflare account on the Workers AI free tier, and paid means the builder's own key (BYOK). puls3 never pays for inference, and each builder has their own quota. Hirers pick nothing. Changing the model creates a new version.
2. **The manifest never holds a credential.** The builder's credential for the chosen provider (a Cloudflare token, or a paid provider's key) is stored as a reference in the server's deploy record. Rotating it needs no new manifest version, and the public registration file and the manifest stay free of secrets. Deploy must check that the provider has a stored credential, for every provider; the check belongs to #18 and #35. `ModelPolicy.isPaid` only tells the free tier from paid providers, for display and pricing.
3. **Exception: demo agents.** The agents puls3 seeds for demos run on a team-owned Cloudflare account, configured on the server, instead of a builder credential. Local development uses each developer's own account.
4. **Which models are allowed is configuration.** `ModelPolicy` is injected into validation and is never a domain constant.
5. **Drafts have no version.** `AgentManifestDraft` omits it; the caller passes `latest?.next() ?? ManifestVersion.first` when validating. Versions run from 1 to 2^53-1.
6. **Deviation from decision 3 (hash).** The domain stops at the canonical JSON form (`AgentManifest.toCanonicalJson()`: sorted keys, no whitespace, integers only). The salt and the SHA-256 move to the server (#18), which hashes the UTF-8 bytes of the canonical text. This keeps the domain pure Dart with `dart:convert` only. Decision 3 now reads: on-chain metadata holds `puls3.manifestHash` (SHA-256 of `salt || canonical_json`), computed by the server.
7. **Integers on the web.** dart2js cannot tell `3.0` from `3`, so the wire reader and the canonical form accept integral numbers (within 2^53-1) as integers and reject all other numbers.

The manifest design follows [bnb-chain/bnbagent-sdk](https://github.com/bnb-chain/bnbagent-sdk) (declarative config, no secrets in it), adapted to Stellar and keeping ERC-8004 identity and ERC-8183 jobs ([ADR-0005](0005-align-agent-commerce-with-erc-8183-and-erc-8004.md)).

## Amendment (#318): free models on the platform Workers AI account

Made for the SOW testing phase. It changes amendment items 1–3 for the free `workers-ai` provider only.

> **Amended by [ADR-0021](0021-network-availability-and-platform-costs.md) (2026-12-31):** on mainnet, test runs use the builder's own model credential, and what puls3 pays for has a daily total per server (#679, not built yet).

1. **Free models run on the platform account.** A manifest whose provider is `workers-ai` uses the server's team `workersAiApiToken` and `PULS3_WORKERS_AI_ACCOUNT_ID` for both test runs and paid hires. A builder needs no Cloudflare account, token or account id for the free model, and the Studio hides those fields. A `workers-ai` credential saved by an older client is accepted but ignored.
2. **Paid providers keep BYOK.** A paid provider (for example Anthropic) still runs on the builder's own key. Its key field stays under **Advanced**, and a missing or invalid key still fails the test run or paid hire.
3. **Demo agents are unchanged.** They already used the team account; now every free-model agent does, not only the seeded demos.
4. **Cost exposure is bounded.** The existing 20 test runs per wallet per UTC day still applies, and a paid agent has a cap of 10 paid test runs per UTC day. Free-model hires also run on the platform account, so each agent is limited to 10 team-account hire runs per UTC day; a run above the cap fails with `team_run_quota_exceeded` and the hire stays funded, so the consumer can reject it for a refund. Paid-provider hires use the builder's key and are not counted. The hire cap applies to every `workers-ai` agent, including the seeded demo agents, which are published with the free provider. A run that fails after reserving its slot still counts, and the caps and counts are in-memory per server process, like the existing quota: a restart clears them and several processes each allow 10.
