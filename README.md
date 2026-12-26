# n8n AI Automation Portfolio

A collection of production-grade **n8n AI Automation** workflows engineered with real-world reliability patterns: **fail-safe HTTP retries, strict JSON Structured Outputs, PostgreSQL + Google Sheets deduplication, Human-in-the-Loop (HITL) Gmail drafts, and global error alerting**.

---

## Project 1: AI Lead Enrichment, Scoring & Instant Follow-Up Engine (`workflows/01-ai-lead-qualification.json`)

![AI Lead Qualification Engine](screenshots/01-ai-lead-qualification.png)

### The Business Problem
Inbound B2B leads go cold when sales teams spend hours manually researching prospect websites, filtering spam/low-budget inquiries, updating spreadsheets, and writing first-touch emails.

### How It Works
1. **Lead Intake (`On form submission`):** Captures prospect Name, Work Email, Company Website, Estimated Budget (USD), and Inquiry via a live web form.
2. **Fail-Safe Website Enrichment (`HTTP Request` + `Code` Node):** Automatically fetches the prospect's homepage (configured with `Retry On Fail` + `Continue` so broken/blocked sites never crash the pipeline) and strips noisy HTML/scripts down to clean text to minimize LLM token cost.
3. **Structured AI Qualification (`Basic LLM Chain` + `Google Gemini 3.5 Flash Lite` + `Structured Output Parser`):** Evaluates the lead against an ICP scoring rubric (`1–10`) and enforces strict JSON output (`score`, `tier`, `companySummary`, `painPoints`, `reasoning`, `emailSubject`, `emailBody`).
4. **PostgreSQL Source-of-Truth & Deduplication (`Execute a SQL query`):** Runs in parallel for **100% of submissions** using `INSERT ... ON CONFLICT (email) DO UPDATE` so duplicate leads update cleanly without creating duplicate records.
5. **Tier-Based Routing & HITL Sales Actions (`Switch` → `Google Sheets` → `Gmail Draft`):**
   - **Hot (`8–10`) & Warm (`5–7`) Leads:** Upsert into a live **Google Sheets** Sales Pipeline (matched on `Email`) and generate a personalized **Gmail Draft** for human review *(never auto-sends cold emails without sign-off)*.
   - **Low / Spam (`1–4`) Leads:** Logged quietly in PostgreSQL only—zero spreadsheet clutter or sales spam.

---

## Project 2: Automated Invoice / Receipt Extraction & Accounting Reconciliation (`workflows/02-invoice-reconciliation.json`)

![Invoice Extraction & Reconciliation](screenshots/02-invoice-reconciliation.png)

### The Business Problem
Finance and ops teams waste hours manually typing PDF/photo invoices into ledgers, renaming files for Drive archives, and catching duplicate submissions or vendor math overcharges.

### How It Works
1. **Binary Invoice Upload (`On form submission`):** Accepts `.pdf`, `.png`, `.jpg`, or `.jpeg` receipts and captures the submitter name.
2. **Multimodal Vision Extraction (`Google Gemini 3.5 Flash Lite` — `Analyze an image`):** Reads line items, vendor, invoice number, date, currency, subtotal, tax, and printed total into clean JSON without hallucinating arithmetic.
3. **Deterministic Math Verification (`Code` Node):** Independently sums `lineItems`, checks `subtotal + tax === total` (within `$0.02` rounding tolerance), validates required invoice fields, and builds a standardized archive filename (`YYYY-MM-DD_Vendor_InvoiceNumber.ext`).
4. **PostgreSQL Duplicate Protection (`Execute a SQL query`):** Queries `n8n_invoices` (`invoice_number PRIMARY KEY`) to detect previously booked invoices before writing.
5. **Conditional Routing (`If` → Valid & Unique vs. Finance Review):**
   - **Valid & Unique (`true`):** Inserts the structured record (including JSONB line items) into PostgreSQL, re-attaches the original binary receipt, and auto-uploads the renamed file to **Google Drive**.
   - **Math Error or Duplicate (`false`):** Blocks double-booking and sends a **Gmail** Human-in-the-Loop review alert to Finance detailing the printed vs. calculated total and exact discrepancy.

