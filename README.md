# Clops GTM

An early-stage go-to-market intelligence workspace for founders and growth teams. The product begins with a company website and is designed to grow into market research, launch planning, and always-on competitor monitoring.

## Stack

- **Web:** Next.js 16, React 19, TypeScript
- **API:** FastAPI, SQLAlchemy 2
- **Database:** PostgreSQL 16
- **AI chat:** OpenAI Responses API with workspace-scoped function tools (optional)

## Run locally

### Full stack with Docker

```bash
cp .env.example .env
# Set unique APP_SECRET, ENCRYPTION_KEY, and POSTGRES_PASSWORD values before sharing the app.
# For hosted use, set NEXT_PUBLIC_API_URL and CORS_ORIGINS to the deployed HTTPS URLs.
# Optional first-run bootstrap: set both SUPERADMIN_EMAIL and SUPERADMIN_PASSWORD.
docker compose up --build
```

Open [http://localhost:3001](http://localhost:3001). API docs are at [http://localhost:8001/docs](http://localhost:8001/docs).
The host ports default to `3001` (web) and `8001` (API). PostgreSQL stays on Docker’s internal network, so a host PostgreSQL port conflict cannot prevent the app from starting. Set `WEB_HOST_PORT` or `API_HOST_PORT` if those ports are already taken. To access the database shell, run `docker compose exec db psql -U clops -d clops_gtm`.
The API receives PostgreSQL credentials as separate settings so punctuation in `POSTGRES_PASSWORD` is handled safely. PostgreSQL only applies that password when its data volume is first initialized; changing `.env` later does not rotate the existing database role password.

Create an organization account at the landing page. Each new organization begins on the Free plan. For a first-run superadmin account, set `SUPERADMIN_EMAIL` and `SUPERADMIN_PASSWORD`; the API seeds the account once and stores only a password hash. Remove `SUPERADMIN_PASSWORD` from `.env` after the first startup. Passwords can be changed in **Settings**. Team invites create shareable, expiring invitation links; SMTP delivery is not configured yet. Public signup does not verify email ownership or apply rate limits, so keep pilot signup private and share invite links directly.

Organizations store encrypted OpenAI keys in **Settings**. AutoGTM and Product Market Fit analysis fetch a public website, use OpenAI Responses with live web search, and save reviewable reports. Workflow and agent runs can generate GTM drafts. OpenAI web search and model usage are charged to the key owner. Prospecting can use Apollo and optional Hunter verification. Approved outreach can send through Resend; use it only after confirming permission, sender-domain setup, suppression handling, and applicable email requirements for the pilot. Configure `RAZORPAY_KEY_ID` and `RAZORPAY_KEY_SECRET` for Razorpay Checkout. Bank transfer instructions can be set with `BANK_TRANSFER_INSTRUCTIONS`; a superadmin reviews the submitted transfer reference and activates the plan. Razorpay credentials stay server-side.

### Web only

```bash
npm install
npm run dev
```

### API only

```bash
cd backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
DATABASE_URL=postgresql+psycopg://clops:clops@localhost:5432/clops_gtm uvicorn app.main:app --reload
```

The API creates its initial tables on startup and applies additive SQL changes. Before production, move to managed migrations, configure strong secrets and allowed origins, use HTTPS, add signup/login rate limits and email verification, set up invitation email delivery, provide data export/deletion and retention controls, and operate monitored background workers. Validate backup and restore procedures before putting startup data into the service.

## Workspace capabilities

- Company workspace create, list, edit, switch, and delete (deleting a company removes its related workspace records).
- Website research run create, list, update status/findings, and delete.
- GTM plan create, list, edit, and delete, including positioning, ideal customer profile, channels, launch goal, and notes.
- Competitor create, list, edit, and delete, with nested market signal create, list, edit, and delete.
- Five GTM teammates are seeded once per company: Market & ICP Analyst, GTM Strategist, Competitor Intelligence, Product Launch Planner, and Growth Experiment Analyst. Teammates can be edited, enabled/paused, deleted, and supplemented with custom agents. Deleting the defaults does not recreate them.
- Agent settings include specialty, instructions, and run cadence. The quick action creates a research run, a tailored draft plan, or opens competitor intelligence based on specialty.
- GTM Playbook: create, edit, and delete reusable company, product, ICP, positioning, proof, customer-pain, competitor, and brand-voice entries. Nine industry-neutral starter templates are available. Saved context is available to workflow runs.
- Workflow builder: start from eight reusable templates for market/ICP research, messaging, launches, competitor sales plays, customer evidence, prospecting, and growth experiments; add/reorder/disable actions; edit action instructions; pause workflows; run manually; review and delete run history.
- GTM Copilot chat: persistent, company-scoped chat that answers from saved workspace context and can create internal plan drafts, queue research, run enabled agents, or execute saved workflows when requested. It does not send or publish externally.
- AutoGTM: fetches public website text, searches the live web with OpenAI, and saves sourced research and GTM plan drafts for review.
- Organization accounts: registration, login, Free-plan onboarding, organization-scoped workspace access, team roles, and shareable team invitations.
- Settings and billing: encrypted organization API keys, editable outcome-based packages and usage limits, Razorpay checkout, bank-transfer references, transactions, and plan status. Free-plan limits are enforced for agents, competitors, and seats.
- Superadmin: tenant directory, plan/package create-edit-archive, direct plan assignment, and manual bank-transaction approval or rejection. Bootstrap the first superadmin through `SUPERADMIN_EMAIL` and `SUPERADMIN_PASSWORD`.

Records are stored in PostgreSQL and workspace access is scoped to the signed-in organization. Research requests are queued records and findings can be edited in the research view. Workflow actions produce reviewable drafts from saved playbook entries. An organization OpenAI key enables workspace-aware chat, website-to-market analysis, and generated workflow drafts. Website requests are limited to public HTTP/HTTPS hosts.
