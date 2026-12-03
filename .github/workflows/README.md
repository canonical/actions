# Reusable snap workflows

The reusable workflows build one or more architectures or close one snap channel per call.
Callers own their event triggers, permissions, concurrency and any dependencies between jobs.
Other repositories can call them using `canonical/actions/.github/workflows/reusable-snap.yml@<ref>` and
`canonical/actions/.github/workflows/reusable-close-snap.yml@<ref>`.
Pin `<ref>` to a reviewed commit.

## Building

`reusable-snap.yml` accepts `architectures` as a JSON array of `amd64`, `armhf`, `arm64`, `i386`, `ppc64el`, `riscv64` or `s390x`,
for example `'["amd64","arm64"]'`.
For single-architecture callers, `architecture` remains available and defaults to `amd64`.
It selects `ubuntu-latest` for amd64 and riscv64, `ubuntu-26.04-arm` for arm64, and [`self-hosted`, architecture, `medium`], otherwise.
Set `runner` to override this selection, for example to use `ubuntu-latest` for a Launchpad remote build.
Remote builds require the optional `launchpad-credentials` secret and explicit `launchpad-accept-public-upload: true`.

The caller can configure `timeout-minutes` (default 90), `repository`, `ref`, `checkout-lfs`, `fetch-depth` (default 0), `snapcraft-channel`,
`snap-review`, `snap-review-opts`, `publish`, `publish-channel` and `upload-artifact`.
The `snapcraft-token` secret is required when publishing.
Publishing is enabled by default, but it occurs only for pull requests from the caller repository.
The default publish channel is `edge/pr-<number>`.
The caller must grant `contents: read`.
Explicitly map the secrets in each caller; secrets are not passed automatically.

The optional `prepare` input contains Bash commands executed after checkout and before building.
It receives `SNAP_ARCHITECTURE`.
Tests belong in dependent caller jobs, not in this build workflow.

The common `channel` output is the channel requested for publication. Per-architecture outputs include `<arch>-artifact-name`,
`<arch>-revision`, `<arch>-runner` (JSON-encoded and empty for remote builds), and `<arch>-result`.
By default, the built snap is uploaded as an artifact unless publishing succeeds. Set `upload-artifact: true` to always upload or
`upload-artifact: false` to never upload. Each architecture's outputs remain distinct when the reusable workflow runs its internal matrix.

## Closing

`reusable-close-snap.yml` accepts `channel` (defaults to `edge/pr-<number>`), `name` (defaults to the caller repository name),
`snapcraft-channel` and the `snapcraft-token` secret.
Like the original close workflows, errors are ignored by default; set `continue-on-error: false` to make them fail the job.
Call it with a matrix of names and channels to close multiple snaps.
