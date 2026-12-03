# Handoff - To Nikhil: Helix as a product

**Date:** 2026-10-18 (first version 2026-10-16)
**Branch:** everything through PR #63 is merged. PR #63 (security fixes
and the invite flow, migration 0020) still needs a manual Render deploy.
**Tests:** 2462 unit pass, 51 integration deselected by default, lint clean
(`make lint && make test`, see [docs/verifying.md](docs/verifying.md))
**Live:** https://helix-eksf.onrender.com (Render, free tier)
**Prior handoffs:** [HANDOFF-PHASE2-EXIT.md](HANDOFF-PHASE2-EXIT.md) |
[HANDOFF-VRAJ.md](HANDOFF-VRAJ.md) | [HANDOFF-FIXES.md](HANDOFF-FIXES.md) |
[HANDOFF-PHASE2.md](HANDOFF-PHASE2.md) | [HANDOFF-PHASE1.5.md](HANDOFF-PHASE1.5.md) |
[HANDOFF-PHASE1.md](HANDOFF-PHASE1.md)

@nikhilpravinpise this is the one document to read first. It covers
everything since the Phase 2 exit handoff (2026-10-09): what we decided,
what changed, how the hosted app works, what is open on GitHub, and where
the product is going. Older detail lives in the docs it links to.

---

## 1. Start here

**What Helix is now.** Phases 1, 1.5 and 2 are done and measured (see
[HANDOFF-PHASE2-EXIT.md](HANDOFF-PHASE2-EXIT.md)). Since then the hosted
web app on Render became the product: a team signs in with GitHub,
connects Slack, Jira and GitHub from the dashboard, manages its people and
services there, and approves Helix's actions from the dashboard or Slack.
Laptop setups (`.env`, Socket Mode, `start.sh`) are only how we develop
Helix, not how anyone uses it.

**Do these first.**

1. **Sign in** at https://helix-eksf.onrender.com. You are a **co-owner**;
   VrajVed is the **main owner**.
2. **Answer #48** (move the database to Neon) and the three stage-1
   questions in **#38** (teams). Everything else waits on those two.
3. **The database is on Neon now.** The free Render Postgres (`helix-db`)
   expired and was deleted with its data. On 2026-12-03 Helix moved to a
   fresh Neon database (US West 2, next to the Render service), with the
   team re-imported and the sample incidents re-seeded. Slack and Jira
   need reconnecting from the Connections page.
4. Section 7 lists every open issue, who it waits on, and the next step.

---

## 2. What changed since the Phase 2 exit (PRs #31 to #63)

| PR | Merged | What it did |
|---|---|---|
| #31 | 10-11 | Unit tests ignore the developer's `.env`; `latest.*` reports protected from partial runs; provider rate limits skipped cleanly |
| #32 | 10-14 | Pinned the helix-state Docker subnet so it stops shadowing campus Wi-Fi DNS |
| #33 | 10-14 | Closed the last audit findings: crash vs. PR correlation (E1b), billing-worker evidence (B3), vendor event times (E4) |
| #34, #35 | 10-14 | **OPT-1 done**: advisory PyCaret model, trained and versioned through Jenkins, judged honestly ([mlops/](mlops/)) |
| #36 | 10-15 | Hosted Helix on Render behind Sign in with GitHub |
| #37 | 10-15 | Render behaves like local: OAuth connections (Slack, Jira), GitHub App PR bot, PR bot settings |
| #39 | 10-15 | Product DX: public landing page, dashboard home, links out to Slack/Jira/GitHub, plain-English Connections page, draggable sidebar, no demo framing |
| #40 | 10-15 | **Team and services moved out of the YAML into the dashboard** (details in section 4) |
| #46 | 10-15 | **Owner, admin and member roles**, and service "owners" renamed **Approvers** |
| #47 | 10-16 | `/`, `/login` and `/healthz` answer HEAD, so UptimeRobot sees Helix as up; this handoff |
| #49 | 10-16 | Signed-out requests no longer query the database (keeps a scale-to-zero database idle); the #45 follow-ups |
| #51 | 10-16 | **GitHub App webhooks** on the hosted Helix; **guarded self-approval** for owners and admins; **reassign reviewer**; GitHub App refusals logged with GitHub's reason |
| #53 | 10-16 | This handoff brought up to date through #51 |
| #54 | 10-16 | GitHub App JWT sends whole seconds, so Install on GitHub can authenticate |
| #55 | 10-16 | **Invite emails** through Resend, and the Team page shows whether each invite was emailed |
| #63 | 10-19 | **Security audit fixes** (#57, #59, #60, #61): only a linked Slack account decides, the intake token alone cannot decide, security headers, sign out is a POST. **Invite flow**: GitHub login checked when inviting, Pick from Slack, each invite shows how it reached the person. Migration 0020 |

