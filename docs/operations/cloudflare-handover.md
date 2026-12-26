# Moving the web app and Workers AI to the puls3 Cloudflare account

The web app and the Workers AI token live in a personal Cloudflare account. This page moves both to the puls3 account, with everything prepared and tested before the switch and a way back at every step.

## What moves, and how

| Resource                                    | Today                             | How it moves                                                                                                                                         |
| ------------------------------------------- | --------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------- |
| Web app (Pages project)                     | Personal account, `puls3-4lw`     | The docs describe no transfer between accounts. A second project gets the same build from [`deploy-web.yml`](../../.github/workflows/deploy-web.yml) |
| `puls3.org` as the address of the web app   | Custom domain of the old project  | Attached to the new project in the switch                                                                                                            |
| Workers AI token and account id             | Personal account                  | New token; both values change on Serverpod Cloud in the same redeploy                                                                                |
| `puls3.org` registration, DNS zone and mail | The account of the domain's owner | Not part of this move. No mail record is touched                                                                                                     |

The new project uses uploads because Cloudflare [does not allow](https://developers.cloudflare.com/pages/configuration/git-integration/troubleshooting/) one repository in projects of two accounts. Two consequences: it can never be [connected to the repository](https://developers.cloudflare.com/pages/get-started/direct-upload/) later, and it has no preview deployment per pull request. Previews keep coming from the old project until it is deleted.

**Do not delete the old project or revoke the old token until the cleanup.** They are the way back.

## 1. Prepare (no downtime)

1. In the puls3 account, invite the domain's owner as Super Administrator. They need access to the DNS zone and to the new project to attach the domain.
2. Create an account API token (Access management, Account API tokens), not a personal one, with one permission, **Account, Cloudflare Pages, Edit**. Create the empty project with it, from `tool/wrangler`:

   ```bash
   npm ci --ignore-scripts
   npx --no-install wrangler pages project create puls3 --production-branch main
   ```

   Wrangler reads `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID` from the environment. It prints the `pages.dev` address of the project.

3. Allow that address on the server. Read the current value first and keep every origin in it:

   ```bash
   scloud variable list
   scloud variable set PULS3_ALLOWED_ORIGINS <current origins>,https://<new-project>.pages.dev
   scloud deploy --restart
   ```

4. Set the values the workflow reads. The account id goes last, because it turns the workflow on:

   ```bash
   gh secret set CLOUDFLARE_API_TOKEN --env production   # paste it when asked
   gh variable set PULS3_WEB_URL --body https://<new-project>.pages.dev
   gh variable set CLOUDFLARE_ACCOUNT_ID --body <puls3-account-id>
   ```

5. Run the workflow with `gh workflow run deploy-web.yml --ref main` and test the new address: catalog, wallet sign-in, Studio, and one testnet hire.
6. Create the Workers AI token (read and run) in the puls3 account and test it, with the account id, in a local server. Compare the free allowance of the two accounts first: agents stop when it runs out.
7. **Rehearse the steps with a subdomain.** The owner attaches a subdomain such as `test.puls3.org` to the old project, then moves it to the new one, as in the switch. Write down how long it takes to answer over HTTPS. This times the steps, but it does **not** prove that `puls3.org` can move: a subdomain only needs a CNAME.
8. **Confirm the apex domain.** Cloudflare's docs [require](https://developers.cloudflare.com/pages/configuration/custom-domains/) an apex domain to be a zone in the same account as the project. Today `puls3.org` is active on the old project while its zone is in another account, so it has worked across accounts once, but that is not a guarantee for the new project. Before the switch, get one of these:
   - a written confirmation from Cloudflare support that the new project can use `puls3.org` with the zone in the owner's account; or
   - the same move done with a spare apex domain whose zone is in the owner's account.

   If neither is possible, move the zone to the puls3 account first. That is a separate change, with its own plan for the mail records.

Continue only if the rehearsal fits in the agreed window and the apex domain is confirmed.

## 2. Switch (with the domain's owner online)

1. Check that both addresses serve the same commit: compare `/version.json`.
2. Remove `puls3.org` from the old project and attach it to the new one. Point its DNS record at the new `pages.dev` address if Cloudflare does not do it.
3. Check `https://puls3.org/version.json`, the certificate, and a wallet sign-in.
4. Change the Workers AI values together. They take effect in the redeploy:

   ```bash
   scloud variable set PULS3_WORKERS_AI_ACCOUNT_ID <puls3-account-id>
   scloud password set workersAiApiToken --from-file <file>
   scloud deploy --restart
   ```

   Delete the file afterwards.

5. Run one agent on a free model.
6. Point the check of the workflow at the domain: `gh variable set PULS3_WEB_URL --body https://puls3.org`.

## Going back

| What fails | What to do                                                                                                                                               |
| ---------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| The domain | Remove it from the new project, attach it to the old one and restore the DNS record. Point `PULS3_WEB_URL` back to the new project's `pages.dev` address |
| The agents | Set the old account id and the old token again, then `scloud deploy --restart`. Keep both at hand before starting                                        |

## 3. Clean up (after several stable days)

1. Revoke the old Workers AI token and delete the old Pages project. Its `pages.dev` address stops working, so first replace it in `PULS3_ALLOWED_ORIGINS` and in the README.
2. Remove the project members who no longer need the personal account.
3. Invite the team to the puls3 account, each with their own user and the role they need.
