# github

`github` is a bash project. This file is the entry point for AI agents and humans working in the repo. Read it before changing anything.

## Commands

- Setup: `mise install && mise run setup`.
- Gate: `make check` runs format, build, lint, tests, skills and docs checks, in that order. Run it before finishing. Do not reformat unrelated files.
- Single test: see the stack section of the README; never run the whole suite when one test is enough.
- Portability: `bash scripts/check-portability.sh`; add `--strict` to fail on warnings.

## Rules

- Keep the diff scoped. Never touch generated files, lockfiles or unrelated formatting.
- Use Conventional Commits and one logical change per PR.
- Update `README.md`, `docs/` and the affected skill when behavior changes.
- Pin new tools in `mise.toml` or the stack lockfile; never depend on the host.
- Never commit secrets. Use `.env.example` for defaults and sops/age for shared secrets.
- Scripts must run on Arch Linux and macOS: LF endings, case-safe paths, no GNU-only flags.
- Skills live in `.agents/skills/` and are pinned in `skills-lock.json`. Do not copy them by hand.
- CI runs the same gate as `make check`. Do not bypass hooks or force-push shared branches.

## Layout

- `.github/` workflows, issue and PR templates, CODEOWNERS.
- `.agents/skills/` repo-owned skills, pinned by `skills-lock.json`.
- `scripts/` repository scripts, including the portability check.
- `docs/` design notes and runbooks.

## When in doubt

Prefer the smaller change, keep the gate green, and leave a note in the PR instead of guessing.
