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

Outputs are prefixed by architecture (for example, `amd64-artifact-name`, `amd64-revision`, `amd64-channel`, `amd64-runner`,
`amd64-native-build`, and `amd64-result`). `runner` is JSON-encoded; use `fromJSON` when consuming it to recover the runner string or
self-hosted label array. `native-build` reports whether the runner matches the architecture, and `result` reports that matrix leg's job result.
By default, the built snap is uploaded as an artifact unless publishing succeeds. Set `upload-artifact: true` to always upload or
`upload-artifact: false` to never upload. Each architecture's outputs remain distinct when the reusable workflow runs its internal matrix.

## Closing

`reusable-close-snap.yml` accepts `channel` (defaults to `edge/pr-<number>`), `name` (defaults to the caller repository name),
`snapcraft-channel` and the `snapcraft-token` secret.
Like the original close workflows, errors are ignored by default; set `continue-on-error: false` to make them fail the job.
Call it with a matrix of names and channels to close multiple snaps.
