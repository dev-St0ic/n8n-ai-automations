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

## Upcoming Portfolio Workflows
- [x] **01 — AI Lead Enrichment, Scoring & Instant Follow-Up Engine** (`workflows/01-ai-lead-qualification.json`)
- [x] **02 — Automated Invoice / Receipt Extraction & Accounting Reconciliation** (`workflows/02-invoice-reconciliation.json`)
- [ ] **03 — AI Support & Inbox Triage + Policy-Grounded Draft Copilot** *(Connects n8n → ResolveOps Webhook/MCP)*
- [ ] **04 — Meeting Transcript → CRM Update & Action-Item Automator**
- [ ] **05 — Automated Competitor / Job / Market Monitor + Weekly Digest**

---

## Run Locally with Docker

```powershell
# 1. Start local n8n (http://localhost:5678)
docker compose up -d

# 2. Import any workflow JSON from workflows/ via the n8n UI (... -> Import from File)
# 3. Connect your Google Gemini API key, PostgreSQL, and Google OAuth credentials
```
