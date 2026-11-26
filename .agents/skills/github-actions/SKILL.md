---
name: github-actions
description: Create, debug, and modify GitHub Actions workflows in Dyallab repos (pinned SHAs, thin callers to Dyallab/.github reusables, local runs with act, live monitoring with gh). Use when touching .github/workflows, debugging a failed CI run, or adding CI jobs.
author: Dyallab
---

# GitHub Actions (Dyallab)

Workflows in every repo follow the same contract: thin callers in
`.github/workflows/` over reusable workflows in `Dyallab/.github`,
third-party actions pinned by SHA, and the same gate as `make check`
(format, build, lint, tests, skills, docs).

## Conventions

- Callers stay thin: `pr.yml` and `release.yml` pin the reusable
  workflow by SHA and pass stack parameters. Do not inline job logic
  into callers.
- Pin every third-party action to a full commit SHA, never to a moving
  tag (`@v4`) or branch. Dependabot keeps the SHA comments fresh.
- Every PR workflow runs the repo gate (`make check` or the stack
  equivalent). Never add a workflow that bypasses hooks or the gate.
- Set an explicit `permissions:` block on every workflow and job that
  touches `GITHUB_TOKEN`. Default to `contents: read`.
- One logical change per PR; keep the diff scoped to the workflow or
  the code it covers, not both.

## Run locally before pushing

CI minutes are shared. Reproduce with `act` first:

```bash
act pull_request -j <job>   # single job only
gh run watch <run-id>       # follow a real run live
gh pr checks --watch        # follow all checks on the PR
```

Fetch the failed job log before changing code:

```bash
gh run view <run-id> --log-failed
```

Add temporary debug steps that print non-secret inputs and the
`github` context when a failure is not obvious from the log.
Remove them before merging.

## Debugging order

1. Read the failed job log (`--log-failed`), not the annotation summary.
2. Reproduce the failing job locally with `act -j <job>`.
3. Fix the smallest reproduction (one job, narrow trigger), then scale.
4. Re-run the gate the workflow runs (`make check`) before pushing.

## Gotchas

- Fork PRs: `pull_request` has no secrets on forks. `pull_request_target`
  does, but never check out or execute fork PR code inside it.
- Files do not persist between jobs: use `upload-artifact` /
  `download-artifact` for job-to-job data (coverage, dist files).
- Release workflows only run on the default branch. Test them with
  `workflow_dispatch` on a branch first when the reusable supports it.
- `act` does not emulate everything: required checks that need the
  GitHub API (PR comments, summaries) still need a real run.
