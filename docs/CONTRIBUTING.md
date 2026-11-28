# Developing & Contributing to Kanrole

This guide covers local setup, daily development commands, codebase structure, and verification expectations for contributing to Kanrole.

## Tooling Rules

- **Frontend (`apps/web/`)**: Strictly use **Bun** (`bun`, `bunx` / `bun x`) for installing dependencies, running scripts, and executing tests. Do not use `npm`, `npx`, `pnpm`, or `yarn`, and do not commit their lockfiles. Keep `apps/web/bun.lock` tracked.
- **Backend (`apps/api/`)**: Use **Cargo** (`cargo`). Keep `apps/api/Cargo.lock` tracked (binary application) and commit `apps/api/.sqlx/` when using SQLx offline query verification.

## First-Time Local Setup

Run commands from the repository root:

1. **Install frontend dependencies**:
   ```sh
   make install
   ```
2. **Enable checked-in git hooks** (runs `make precommit` before each commit):
   ```sh
   make hooks
   ```
3. **Create local environment files** from the templates:
   ```sh
   cp apps/api/.env.example apps/api/.env
   cp apps/web/.env.example apps/web/.env.local
   ```
   Fill in local database, Redis, and secret values as needed. Never commit real `.env` files.

## Running Locally

Start each service in its own terminal from the repo root:

```sh
make dev-api   # Rust Axum API (cargo run)
make dev-web   # Next.js web app (bun run dev)
```

Run `make help` to see all available targets in the root [Makefile](../Makefile), including dependency helpers (`make add-web`, `make add-web-dev`, `make add-api`).

## Project Structure & Code Conventions

Keep modules feature-based, predictable, and small (prefer single-responsibility files under ~250 lines). Full directory trees and rules live in [AGENTS.md](../AGENTS.md).

- **Frontend (`apps/web/`)**:
  - Keep `app/**/page.tsx` routes thin; place product code in `features/<feature>/` (`api/`, `components/`, `constants/`, `hooks/`, `schemas/`, `stores/`, `types/`, `utils/`, `index.ts`).
  - Only move code to top-level `components/`, `hooks/`, `constants/`, or `lib/` when shared across multiple features.
  - Import across features via each feature's `index.ts` barrel only.
  - Use `kebab-case` for files/directories, `PascalCase` for components/types, and `SCREAMING_SNAKE_CASE` for exported constants.
  - Follow `apps/web/AGENTS.md` for Next.js 16 guidance.

- **Backend (`apps/api/`)**:
  - Organize domain code under `src/features/<feature>/` with strict layering: `handler` -> `service` -> `repository` (plus `routes.rs`, `dto.rs`, `model.rs`, `mod.rs`).
  - Keep SQLx/Redis queries inside `repository.rs` and HTTP extraction/response logic inside `handler.rs`.
  - Never add Typst or PDF crates to `apps/api/Cargo.toml` — resume compilation runs client-side in WASM.
  - Never log secrets, session tokens, or BYOK API keys.

## Testing & Verification

Before opening a pull request or committing changes, run the full check suite:

```sh
make precommit
```

This runs:
1. `make test` (`bun test --pass-with-no-tests` in `apps/web/`, `cargo test` in `apps/api/`)
2. `make fmt-check` (`cargo fmt --check`)
3. `make clippy` (`cargo clippy --all-targets -- -D warnings`)
4. `make build` (`bun run build` in `apps/web/`)
5. `make lint` (`bun run lint` in `apps/web/`)
6. `make check` (`bun run typecheck` in `apps/web/`, `cargo check --all-targets` in `apps/api/`)

## Commit & Pull Request Guidelines

- **Branching & PR target**: Contributors are welcome to work on feature or fix branches created from `dev`. Open all pull requests targeting the **`dev`** branch (not `main`) — `dev` is where contributions are merged.
- Follow [COMMIT_RULES.md](../COMMIT_RULES.md) for commit message formatting and diff review.
- Keep commits and PRs focused on a single feature or fix.
- Add automated tests for new behavior and nontrivial bug fixes.
- Update [docs/README.md](./README.md) or this guide whenever setup steps, architecture boundaries, or workflows change.
