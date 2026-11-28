# Kanrole — Agent Guide

Kanrole is a production-grade SaaS resume builder and job tracker.

Read [COMMIT_RULES.md](./COMMIT_RULES.md) before making any commit. When working inside `apps/web/`, also follow [apps/web/AGENTS.md](./apps/web/AGENTS.md) for Next.js 16 documentation and breaking-change guidance.

## Stack & Hard Boundaries

- **Frontend (`apps/web/`)**: Next.js 16 (App Router), React 19, TypeScript, Tailwind CSS v4, shadcn/ui, TanStack Query, Zustand, Zod, Motion, clsx, Hugeicons.
- **Resume Compilation**: Typst runs strictly in the browser via WASM inside `apps/web/`. Never add Typst or PDF generation crates to `apps/api/Cargo.toml`.
- **Backend (`apps/api/`)**: Rust (Edition 2024) with Axum, Tokio, SQLx (PostgreSQL, UUIDv7, migrations), Redis, Tracing, `tower-http` (CORS, gzip, limits, timeouts, trace), `reqwest` (`rustls-tls`) for the BYOK LLM SSE proxy, auth/encryption, and payment webhook verification.
- **Package Managers & Runtimes**:
  - Strictly use **Bun** (`bun`, `bunx` / `bun x`) for all JavaScript/TypeScript dependencies, scripts, tests, and tooling. Never use `npm`, `npx`, `pnpm`, or `yarn`. Keep `apps/web/bun.lock` tracked.
  - Strictly use **Cargo** (`cargo`) for all Rust backend operations. Keep `apps/api/Cargo.lock` (binary app) and `apps/api/.sqlx/` (when using SQLx offline mode) tracked.

## Git Branching Policy

- **Work directly on `dev` only**: Never create feature branches and never merge branches. All agent development and commits happen directly on the `dev` branch.
- **Verify the active branch first**: Check `git branch --show-current` before making edits or committing.
- **Alert if on `main` (or any branch other than `dev`)**: If the user forgot to switch and the repo is checked out on `main` (or any non-`dev` branch), **stop immediately and alert the user**, explicitly stating that agents are forced to work on the `dev` branch only, and wait until the repo is switched to `dev` before proceeding.
- **Contributors vs. agents**: The no-feature-branch rule applies to agents only. Human contributors may work on feature branches created from `dev` and open pull requests targeting `dev`, where contributions are merged.

## Repository Layout & Architecture

Keep the codebase feature-based, predictable, and modular with small, single-responsibility files.

### Frontend (`apps/web/`)

```text
apps/web/
├── app/                      # Next.js App Router: thin route files, layouts, loading/error boundaries
│   ├── (marketing)/          # Public landing and pricing pages
│   ├── (auth)/               # Sign-in, sign-up, and auth callback routes
│   └── (app)/                # Authenticated workspace routes (resumes, jobs, settings)
├── features/                 # Feature modules (primary home for product code)
│   └── <feature>/            # e.g., auth, resumes, job-tracker, ai-assistant, billing, typst-preview
│       ├── api/              # Typed HTTP calls and TanStack Query keys/queries/mutations
│       ├── components/       # Feature-scoped UI components
│       ├── constants/        # Feature constants, status maps, limits
│       ├── hooks/            # Feature-scoped React hooks and store selectors
│       ├── schemas/          # Zod schemas and inferred validation types
│       ├── stores/           # Feature Zustand stores (drafts, editor/UI state)
│       ├── types/            # Feature TypeScript types and DTOs
│       ├── utils/            # Pure feature helper functions
│       └── index.ts          # Public barrel exports for cross-feature imports
├── components/               # Shared cross-feature components only
│   ├── ui/                   # shadcn/ui primitives (`bunx shadcn@latest add <component>`)
│   └── layout/               # Shared shell, navigation, and layout chrome
├── hooks/                    # Shared cross-feature React hooks
├── constants/                # App-wide constants (routes, config keys, limits)
├── lib/                      # Shared infrastructure (API client, env parsing, `cn`, Typst WASM loader)
└── types/                    # Shared cross-feature domain/API types
```