The plan and decision record for #39, #40 and #46 is
[future_plans.md](future_plans.md), sections "Product DX", "Next: team and
services in the dashboard" and "Roles: owners, admins, members".

---

## 3. Decisions (made by Vraj; carry them forward)

### Product and hosting

- **The hosted web app is the product**, built for another team's
  developer. No "demo" badge, no boot seeding; "Send a test incident"
  checks the connected tools end to end.
- Render is the hosting for now. **GCP is still required by the course**
  (DJS23OLOE501, plan.md D23) and is deferred by decision, not done
  ([infra/gcp/README.md](infra/gcp/README.md)).
- Fix PRs go to the throwaway repo `VrajVed/helix-sandbox` and are never
  merged by Helix. A PR cap is optional; the PR bot is configurable on
  the Connections page instead.

### Connections

- Slack and Jira connect with **OAuth** from the Connections page; GitHub
  through the **GitHub App** "Helix Incident Bot" (not an OAuth app).
  Tokens are stored encrypted (`HELIX_CONNECTIONS_KEY`), never in git.
  The key is turned into the Fernet key with one SHA-256, so it must stay
  the long random value Render generated, never a typed password.
  Changing it makes every stored connection read as not connected.
- Only one Slack app should exist for the product (issue #38 explains the
  two apps we have today and how to retire one).

### Team, services and sign-in

- **The database is the source of truth** for the team and services.
  `config/service_registry.yaml` was imported **once** at first boot
  (`helix team import`, only into an empty team); the dashboard is now the
  only editor. The benchmark keeps its own fixed
  `benchmark/service_registry.yaml`.
- Rule in code: `HELIX_SERVICE_REGISTRY` set means read that file
  (benchmark, tests); unset means read the database.
- **Sign-in allow-list = the people table.** `HELIX_ALLOWED_USERS`, if
  set, still overrides it exactly (Render does not set it).
- **Invites work like GitHub collaborator invites**: pending until the
  invited GitHub login signs in, expire after 7 days, can be resent or
  cancelled, have a copyable link. A pending invitee cannot approve or
  review anything yet.