*Includes test fixtures in `samples/` (`invoice-valid-INV-2026-8841.png` and `invoice-math-error-INV-2026-9902.png` with a `$100` overcharge).*

---

## Project 3: Autonomous Multi-Tool Support Agent + ResolveOps Integration (`workflows/03-autonomous-support-agent.json`)

![Autonomous Support Agent](screenshots/03-autonomous-support-agent.jpg)

### The Business Problem
Support teams need AI to handle inbound customer emails end-to-end—verifying real order status, checking refund/SLA policies, and logging tickets—without risking hallucinations, prompt-injection abuse, or unreviewed outbound replies.

### How It Works (Advanced Multi-Tool Agent + Pause/Resume HITL)
1. **Live Inbox Trigger (`Gmail Trigger`):** Polls incoming support emails (`subject:SupportTest` safety filter for testing) and wraps customer body text in `<untrusted_customer_email>` delimiters against indirect prompt injection.
2. **Autonomous Multi-Tool `AI Agent` (`Google Gemini 3.5 Flash Lite` + `Structured Output Parser` + `maxIterations: 6`):** Dynamically decides when and how to call 3 live tools:
   - **`lookup_order_in_db` (`Postgres Tool`):** Queries live `orders` & `customers` tables to verify paid/refunded status, amount, and plan tier.
   - **`search_resolveops_policies` (`HTTP Request Tool`):** Calls the custom **[ResolveOps](https://github.com/dev-St0ic/ResolveOps)** PostgreSQL `pgvector` Hybrid RAG API (`POST /api/knowledge/search`) to ground every reply in official refund & SLA rules.
   - **`create_resolveops_ticket` (`HTTP Request Tool`):** Calls the **ResolveOps** Webhook API (`POST /api/webhooks/tickets`) to create and triage a live ticket inside the Next.js dashboard.
3. **True Pause-and-Resume Human-in-the-Loop (`If` → `Gmail: Send message and wait for response`):** For real support tickets, pauses execution mid-flight and emails a supervisor the agent's findings, policy citation, ticket number, and proposed reply with clickable **Approve / Decline** buttons.
4. **Automated Thread Reply (`If1` → `Gmail: Reply to a message`):** Only when the human clicks **Approve** does the workflow wake up and send the reply directly inside the customer's Gmail thread.

---

## Project 4: AI Omnichannel Booking Concierge, 24h Reminders & FrontDesk AI Bridge (`workflows/04a-ai-booking-concierge.json`, `04b-automated-24h-reminders.json`, `04c-frontdesk-voice-webhook.json`)

![AI Omnichannel Booking Concierge](screenshots/04a-ai-booking-concierge.jpg)

![Automated 24h Appointment Reminders](screenshots/04b-automated-24h-reminders.png)

### The Business Problem
Service businesses (clinics, salons, spas, home services) lose revenue every day from slow replies across chat channels, manual calendar management, accidental double-bookings, and customer no-shows.

### How It Works (Modular Omnichannel Architecture — Connected Live to [FrontDesk AI](https://frontdesk-ai-woad.vercel.app/))
Split into **3 modular workflows** (preventing monolith canvas sprawl) backed by PostgreSQL:

1. **Workflow `04a` — Omnichannel AI Booking Concierge (`Web Chat` + `Telegram` + `Voice Notes`):**
   - **Omnichannel Intake & Voice Transcription:** Accepts both text and real mobile voice notes (`.oga`/audio uploads), transcribes speech verbatim via **Google Gemini (`Analyze audio`)**, and normalizes every platform into one standard session schema (`channel`, `sessionId`, `senderId`, `inputType`, `messageText`, `todayDate`) via `Prepare Session`.
   - **Persistent `Postgres Chat Memory`:** Stores multi-turn conversation history per customer (`web_<id>` / `tg_<id>`) in PostgreSQL (`n8n_chat_histories`) so returning customers never repeat context.
   - **6 Live Booking Tools (`Google Gemini 3.5 Flash Lite` + Anti-Hallucination Guardrails):**
     - `get_services_and_availability`: Queries live service pricing (`n8n_services`) and booked slots (`n8n_bookings`) in one SQL call.
     - `create_booking_in_db`: Inserts confirmed appointments with a **PostgreSQL partial unique index** (`UNIQUE (booking_date, start_time) WHERE status = 'confirmed'`) that physically prevents double-booking race conditions and generates `BK-XXXX` codes.
     - `manage_booking_in_db`: Looks up or cancels existing appointments by booking code or email.
     - `create_calendar_event`: Syncs confirmed appointments straight to **Google Calendar**.
     - `send_booking_confirmation`: Emails booking & cancellation confirmations via **Gmail**.
     - `sync_booking_to_frontdesk`: Syncs Telegram bookings **and** cancellations live to the deployed **[FrontDesk AI](https://frontdesk-ai-woad.vercel.app/)** web dashboard (`POST /api/webhooks/inbound`).
   - **Platform Reply Router (`Route By Platform`):** Routes the AI response back to the originating channel (`web_chat` or `telegram` with safe HTML escaping — easily extensible to Meta Messenger / WhatsApp via the same adapter pattern).

2. **Workflow `04b` — Automated 24h Appointment Reminders (`Schedule Trigger`):**
   - Runs every 15 minutes, queries `n8n_bookings` for upcoming confirmed appointments (`reminder_24h_sent = FALSE`), sends a branded reminder email via **Gmail**, and immediately marks `reminder_24h_sent = TRUE` in PostgreSQL for **100% idempotency** (zero duplicate reminders).

3. **Workflow `04c` — FrontDesk AI Voice-to-Calendar & Email Bridge (`Webhook`):**
   - Receives real-time `booking.confirmed` and `booking.cancelled` webhooks from **[FrontDesk AI](https://github.com/dev-St0ic/frontdesk-ai)** (`POST /webhook/frontdesk-booking`), automatically creating titled **Google Calendar** events and sending confirmation or cancellation emails via **Gmail**.

---

## Project 5: SnapLedger Mobile AI Receipt OCR & Expense Approval Engine (`workflows/05a-snapledger-receipt-ocr.json`, `05b-snapledger-approvals-sync.json`)

![SnapLedger Mobile Receipt OCR Workflow](screenshots/05a-snapledger-receipt-ocr.jpg)

### The Business Problem
Field teams, agencies, and SMEs waste hours collecting crumpled paper receipts, typing VAT totals into spreadsheets, catching restricted or duplicate expenses, and chasing manager sign-offs over chat.

### How It Works (Connected Live to [SnapLedger Mobile](https://github.com/dev-St0ic/snapledger-mobile) — React Native + Expo)
Split into **2 modular mobile-API workflows** backed by PostgreSQL (`n8n_expenses`):

1. **Workflow `05a` — Mobile Receipt OCR, Policy Engine & Async Auto-Approval (`POST /webhook/snapledger-scan`):**
   - **Base64-to-Binary Pipeline (`Convert to File`):** Converts compressed mobile JPEG uploads from the React Native camera into binary attachments for multimodal OCR.
   - **Multimodal Vision Extraction (`Google Gemini — Analyze an image`):** Extracts merchant, category, date, currency, 12% VAT breakdown (`subtotal`, `vat`, `total`), itemized line items, and policy flags (e.g., alcohol/restricted items) into strict JSON.
   - **Deterministic Policy Engine (`Code` Node):** Enforces configurable spend caps (`₱5,000` default), builds a receipt fingerprint hash, assigns `EXP-XXXX` codes, and routes claims to `approved` vs. `pending_approval`.
   - **PostgreSQL Persistence + Non-Blocking Auto-Approval Email (`Insert rows` → `Respond to Webhook` → `If` → `Gmail`):** Persists the expense, responds immediately to the mobile app, and asynchronously emails auto-approved receipts in the background.

2. **Workflow `05b` — Mobile Ledger Sync & Manager Approvals (`GET /webhook/snapledger-expenses` + `POST /webhook/snapledger-decision`):**
   - **Live Mobile Sync:** Serves the latest 50 persisted PostgreSQL rows directly to the React Native ledger with CORS enabled for web and mobile clients.
   - **Manager Decision Pipeline:** Updates `status` and `reviewer_note` in PostgreSQL, sends a branded **Gmail** approval/decline notice to the employee, and triggers an **Expo Push Notification** (`https://exp.host/--/api/v2/push/send`) with fault-tolerant `Continue on Error` handling.

---

## Project 6: Scheduled Multi-Format Facebook Page Auto-Poster — Text, Photos & Reels (`workflows/06-scheduled-facebook-auto-poster.json`)

![Scheduled Facebook Page Auto-Poster](screenshots/06-scheduled-facebook-auto-poster.png)

### The Business Problem
Creators, agencies, and technical founders struggle to maintain consistent daily publishing across Facebook Feed posts, visual carousels/photos, and vertical Reels without paying for expensive SaaS schedulers or spending an hour every evening writing captions and uploading videos manually.

### How It Works (Zero-Typing, Zero-Cost Multi-Format Publishing Engine)
1. **Daily Schedule & Drive Queue Scanner (`Schedule Trigger` → `Find Next Media` with `Always Output Data`):** Fires daily at 7:00 PM (`Asia/Manila`) and scans a dedicated Google Drive drop folder (`Facebook Photos & Reels`) for the next unposted `.mp4` video or `.png`/`.jpg` photo—zero manual spreadsheet entry required.
2. **Smart Content Brief & 14-Pillar Auto-Topic Fallback (`Build Content Brief` Code Node):** Auto-detects `reel` (`.mp4`/`.mov`) vs. `photo` (`.png`/`.jpg`) from the file's MIME type and extracts topic hints from descriptive filenames; when the folder is empty, rotates across 14 engineering content pillars so the Page automatically publishes fresh daily `text` posts and never misses a day.
3. **Structured AI Copywriting (`Google Gemini 3.5 Flash Lite` + `Parse Post Payload` Code Node):** Generates a punchy hook, mobile-friendly body copy, CTA question, and hashtags in strict JSON (with `Retry On Fail` enabled for API resilience).
4. **3-Branch Format Router (`Switch` on `PostType`):**
   - **`text` → `Publish Text Post` (`Facebook Graph API` — `POST /me/feed`):** Publishes AI-written text posts directly to the Page feed.
   - **`photo` → `Download Photo` (`Google Drive`) → `Publish Photo` (`POST /me/photos`):** Downloads the binary image from Google Drive and publishes it with the AI-generated caption.
   - **`reel` → `Init Reel Upload` → `Upload Reel Binary` → `Publish Reel` (Meta 3-Step Reels API — `POST /me/video_reels`):** Initializes a Reels upload session, transfers the vertical `.mp4` directly from Google Drive to Meta's `rupload.facebook.com` via hosted `file_url` with encrypted Header Auth, and publishes the Reel with caption (`video_state=PUBLISHED`).
5. **Closed-Loop Audit Log & Drive Archiving (`Log Post to Sheet` → `Has Media?` → `Archive to Posted`):** Appends every published post (`ID`, `Topic`, `PostType`, `Status`, `Caption`, `PostID`, `PostedAt`, `MediaFileId`) to Google Sheets for audit history, then automatically moves posted media files into a `Posted/` subfolder in Google Drive for 100% deduplication.

---

## Project 7: HubSpot CRM Revenue-Ops Pipeline + Global Error Monitor & DLQ (`workflows/07a-hubspot-crm-revops.json`, `07b-global-error-monitor-dlq.json`)

![HubSpot CRM Revenue-Ops Pipeline](screenshots/07a-hubspot-crm-revops.png)

![Global Error Monitor & Dead-Letter Queue](screenshots/07b-global-error-monitor-dlq.png)

### The Business Problem
Growing B2B companies lose inbound pipeline when leads sit unqualified in form inboxes, sales reps manually copy contacts/companies/deals into HubSpot CRM, and silent workflow errors drop leads without alerting engineering.

### How It Works (Production CRM Sync + Dead-Letter Queue Reliability Pattern)
Split into **2 linked workflows** backed by PostgreSQL (`sql/02_create_crm_and_dlq_tables.sql`):

1. **Workflow `07a` — HubSpot CRM Revenue-Ops Pipeline (11 Nodes):**
   - **Lead Intake & Fail-Safe Enrichment (`Form Trigger` → `HTTP Request` with `Retry On Fail` + `Continue` → `Clean Website Text`):** Captures prospect contact, company, website, budget, and inquiry; scrapes homepage copy safely so blocked/unreachable sites never break CRM sync.
   - **Structured ICP Scoring (`Google Gemini 3.5 Flash Lite` + `Parse Lead & Score`):** Evaluates fit (`1–10`) into `Hot` (`8–10`), `Warm` (`5–7`), or `Cold` (`1–4`) tiers with strict JSON output (`industry`, `companySummary`, `painPoints`, `discoveryQuestions`, `emailSubject`, `emailBody`).
   - **Live HubSpot CRM Sync (`Upsert HubSpot Contact` → `Create HubSpot Company` → `Hot or Warm Lead?` → `Create HubSpot Deal`):** Connects via modern **HubSpot Service Key** authentication to upsert contacts idempotently, create company records with AI-enriched descriptions, and automatically open pipeline deals (`appointmentscheduled`) only for qualified `Hot`/`Warm` (`icpScore >= 5`) leads.
   - **Human-in-the-Loop Outreach & PostgreSQL Audit (`Create Sales Draft` → `Log Lead to Postgres`):** Drafts personalized first-touch Gmail follow-ups for human review and upserts every lead (`ON CONFLICT (email)`) into `n8n_crm_leads` along with `hubspot_contact_id` and `hubspot_deal_id`.

2. **Workflow `07b` — Global Error Monitor & Dead-Letter Queue (3 Nodes, Wired via `Error Workflow`):**
   - **`Error Trigger` → `Log Failure to DLQ` → `Send Ops Error Alert`:** Automatically catches any unhandled failure in `07a` (or any attached production workflow), records `execution_id`, `workflow_name`, `failed_node`, `error_message`, and `execution_url` into PostgreSQL (`n8n_dead_letter_queue`, status `open`), and sends an immediate Gmail incident alert to engineering so zero leads are ever silently lost.

---

## Portfolio Workflows Index
- [x] **01 — AI Lead Enrichment, Scoring & Instant Follow-Up Engine** (`workflows/01-ai-lead-qualification.json`)
- [x] **02 — Automated Invoice / Receipt Extraction & Accounting Reconciliation** (`workflows/02-invoice-reconciliation.json`)
- [x] **03 — Autonomous Multi-Tool Support Agent + ResolveOps Integration** (`workflows/03-autonomous-support-agent.json`)
- [x] **04 — AI Omnichannel Booking Concierge, 24h Reminders & FrontDesk AI Bridge** (`workflows/04a`, `04b`, `04c`)
- [x] **05 — SnapLedger Mobile AI Receipt OCR & Expense Approval Engine** (`workflows/05a-snapledger-receipt-ocr.json`, `05b-snapledger-approvals-sync.json`)
- [x] **06 — Scheduled Multi-Format Facebook Page Auto-Poster (Text, Photos & Reels)** (`workflows/06-scheduled-facebook-auto-poster.json`)
- [x] **07 — HubSpot CRM Revenue-Ops Pipeline + Global Error Monitor & DLQ** (`workflows/07a-hubspot-crm-revops.json`, `07b-global-error-monitor-dlq.json`)

---

## Run Locally with Docker

```powershell
# 1. Start local n8n (http://localhost:5678)
docker compose up -d

# 2. Import any workflow JSON from workflows/ via the n8n UI (... -> Import from File)
# 3. Connect your Google Gemini API key, PostgreSQL, and Google OAuth credentials
```
