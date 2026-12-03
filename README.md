# .github

Shared plumbing for Dyallab repositories: reusable workflows every repo calls instead of duplicating job logic.

## Reusables

| Workflow | Purpose |
| --- | --- |
| `.github/workflows/gate.yml` | PR gate: portability strict plus `make check` on ubuntu-24.04 and macos-15, with a job summary. |
| `.github/workflows/release.yml` | release-please flow. |
| `.github/workflows/notify-discord.yml` | Discord status post via webhook, no third-party action. |
| `.github/workflows/docker.yml` | Multi-arch (`linux/amd64`, `linux/arm64`) build and push to GHCR. |
| `.github/workflows/reusable-sonar.yml` | SonarQube scan, quality gate, and PR summary with Community single-branch fallback. |
| `.github/workflows/reusable-skills-lock.yml` | Skills-lock drift gate: installed skills must match the pinned lockfile. |
| `.github/workflows/reusable-factory-ci.yml` | Factory readiness gate: `SECTION9.json`, trigger labels, issue template. |
| `.github/workflows/ops-check-pins.yml` | Maintenance: verifies third-party pins are on their latest majors (weekly, on workflow PRs, callable). |

## Pin policy

Callers pin the reusable **by commit SHA with a version comment**:

```yaml
uses: Dyallab/.github/.github/workflows/gate.yml@<sha> # v1.0.0
```

Upgrading means bumping the SHA and the comment in one PR, supervised by dependabot and the pin check. Tags (`v1`, `v1.0.0`) exist for humans; automation must not float on them.

Inside the reusables, every third-party action is likewise pinned by SHA with its version in a comment. The Discord notifier uses plain `curl` so it needs no pin at all.

## Caller snippets

```yaml
sonar:
  uses: Dyallab/.github/.github/workflows/reusable-sonar.yml@<sha> # vX.Y.Z
  secrets:
    sonar-token: ${{ secrets.SONAR_TOKEN }}
    github-token: ${{ secrets.GITHUB_TOKEN }}
```

```yaml
skills-lock:
  uses: Dyallab/.github/.github/workflows/reusable-skills-lock.yml@<sha> # vX.Y.Z
```

```yaml
factory-ready:
  uses: Dyallab/.github/.github/workflows/reusable-factory-ci.yml@<sha> # vX.Y.Z
  secrets:
    github-token: ${{ secrets.GITHUB_TOKEN }}
```

Callers set `contents: read` plus `pull-requests: write` (sonar),
`issues: read` (factory), and pass `GITHUB_TOKEN` explicitly: composite
steps never inherit it (#1711). Dependabot PRs get no secrets, so Sonar
jobs fail there by environment, not by code (#1334). Community Build
resolves to the single branch with an info line; Developer+ resolves to
the PR (#1712).