- **Inviting checks the GitHub login** (PR #63): a login GitHub does not
  know is refused, so no dead invite sits for 7 days. With no email typed,
  the person's public GitHub email is used. If GitHub is down the invite
  still goes through.
- **Each pending invite says how it reached the person**: Slack DM sent,
  Slack DM failed, Emailed, Not in Slack or Slack not connected, with a
  Copy link button. Slack DM and Copy link are the dependable channels;
  email lands in spam until the DNS records in section 4 exist (#64).

### Roles (Discord-style hierarchy)

| Role | Can do |
|---|---|
| **Owner** (co-owners, any number) | Everything: services, connections, the whole team, including making and removing admins and other co-owners |
| **Main owner** (exactly one, VrajVed) | Same as owner; cannot be removed or demoted by anyone; can hand main ownership to another co-owner |
| **Admin** | Services, connections, and inviting, renaming or removing **members** |
| **Member** | Sees everything; decides the approvals and reviews `state/deciders.py` allows |

Nobody changes someone at their own rank or above, except owners acting on
other co-owners. An invite can only grant a role the inviter could manage.
High-risk actions stay behind approval whoever is signed in.

### Naming

- A service's people who approve its changes are **Approvers** (and a
  **default approver**) on every page and message, so "owner" only means
  the team role. Code, columns and the CODEOWNERS-style path rules keep
  their old names (`owners`, `default_owner`, `path_owners`).
- The person a change is routed to is shown as **"assigned to"**.
- People are shown by **display name**, with the GitHub login as a
  tooltip.

### Human-in-the-loop rules (changed 2026-10-16, issue #50)

| Decision | Who may make it |
|---|---|
| Approve or reject an action | An approver of the service. The author only through "Approve my own change" (below) |
| Approve or request changes on a PR | The reviewer Helix asked (or was reassigned to). The author only through "Approve my own change" |
| Self-approval | **Owners and admins only**, as an explicit dashboard action; never members, never a Slack click, never the benchmark. Always shown as **self-approved** |
| Reassign a pending review | Owners and admins, to anyone on the team except the author; the new reviewer gets the Slack review request |

The automatic pick still never asks the author. Users let in only by the
`HELIX_ALLOWED_USERS` override act as **admins** (issue #45).

### Slack identity matching (three steps)

A person's Slack member id is found automatically, in order:

1. the email an admin types on the invite, or the invitee's public GitHub
   email (Helix also DMs them the invite link when it finds them). If no
   email matches, an admin can **Pick from Slack**: search the workspace
   by name and choose the person (PR #63),
2. every verified email on their GitHub account, read at sign-in
   (sign-in asks GitHub for `user:email`),
3. a private, signed **"Link your Slack"** link Helix sends when an
   unlinked person clicks a Helix button in Slack; opening it while signed
   in binds the two accounts.

**Only a linked Slack member id identifies a person** (PR #63, issue #57).
A click from an unlinked Slack account is recorded as `slack:<member id>`,
which no rule accepts, so a Slack name that happens to match an
approver's GitHub login decides nothing. Likewise, with sign-in on, the
intake token alone cannot approve or review (issue #59): decisions come
from a signed-in dashboard user or a linked Slack account.

### Approve and Reject feel instant

The dashboard sends `?wait=false`: the decision is saved and answered with
a 202 at once, the button says "Approving...", the run resumes in the
background, and the page reloads when the incident moves on. The JSON API
without the flag still waits, as the CLI expects.

---

## 4. How the hosted app works

### Pages

| Path | What |
|---|---|
| `/` | Public landing page; signed-in visitors go to the dashboard |
| `/ui/` | Home: what needs you, open incidents, 30-day stats, activity, tool status |
| `/ui/incidents`, `/ui/incidents/{id}` | Incident list and detail (links to the Slack thread, Jira ticket, PR) |
| `/ui/approvals` | Approvals and reviews queue |
| `/ui/connections` | Slack, Jira, GitHub App and PR bot settings (admin and above) |
| `/ui/team` | People, roles, invites, Slack linking |
| `/ui/services` | Services, approvers, reviewers, path rules |
| `/invite/{token}` | Public invite page |
| `/ui/team/link-slack` | Slack self-link confirmation |
| `/healthz` | Liveness; public; answers GET and HEAD |
| `/webhooks/github` | GitHub App deliveries; public but signature-checked; closed (404) without `HELIX_GITHUB_WEBHOOK_SECRET` |
| `POST /reviews/{id}/reassign` | Reassign a pending review (owners, admins) |

### Code map for the new parts

| Concern | Where |
|---|---|
| Sign-in, sessions, admin gate, `next` redirects | [helix/auth.py](helix/auth.py) |
| Team rules (roles, invites, main owner, Slack link) | [state/team.py](state/team.py), page in [helix/team_ui.py](helix/team_ui.py) |
| Invite checks (GitHub login lookup, Pick from Slack) | [helix/github_users.py](helix/github_users.py), [helix/slack_people.py](helix/slack_people.py) |
| Services rules and page | [state/services.py](state/services.py), [helix/services_ui.py](helix/services_ui.py) |
| Registry read (file or database), owner and reviewer resolution | [agent/ops/registry.py](agent/ops/registry.py) |
| Who may decide | [state/deciders.py](state/deciders.py) |
| Slack lookups for people | [helix/slack_people.py](helix/slack_people.py), [integrations/slack/oauth.py](integrations/slack/oauth.py) |
| Connections and PR bot | [helix/connections_ui.py](helix/connections_ui.py), [state/connections.py](state/connections.py), [state/pr_bot.py](state/pr_bot.py) |
| Dashboard pages and the `person` filter | [helix/ui.py](helix/ui.py), templates in [ui/templates/](ui/templates/), design system in [ui/static/style.css](ui/static/style.css) |
| Decision endpoints (`?wait=false`, `self_approve`), GitHub webhook | [helix/api.py](helix/api.py) |
| Self-approval and reassignment rules | [state/deciders.py](state/deciders.py), [state/reviews.py](state/reviews.py) |
| GitHub App calls (JWT, installation tokens, refusal logging) | [integrations/github/app.py](integrations/github/app.py) |

### Database

New tables since Phase 2: `connections` (0012-0014), `pr_bot_settings`
(0013), `people` and `services` (0015), `invitations` (0016, 0017), roles
and `people.main_owner` (0018, a partial unique index allows only one).
Migrations run at every boot.

### Deploying

- Render service `helix` (`srv-db7noi49v7es73cn286g`), Docker, free plan,
  **auto-deploy off**. Deploy from the fork's `main` with the Render CLI:
  `render deploys create srv-db7noi49v7es73cn286g --commit <full sha> --wait --confirm`
  (it needs the full commit id).
- Boot ([scripts/render-start.sh](scripts/render-start.sh)): fix the
  database URL, refuse to start without sign-in configured, run
  `alembic upgrade head`, run `helix team import` (a no-op once the team
  exists), then `helix serve`.
- Env vars are set in the Render dashboard; [render.yaml](render.yaml)
  lists their names. Secrets (OAuth client secrets, signing secret, the
  GitHub App key as a Secret File) are typed into Render only, never into
  chat, git or logs.
- **GitHub events:** the GitHub App's webhook delivers to
  `/webhooks/github`, signed with `HELIX_GITHUB_WEBHOOK_SECRET` (set once
  for the product, in Render and in the App's webhook settings; an unset
  secret closes the route). Pull requests on a registered repository start
  the change review; failed check runs are only recorded until Helix reads
  live GitHub evidence (Render diagnoses from recorded evidence).
- **Invite emails:** Resend's HTTPS API, on when `HELIX_EMAIL_API_KEY`
  and `HELIX_EMAIL_FROM` are set. The sender must be on a domain verified
  in Resend (`onboarding@resend.dev` only reaches the Resend account owner);
  the link in the email is the Render address. The Resend CLI
  (`resend doctor`, `resend domains ...`) manages the domain.
  Without SPF, DKIM and DMARC on the sending domain the invites land in
  spam. Checked 2026-10-18: `vrajved.tech` has none of them. The records to
  add at the registrar (copy the exact values from Resend, Domains):
  TXT `resend._domainkey` (the DKIM key), MX `send` pointing at Resend's
  feedback host (priority 10), TXT `send` `v=spf1 include:amazonses.com ~all`
  and TXT `_dmarc` `v=DMARC1; p=none;`. No mailbox is needed. Slack DMs
  and the invite's Copy link button work without email.
- **Free tier limits:** the service sleeps after 15 idle minutes;
  **UptimeRobot** pings `/` and `/healthz` every 5 minutes to keep it awake
  and email on downtime. 750 instance hours a month covers one
  always-on service. The database is Neon (#48); its connection
  string is `HELIX_DATABASE_URL` in Render's dashboard and needs
  `sslmode=require`, since Neon refuses connections without TLS.

---

## 5. How we work (keep these)

- **Git:** commit straight to `main` on the fork (`VrajVed/Helix`), push,
  open a PR into `nikhilpravinpise/Helix`, a human merges it, then
  fast-forward the fork (`git fetch upstream && git merge --ff-only
  upstream/main && git push origin main`). Never merge both locally and
  through the PR. Claude Code's auto mode refuses to merge PRs on its own,
  so merging is always a person's click.
- **No attribution anywhere:** no co-author lines, no "Generated with
  Claude Code", and **no em dashes** in code, docs, commits or PRs.
- **Tests are the source of truth.** A failing test means the code is
  wrong; a test changes only when the requirement changed, and the commit
  says so. Reproduce a bug before fixing it.
- **Run the real thing.** Every real defect in Helix was found by running
  code, not by the suite. For UI work, take screenshots at desktop and
  phone width and fix visual defects on the way.
- **Secrets:** never print `.env` values; never edit `.env` during a run;
  leave other projects' containers alone; never `--remove-orphans`.
- **/slice-plan** ([.claude/skills/slice-plan/SKILL.md](.claude/skills/slice-plan/SKILL.md)):
  how we plan work. Gather candidates, investigate, write slices with a
  proof that fails first, ask the open decisions, build one slice per
  commit, report. Every PR since #39 was built this way.
- Build work is done by Sonnet subagents, one slice each, and every result
  is re-checked before committing (lint, the full suite, migrations on real
  Postgres, screenshots). Subagent output has needed fixes every time.

---

## 6. Where the product is going (DX plan)

Full plan: [future_plans.md](future_plans.md). Summary:

**Done (Stage 1 for one team, and most of Stage 2):** connections by OAuth
and GitHub App, PR bot settings, landing page, dashboard home, tool links,
team and services in the dashboard, invites, roles, Slack matching,
instant approvals.

**Next, in Nikhil's order (issue #38):**

1. **Move the database to Neon** (issue #48), before 2026-11-13.
2. **Any team can use Helix** (issue #38, stages 1 to 5, the plan is in the
   issue):
   - one app per tool, owned by the product, with public distribution
     turned on (Slack app, GitHub App "any account", Atlassian sharing);
   - sign-up instead of an allow-list: anyone signs in with GitHub and
     creates or joins a team;
   - connections, PR bot settings, incidents, outbox rows and the
     registry scoped per team (Stage 3, multi-tenancy);
   - last, the first-run setup checklist on Home (issue #41).
3. **Live GitHub evidence on Render**, so GitHub CI failures are diagnosed
   for real instead of only recorded.
4. **Live updates without full-page reloads** (the dashboard redesign
   item in future_plans.md).
5. **Running it as a service** (Stage 4): paid database, backups,
   monitoring, a real domain.

**Open product questions** (future_plans.md "Open questions"): hosted only
or also self-hosted; is the sandbox cluster part of the product or does
Helix connect to a team's own clusters (needs a stronger safety story for
production writes); which tools are first-class (Linear and Trello are
optional).

---

## 7. Open GitHub issues on nikhilpravinpise/Helix

"Waits on" says who has to act next. **Vraj** items need his accounts,
keys or dashboards.

| # | What | Waits on | Next step |
|---|---|---|---|
| [#48](https://github.com/nikhilpravinpise/Helix/issues/48) | Move the database to Neon before 2026-11-13 | **Nikhil** (yes), then **Vraj** (Neon account) | Nikhil approves; Vraj creates the Neon project and sets `HELIX_NEXT_DATABASE_URL` in Render; then the dry run and cutover |
| [#63](https://github.com/nikhilpravinpise/Helix/pull/63) (PR, merged) | Security fixes and invite flow | **Vraj** | Manual Render deploy, then sign out and back in once |
| [#56](https://github.com/nikhilpravinpise/Helix/issues/56) | When sign-up opens relative to per-team data | Decided 10-19 | Stage 1 builds with sign-up closed behind a flag; the allow-list goes only after stage 3 |
| [#58](https://github.com/nikhilpravinpise/Helix/issues/58) | Row-level security: a team column and Postgres RLS | After #56 | Built into teams stage 3 |
| [#60](https://github.com/nikhilpravinpise/Helix/issues/60) | Hardening left: sign out everywhere (session revoke) | After #48 | Headers, POST sign out and the docs are in #63 |
| [#64](https://github.com/nikhilpravinpise/Helix/issues/64) | Invite emails land in spam | **Vraj** | Decided 10-19: email stays off. Confirm `HELIX_EMAIL_API_KEY` is unset in Render, note it in the issue, close it |
| [#62](https://github.com/nikhilpravinpise/Helix/issues/62) | Audit summary (2026-10-17) | - | Tracks #56 to #61 |
| [#38](https://github.com/nikhilpravinpise/Helix/issues/38) | Teams: any team can use Helix | After #48 | Stage-1 questions decided by Vraj 2026-10-17 (future_plans.md); Neon first |
| [#52](https://github.com/nikhilpravinpise/Helix/issues/52) | GitHub App install fails with `http_401`; live webhook PR check | **Vraj** | Retry Install on GitHub and read the logged reason; push a commit to a sandbox PR |
| [#44](https://github.com/nikhilpravinpise/Helix/issues/44) | Real Slack check of people matching | **Vraj** | Scopes are added; run the checks in the issue |
| [#42](https://github.com/nikhilpravinpise/Helix/issues/42) | Clear the old demo incidents | After #48 | Export, then delete once, on Neon |
| [#43](https://github.com/nikhilpravinpise/Helix/issues/43) | Delete `config/service_registry.yaml` | After #48, **Nikhil** | His sign-in check (steps in the issue), then the delete |
| [#41](https://github.com/nikhilpravinpise/Helix/issues/41) | First-run setup checklist | After #38 | Built as #38's last stage |

Closed since the first version of this handoff: #45 (small follow-ups,
#49) and #50 (self-approval and reassignment, #51).

---

## 8. Known gaps and risks

- **Neon free plan.** Keep anything from querying the database on a
  timer: it sleeps when idle and has 100 compute-hours a month.
- **GitHub App credentials** in Render are refused by GitHub (`http_401`),
  so the PR bot cannot open real PRs until issue #52 is solved. The
  webhook is unaffected and verified.
- **Slack matching is tested only against simulated Slack replies.** The
  real check is issue #44.
- **No row-level security yet** (#58). Roles guard every change, but any
  signed-in person reads all data, no table has a team column and Postgres
  RLS is off. Fine for one team; must ship before sign-up opens (#56).
- **Sessions cannot be revoked**: sign out clears the cookie, but a copied
  cookie works for up to 12 hours. Removing a person locks them out at once.
- **Single team only.** Connections are one per tool for the whole Helix,
  so a second team connecting would replace ours (issue #38).
- **Old demo incidents** still sit in the Render database and show in the
  stats (issue #42).
- **FOLLOWUPS still open:** I5 (a Notion page deleted in the UI reads as
  archived, not missing; not reproduced) and the #21 items now tracked in
  #42. (#16, GitHub webhooks, is done on the hosted Helix.)
- **GitHub CI failures are recorded, not diagnosed** on the hosted Helix
  until it reads live GitHub evidence (the next planned piece of work).
- **GCP deployment** for the course, deferred by decision.
- **Free tier speed:** the first request after a deploy is slow; the
  instance has little CPU, which is why approvals resume in the
  background.

---

## 9. Document map

| Read | When |
|---|---|
| [README.md](README.md), [CONTEXT.md](CONTEXT.md) | What Helix is, the architecture and the phase plan |
| [CLAUDE.md](CLAUDE.md) | Engineering rules for any agent working here |
| [plan.md](plan.md) | Phase-by-phase plan and status |
| [future_plans.md](future_plans.md) | The product plan and every product decision |
| [FOLLOWUPS.md](FOLLOWUPS.md) | Parked findings and their status |
| [HANDOFF-PHASE2-EXIT.md](HANDOFF-PHASE2-EXIT.md) | Phase 2 results and the live local setup |
| [docs/verifying.md](docs/verifying.md), [docs/bring-up.md](docs/bring-up.md) | Running tests and bringing the stack up locally |
| [docs/benchmark/phase-2-evaluation.md](docs/benchmark/phase-2-evaluation.md), [docs/benchmark/tolerance.md](docs/benchmark/tolerance.md) | Benchmark results and tolerance bands |
| [docs/architecture/](docs/architecture/) | Agent graph, state machine, safety policy, provenance |
| [docs/audit-2026-10-05.md](docs/audit-2026-10-05.md) | The codebase audit and its fixes |
| [docs/runbooks/operator.md](docs/runbooks/operator.md), [DEMO.md](DEMO.md) | Operating Helix locally and the local live demo |
| [infra/gcp/README.md](infra/gcp/README.md) | The deferred GCP deployment |
