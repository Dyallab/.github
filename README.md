# .github

Shared plumbing for Dyallab repositories: reusable workflows every repo calls instead of duplicating job logic.

## Reusables

| Workflow | Purpose |
| --- | --- |
| `.github/workflows/reusable-gate.yml` | PR gate: portability strict plus `make check` on ubuntu and macOS. |
| `.github/workflows/reusable-release.yml` | release-please flow. |
| `.github/workflows/reusable-notify-discord.yml` | Discord status post via webhook, no third-party action. |
| `.github/workflows/reusable-docker.yml` | Multi-arch (`linux/amd64`, `linux/arm64`) build and push to GHCR. |

## Pin policy

Callers pin the reusable **by commit SHA with a version comment**:

```yaml
uses: Dyallab/.github/.github/workflows/reusable-gate.yml@<sha> # v1.0.0
```

Upgrading means bumping the SHA and the comment in one PR, supervised by dependabot. Tags (`v1`, `v1.0.0`) exist for humans; automation must not float on them.

Inside the reusables, every third-party action is likewise pinned by SHA with its version in a comment. The Discord notifier uses plain `curl` so it needs no pin at all.
