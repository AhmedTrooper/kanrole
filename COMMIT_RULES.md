# Commit Rules

Applies to every commit in this repo, whoever makes it (human or agent).

This file is the source of truth for commit requirements. `AGENTS.md` links
here. Root `Makefile` targets validate the Next.js web frontend in `apps/web/`
and the Rust Axum API in `apps/api/`.

## Implementation quality

- Complete the feature or fix; do not hide known failures or leave unfinished work
  behind a TODO without the user's agreement.
- Add meaningful automated coverage for new behavior and nontrivial bug fixes.
- Strictly use Bun (`bun`) for JavaScript/TypeScript dependencies, tooling, and
  scripts. Never use `npm`, `npx`, `pnpm`, or `yarn`. Use Cargo (`cargo`) for Rust.
- Update `README.md` with relevant feature or development-workflow changes before
  committing. Describe Kanrole as a real application.

## Commit message

- The headline is a single line. Extra info goes in the body, never in the headline.
- Write it like a human: say what changed and why. No AI-ness — no emoji spam, no marketing words, no "various improvements", no summary-of-nothing.
- Never append `Co-authored-by: ...` or any "generated with ..." trailer.
- Body is optional. If used, one blank line after the headline.

Good:

```
preserve unsaved resume edits when switching templates

keep the active draft in the store before applying the selected template
```

Bad:

```
feat(core): ✨ enhance repo structure using best practices 🚀 (AI-assisted)

Co-authored-by: SomeAgent <noreply@agents.example>
```

## Pre-commit rule

Before anything else, inspect the real changes — `git status` alone is not enough:

```sh
git status
git diff            # unstaged content
git diff --staged   # what will actually be committed
```

Read the diff content, not just the file names. The commit message, what gets staged, and whether it should be split into several commits are decided from what the diff actually does.

Then run:

```sh
make precommit
```

`make precommit` runs these phases in order, with all tests passing before formatting,
linting, build, and compilation checks:

| Phase | Target | Commands / coverage |
| --- | --- | --- |
| 1 | `make test` | `bun test --pass-with-no-tests` in `apps/web/`; `cargo test` for `apps/api/` |
| 2 | `make fmt-check` | `cargo fmt --check` for `apps/api/` |
| 3 | `make clippy` | `cargo clippy --all-targets -- -D warnings` for `apps/api/` |
| 4 | `make build` | `bun run build` in `apps/web/` (`next build`) |
| 5 | `make lint` | `bun run lint` in `apps/web/` (`eslint`) |
| 6 | `make check` | `bun run typecheck` (`tsc --noEmit`) in `apps/web/`; `cargo check --all-targets` for `apps/api/` |

Individual test targets are `make test-web` and `make test-api`. The `Makefile`
is the executable definition of these commands; keep this table aligned when its
targets change.

If a phase fails, fix the problem and rerun `make precommit` before committing.
Resolve missing system dependencies rather than skipping the affected package.
Never knowingly commit failing checks. `--no-verify` is for emergencies only, and
the fix must follow immediately.

The checked-in `.githooks/pre-commit` hook calls `make precommit` automatically.
Enable it once per clone with `make hooks`, which sets `core.hooksPath` to `.githooks`.

## When to commit

Commit after a feature or fix is complete and the pre-commit rule passes, unless
the user explicitly asks not to commit yet. Keep each commit focused on one
feature or fix; split unrelated changes into separate commits.
