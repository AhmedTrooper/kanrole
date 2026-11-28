# Kanrole Documentation

Welcome to the documentation for **Kanrole**, a SaaS resume builder and job application tracker.

## Guides

- **[Development & Contributing Guide](./CONTRIBUTING.md)** — local setup, `Makefile` commands, coding conventions, testing, and pull request workflow.
- **[Agent & Architecture Guide](../AGENTS.md)** — repository boundaries, feature-based folder layout, and module rules.
- **[Commit Rules](../COMMIT_RULES.md)** — commit message format and `make precommit` verification phases.

## System Overview

Kanrole is structured as a two-app monorepo:

| Directory | Stack | Responsibility |
| --- | --- | --- |
| `apps/web/` | Next.js 16, React 19, TypeScript, Tailwind CSS v4, shadcn/ui, Bun | Web UI, job tracker, resume editor, and browser-side Typst WASM PDF compilation |
| `apps/api/` | Rust (Edition 2024), Axum, Tokio, SQLx (PostgreSQL), Redis | Auth, resume/job persistence, billing webhooks, and SSE BYOK LLM proxy |

### Architectural Boundaries

- **Typst runs only in the browser**: PDF compilation happens client-side via WASM in `apps/web/`. The Rust API never compiles Typst or generates PDFs.
- **Explicit CORS**: `apps/api/` uses explicit allow-lists for origins, methods, and headers whenever credentialed requests are enabled.
- **UUIDv7 primary keys**: PostgreSQL tables use time-sortable UUIDv7 keys managed via SQLx migrations.

## Prerequisites

- **Bun** (strictly required for `apps/web/` — do not use `npm`, `npx`, `pnpm`, or `yarn`)
- **Rust toolchain** (`cargo`, `rustc`, `rustfmt`, `clippy`)
- **PostgreSQL** and **Redis** (for running `apps/api/` against local services)
- **GNU Make** (for root [Makefile](../Makefile) targets)

## Environment Templates

Copy the tracked environment templates before running locally:

- API: [apps/api/.env.example](../apps/api/.env.example) -> `apps/api/.env`
- Web: [apps/web/.env.example](../apps/web/.env.example) -> `apps/web/.env.local`

See [CONTRIBUTING.md](./CONTRIBUTING.md) for the full local development and verification workflow.
