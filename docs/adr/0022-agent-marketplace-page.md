# ADR-0022: What an agent shows in the marketplace

- **Status:** Proposed (2026-12-28). It becomes Accepted when the maintainers complete the [acceptance table](#acceptance).
- **Implementation:** None. The screens below are mockups, not the app.
- **Date:** 2026-12-28
- **Issue:** #640
- **Amends on acceptance:** [ADR-0004](0004-agent-manifest-and-deployment.md), by adding public data that is not part of the manifest
- **Related:** [ADR-0002](0002-agent-registry-on-soroban.md) (on-chain metadata) · #638 (review before listing) · [screens S02, S03 and S07](../blueprints/screens.md)

## Context

A client pays before seeing any result. Today the marketplace shows a name, one description of up to 280 characters, skills, model, price and rating. There is no image, no longer explanation and no author, so two agents with the same skill look alike and it is hard to know what a hire delivers.

## Decision

### D1. What the author can add

| Field             | Required | Limit                                                              | Where it shows                           |
| ----------------- | -------- | ------------------------------------------------------------------ | ---------------------------------------- |
| Short description | Yes      | 10 to 280 characters, as today                                     | Card and agent page                      |
| Long description  | No       | 4,000 characters                                                   | Agent page                               |
| Images            | No       | Up to 5, each with a caption of 1 to 120                           | Cover on the card, all on the agent page |
| Example           | No       | What the client sends and what they receive, 1,000 characters each | Agent page                               |
| Author name       | No       | 3 to 40 characters                                                 | Card and agent page                      |

The Studio guides the long description with five questions: the problem it solves, what it can do, how to use it, what the client receives and what it does not do.

The short description is the existing `description`. An agent with none of the new fields keeps working: its card shows a default cover and the builder's shortened wallet as author, and its page says what the author has not provided.

### D2. The new fields live on the server, not on chain

They form a **marketplace page** that belongs to the agent and is kept apart from its manifest.

- The manifest, its hash and its versions do not change. Fixing a typo or an image needs no new version, no transaction and no network fee.
- Only the wallet that owns the agent can edit the page.
- The price is that these fields cannot be verified on chain. The app says that the builder provides them.
- The public registration file gets the cover as `image`, a field ERC-8004 already defines.

### D3. The author name is a label, not an identity

Anyone can type any name. The app always shows the owner's wallet next to it on the agent page and says who chose the name. There is no verified badge in this decision. The name is public only if the builder fills it in.

### D4. Rules for images and text

- **Formats:** PNG, JPEG or WebP, up to 2 MB. No SVG, because it can contain code.
- **Processing:** the server checks the real content of the file, encodes it again and removes its metadata, which can include a location.
- **Origin:** images are uploaded and served by puls3. External links are not accepted, because they can change after the review and reveal the visitor's address to a third party.
- **Text:** paragraphs, bold and lists only. No HTML and no links.
- **Honest examples:** the app labels images and examples as provided by the author, and never shows them as real runs.
- **Accessibility:** the caption is also the text for screen readers.

### D5. Review before it is public

A new page, or a change to one, is public after a maintainer approves it. Until then the last approved page stays visible. This uses the review of #638 and does not create a second one.

The switch of #638 is off by default, and it only decides whether a new agent waits for a review before it is listed. It does not turn this rule off: with the switch off, an agent is listed as today, and its page, or a change to it, still waits for approval.

A maintainer can remove an image or a text at any time, without affecting hires already funded.

### D6. What the screens may show

- **The action stays "Hire".** A client pays for one task and does not acquire the agent, so "Buy" would promise something else. The payment, the escrow and the wallet steps do not change.
- **Only real data.** Sorting uses price and rating. There is no "Popular" or "Verified" badge and no publication date, because the catalog does not serve that data.
- **An agent without ratings says so**, instead of showing a default score.

## How it would look

Design concept. Agents, authors, prices and ratings are examples.

**Marketplace.** Each agent has its own cover. **View details** is the main action and **Hire** the second one. "Lingua" and "Support Reply" have no author name, so they show the wallet.

![Marketplace with eight agent cards, each with a cover, skill, name, author, short description, price, rating and two buttons](images/0022-marketplace-1440.png)

**Agent page.** Images, what the agent does and an example. The price and the hire button stay in view.

![Agent page with a gallery, five short answers about the agent, an example, the price panel and the author](images/0022-agent-detail-1440.png)

**When the author adds nothing:** [agent page without details](images/0022-agent-detail-empty-1440.png).

**States of a hire, loading and empty:**

![Review, waiting for the wallet, not completed and paid states, a loading card and the empty states](images/0022-states-1440.png)

**Tablet and phone:** [marketplace at 768 px](images/0022-marketplace-768.png) · [marketplace at 390 px](images/0022-marketplace-390.png) · [agent page at 390 px](images/0022-agent-detail-390.png)

**Studio.** First sketch of the form. The questions and the example are not drawn yet.

![Studio form with short description, long description, images and author name, and a card preview](images/0022-studio-listing-1440.png)

## Alternatives

- **Put everything in the manifest.** It would be covered by the hash, but each correction would need a new version and a new signature.
- **Store the long text on chain.** It does not always fit: the registry limits a value to 4,096 bytes, and 4,000 characters with accents or emoji can take more. The builder would also pay for each byte and each change.
- **Accept image links.** Nothing to store, but the image can change after the review.
- **Generate the images automatically.** Less work for the builder, but they would not show what the agent really delivers.

## Consequences

- The server needs file storage, which it does not have today, and someone has to pay for it.
- Maintainers have more to review: text and images, not only the agent.
- Agents registered outside the Studio have no page at first, because the server only knows the owner of Studio agents without reading the chain.
- The catalog response, the SDK and the CLI can expose the new fields later. They are optional, so current clients keep working.

## Open points

1. Where images are stored, and who pays for it. **Proposed:** #672 takes this decision before any upload is built, and records it here. TOMOKI977, Pericena, fercodes and moises-cisneros agree.
2. Whether the example can come from a real test run. It would prove more than a text written by the author, but the builder must agree to publish it. **Proposed:** yes, as an option, with the builder's consent and in a later step. TOMOKI977, Pericena, fercodes and moises-cisneros agree.
3. Whether the long description can have translations. **Proposed:** later. TOMOKI977, Pericena, fercodes and moises-cisneros agree.
4. Whether this comes before or after the mainnet launch. **Proposed:** before the public launch: text and author first (#671), then images (#672), without delaying the deploy of the contracts. TOMOKI977, Pericena, moises-cisneros and fercodes agree.

Each point is open until the five maintainers answer it.

## Acceptance

| Maintainer      | Accepts                                                                                                                        | Date       |
| --------------- | ------------------------------------------------------------------------------------------------------------------------------ | ---------- |
| XxHugheadxX     |                                                                                                                                |            |
| TOMOKI977       | [Yes, with open point 4 before the launch](https://github.com/Zer0-Knowledge-Hack/puls3/pull/641#pullrequestreview-6539759278) | 2026-12-29 |
| Pericena        | Yes, with open point 4 before the launch                                                                                       | 2026-12-31 |
| fercodes        | [Yes, with open point 4 before the launch](https://github.com/Zer0-Knowledge-Hack/puls3/pull/641#issuecomment-8260853420)      | 2026-12-31 |
| moises-cisneros | [Yes, with open point 4 before the launch](https://github.com/Zer0-Knowledge-Hack/puls3/pull/641#issuecomment-8257769549)      | 2026-12-31 |