Frontend rules:
- Keep `app/**/page.tsx` thin; delegate UI and logic to `features/<feature>/`.
- Co-locate code inside `features/<feature>/` first. Move code to top-level `components/`, `hooks/`, `constants/`, or `lib/` only when shared across multiple features.
- Import from another feature only through its public `index.ts` barrel, not deep internal paths.
- **No raw HTML UI tags**: Never use raw HTML elements (`<button>`, `<input>`, `<textarea>`, `<select>`, `<label>`, `<table>`, `<dialog>`, `<hr>`, etc.) directly in product UI. Always use the matching **shadcn/ui** component from `components/ui/`; if a required component is not yet available, install it first with `bunx shadcn@latest add <component>` inside `apps/web/`.
- **Styling & conditional classes**: Use **Tailwind CSS** for styling (avoid ad-hoc inline styles or custom CSS files beyond global theme tokens). Use **`clsx`** (or `cn` from `@/lib/utils`) for all conditional and composed class names rather than manual string/template concatenation.
- **Animations**: Use **Motion** (`motion/react`) for smooth, polished, production-grade transitions and micro-interactions, while respecting reduced-motion preferences.
- **State & validation**: Use **Zustand** for all client/UI/editor stores, **TanStack Query** for server state, and **Zod** at form/API boundaries.
- **UI/UX Project Skills (`uipro`)**: When designing, building, styling, or reviewing UI in `apps/web/`, read and follow the local UI/UX Pro Max project skills (`ui-ux-pro-max`, `ui-styling`, `design`, `design-system`, `brand`, `banner-design`, `slides`) under the assistant's local skills directory (`.agents/skills/`, `.gemini/skills/`, `.opencode/skills/`, or `.claude/skills/`). Because these generated skill folders are gitignored, they will be absent after a fresh clone: **always check if the local skills directory exists first, and if it is missing, alert the developer to run `uipro init` in the repository root to initialize the UI/UX skills before proceeding with UI work.**

### Backend (`apps/api/`)

```text
apps/api/
├── migrations/               # SQLx forward SQL migrations
└── src/
    ├── main.rs               # Thin entrypoint: load config, init tracing/pools, serve router
    ├── lib.rs                # Router assembly and shared app bootstrap for integration tests
    ├── config/               # Typed environment config loading and startup validation
    ├── constants/            # Shared backend constants (headers, TTLs, limits, defaults)
    ├── error/                # Unified `AppError` (`thiserror`) implementing Axum `IntoResponse`
    ├── state/                # Shared `AppState` (`PgPool`, Redis `ConnectionManager`, `reqwest::Client`, config)
    ├── middleware/           # Explicit CORS layer, auth extractors, request tracing, rate limiting
    ├── db/                   # Postgres pool, Redis connection manager, transaction helpers
    ├── routes/               # Top-level router wiring and health/readiness endpoints
    └── features/             # Domain feature modules (e.g., auth, resumes, jobs, llm_proxy, billing)
        └── <feature>/
            ├── mod.rs        # Feature exports and router registration
            ├── routes.rs     # Feature Axum route definitions
            ├── handler.rs    # Thin HTTP handlers (extract, validate, delegate, respond)
            ├── service.rs    # Business logic, orchestration, authorization checks
            ├── repository.rs # SQLx queries and Redis operations (all persistence lives here)
            ├── dto.rs        # Serde request/response DTOs and `validator` derives
            └── model.rs      # Domain entities and DB row structs (UUIDv7, `chrono` timestamps)
```

Backend rules:
- Enforce strict layering: `handler` -> `service` -> `repository`. Keep SQL/Redis calls inside `repository.rs` and HTTP concerns inside `handler.rs`.
- Never combine `CorsLayer::allow_credentials(true)` with `Any` for origins, methods, or headers; always specify explicit allow-lists from config.
- Use UUIDv7 (`uuid` `v7`) for PostgreSQL primary keys and `reqwest` with `rustls-tls` (`default-features = false`) for portable Docker builds.
- Never log secrets, session tokens, or BYOK LLM API keys.

## Modularity & Naming Conventions

- Prefer small, predictable, single-responsibility files (aim for under ~250 lines; split cleanly when a file handles more than one concern).
- `apps/web/`: `kebab-case` for files and directories, `PascalCase` for components/types, `SCREAMING_SNAKE_CASE` for exported constants.
- `apps/api/`: `snake_case` for modules/files/functions, `PascalCase` for types/enums/traits, `SCREAMING_SNAKE_CASE` for constants.

## Development & Verification Commands

Run commands from the repository root via `Makefile`:

- `make help` — list all targets
- `make install` — install frontend dependencies with Bun
- `make hooks` — enable `.githooks/pre-commit` (`core.hooksPath=.githooks`)
- `make dev-web` / `make dev-api` — run frontend or backend locally
- `make precommit` — run the full verification suite (`test`, `fmt-check`, `clippy`, `build`, `lint`, `check`)

Always run `make precommit` before committing and follow [COMMIT_RULES.md](./COMMIT_RULES.md).
