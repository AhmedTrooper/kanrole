# Kanrole Architecture & Product Plan

**Kanrole** is a single-user resume builder and job application tracker built around a clean workload split: **Rust server + workers** handle backend tasks and AI structured extraction/tailoring, and **browser WASM** handles all Typst PDF rendering.

## Product, Pricing & Conversion

- **Pricing:** Single **$12/year** plan with no tiers, no free plan, and no time-limited trial.
- **Conversion Flow:** A short landing-page product video (hosted as compressed MP4/WebM on Cloudflare Pages/R2) paired with an unauthenticated, browser-only Typst WASM sandbox so visitors can verify editor speed and PDF quality before paying.
- **Scope Guardrails:** Single-user only (no multi-user teams or real-time collaboration) and ATS-friendly photo-free resumes—eliminating object storage and collaboration overhead.
- **Unit Economics:** After Merchant of Record fees (5% + $0.50 via Paddle or Polar = $1.10), net revenue is **$10.90/user/year**. Eight paying users cover an entire year of a ~$6.50/month VPS.

## Workload Split: Server vs. Browser WASM vs. Extension

| Layer | Responsibilities | Why |
| --- | --- | --- |
| **Rust Server (Axum + Workers)** | Auth, PostgreSQL CRUD, raw HTML / job text ingestion into structured JSON via `rig-core`, BYOK LLM streaming and prompt execution, payment webhook handling, and background jobs (emails, retries, async tasks). | Keeps system prompts and extraction schemas private and instantly updatable; eliminates brittle client-side scraping; handles durable async work cleanly. |
| **Browser WASM (Typst)** | Live Typst compilation, font rendering, and PDF export directly on the user's device. | Zero server CPU spikes during PDF exports and zero S3 PDF storage costs. |
| **Chrome Extension (MV3)** | Lightweight clipper that just sends raw job text and the page URL from active job-board tabs directly to Axum. | No field parsing, no brittle DOM scrapers, and no LLM SDKs in the extension; avoids MV3 service worker timeouts, exposed prompts, and slow Web Store review cycles. |

### Job Ingestion Pipeline (Raw HTML / Text -> Structured JSON)

1. **Input to Axum:** The Chrome extension simply sends **raw job text + page URL**; the web app/API can send either **raw HTML** or **raw job text** (plus optional URL) directly to Axum.
2. **Structured Extraction via `rig-core`:** Axum passes the raw HTML or job text through **`rig-core`** structured responses (`serde`-typed schema) to produce clean, validated **structured JSON** (job title, company, location, work mode, compensation, skills, requirements, responsibilities, and cleaned description).
3. **Persistence:** Axum saves the extracted structured JSON (`JSONB`), source URL, and indexed fields in PostgreSQL on the unified job record.

## Data Model & Storage

- **PostgreSQL (Primary App Datastore):** Stores user accounts, subscription timestamps, and unified job objects containing structured job JSON (`JSONB` produced by `rig-core`), source URL/raw text reference, indexed fields (job title, company), pipeline status enum (`saved`, `applied`, `interviewing`, `offer`, `rejected`), notes, and linked Typst `.typ` source text.
- **Redis (Optional / Supporting):** Session cache, transient state, or distributed rate limiting if enabled alongside PostgreSQL.
- **No Application S3:** Resume text is only a few kilobytes in Postgres, and PDFs compile client-side. The only recommended object storage is a free Cloudflare R2 bucket strictly for nightly encrypted `pg_dump` off-site backups.
- **Hosting:** Axum API, Rust workers, and PostgreSQL on a single ~$6.50/month VPS (Docker Compose or `k3s`) or Railway/Fly.io, with the frontend, Typst WASM binary, and curated resume fonts served from Cloudflare Pages / CDN.

---

## Rust Crates for Kanrole (`apps/api/` — Server & Workers)

No Typst or PDF crates are needed on the backend because PDF compilation runs entirely in browser WASM.

### 1. Core Web, Async Runtime & CORS

- **`axum`** — HTTP router, request extractors, and built-in Server-Sent Events (SSE) for streaming BYOK AI responses back to the browser.
- **`tokio`** — Multithreaded async runtime powering both the Axum HTTP server and background worker loops.
- **`tower-http`** — Solves CORS via `CorsLayer` (configured with explicit origins, methods, headers, and credentials—never `Any` with credentials), plus gzip compression, request body limits, tracing, and timeouts.
- **`axum-extra`** — Signed or `HttpOnly` cookie utilities for session handling.

### 2. Background Workers

- **`apalis`** — Multithreaded background job processing framework supporting retries, concurrency limits, and graceful shutdown.
- **`apalis-postgres`** — Runs durable job queues directly on top of the existing PostgreSQL database with polling or trigger-based storage, avoiding an extra broker.
- **`apalis-nats` + `async-nats`** *(optional alternative)* — Use instead of `apalis-postgres` only if NATS JetStream is needed for high-throughput queues, pull/push consumers, or cron scheduling (requires NATS 2.12+, or 2.14+ for cron support).

### 3. AI / Structured Job Extraction & BYOK Tailoring

- **`rig-core`** — Modular Rust LLM framework providing unified provider traits across OpenAI, Anthropic, Gemini, OpenRouter, and other HTTP providers; used for both **structured JSON extraction** from raw HTML / job text and **BYOK resume tailoring**.
- **`rig-bedrock`** *(optional)* — Companion crate exposing AWS Bedrock completion and streaming models through Rig's traits if AWS credentials are supported in BYOK.
- **`reqwest`** — Async HTTP client (configured with `rustls-tls` and `default-features = false` to avoid OpenSSL Docker build issues) for outbound API and webhook calls.
- **`futures-util` or `tokio-stream`** — Piping async LLM token streams cleanly into Axum SSE responses.

### 4. Database, Cache & Data Types

- **`sqlx`** — Compile-time checked PostgreSQL queries, connection pooling, and SQL migrations (`runtime-tokio`, `tls-rustls`, `postgres`, `uuid`, `chrono`, `migrate`).
- **`serde` + `serde_json`** — Request/response payloads, `rig-core` structured JSON extraction models, and PostgreSQL `JSONB` columns.
- **`uuid`** — Time-sortable `v7` UUIDs for Postgres primary keys.
- **`chrono`** — Timestamps for application tracking, `subscription_ends_at`, and audit columns.
- **`redis`** *(features: `tokio-comp`, `connection-manager`)* — Async Redis client with automatic reconnection when Redis caching/sessions are enabled.

### 5. Auth, Security, Webhooks & Rate Limiting

- **`argon2`** — Password hashing for email/password authentication.
- **`jsonwebtoken`** *(or **`rand` + `sha2`** for opaque DB/Redis sessions)* — Authenticating requests from both the web app and the Chrome extension.
- **`aes-gcm` + `base64`** — Encrypting stored BYOK API keys at rest in PostgreSQL (skip if BYOK keys remain browser-only and are sent per request).
- **`hmac` + `sha2` + `hex`** — Verifying cryptographic webhook signatures from Paddle or Polar when users complete the $12/year checkout.
- **`tower_governor`** — Key-based and global rate-limiting middleware for Tower/Axum to protect auth, ingestion, and BYOK proxy routes.

### 6. Validation, Error Handling & Observability

- **`thiserror`** — Centralized `AppError` enum mapped cleanly into Axum `IntoResponse`.
- **`validator`** — Input validation for emails, job URLs, raw payload sizes, and Typst source size limits.
- **`tracing` + `tracing-subscriber`** — Structured JSON logging across both Axum and Apalis workers.
- **`dotenvy`** — Loading `.env` configuration during local development.

---

## Browser WASM & Non-Rust Stack

- **Frontend (`apps/web/`):** Next.js 16 (App Router), React 19, TypeScript, Tailwind CSS v4, shadcn/ui, TanStack Query, Zustand, Zod, Motion, and Hugeicons — strictly managed with **Bun**.
- **Browser Typst WASM Engine:** **`typst-wasm`** (promise-based WASM compiler API that loads font files and compiles `.typ` sources in the browser) or **`typst.ts`**.
- **Resume Fonts:** A curated bundle of 5–10 ATS-friendly `.ttf`/`.otf` fonts hosted on the CDN (or bundled with the WASM asset), loaded explicitly into the WASM compiler and cached by the browser after first visit.
- **Chrome Extension:** Lightweight TypeScript/JavaScript Manifest V3 extension that just sends raw job text + page URL directly to Kanrole's Axum API, where `rig-core` extracts and saves structured JSON.
- **Billing & Tax:** Paddle or Polar (Merchant of Record handling global VAT/sales tax for the $12/year plan).
