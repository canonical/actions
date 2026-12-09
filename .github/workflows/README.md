# Reusable snap workflows

The reusable workflows build an architecture array or close one snap channel per call.
Callers own their event triggers, permissions, concurrency and any dependencies between jobs.
Other repositories can call them using `canonical/actions/.github/workflows/build-snap.yml@<ref>` and
`canonical/actions/.github/workflows/close-snap.yml@<ref>`.
Pin `<ref>` to a reviewed commit.

## Building

`build-snap.yml` accepts `architectures` as a JSON array and defaults to `'["amd64","arm64"]'`.
Omitting the input or passing an empty string uses that default.
It selects `ubuntu-26.04-arm` for arm64, [`self-hosted`, architecture, `medium`] for s390x and ppc64el, and `ubuntu-latest` otherwise.
The build action uses remote builds when the selected runner does not match the requested architecture.
Set `runner` to override this selection.
Remote builds require the optional `launchpad-credentials` secret and explicit `launchpad-accept-public-upload: true`.

The caller can configure `fail-fast` (default false), `timeout-minutes` (default 90), `repository`, `ref`, `checkout-lfs`, `fetch-depth`
(default 0), `snapcraft-channel`, `snap-review`, `snap-review-opts`, `publish`, `publish-channel` and `upload-artifact`.
The `snapcraft-token` secret is required when publishing.
Publishing is enabled by default only for pull requests from the same repository. Set `publish: true` to publish on other trusted events;
publishing from pull requests from forks is always skipped.
The default publish channel is `edge/pr-<number>` on pull requests and `edge/ci-<run_number>` otherwise.
The caller must grant `contents: read`.
Explicitly map the secrets in each caller; secrets are not passed automatically.

The optional `prepare` input contains Bash commands executed after checkout and before building.
It receives `SNAP_ARCHITECTURE`.
Tests belong in dependent caller jobs, not in this build workflow.

The common `channel` output is the selected channel for the strategy. Per-architecture outputs include `<arch>-artifact-name`,
`<arch>-revision`, `<arch>-runner` (JSON-encoded and empty for remote builds), and `<arch>-result`.
The `result`, `successful-result`, and `native-result` outputs are JSON arrays for `strategy.matrix.include`.
`successful-result` contains only successful builds; `native-result` contains builds with a native runner, including failed builds.
Each entry has `architecture`, `artifact-name`, `revision`, `runner`, `result`, and `channel` fields. `runner` is a string or an array
of labels for native builds, and an empty string for remote builds. The arrays include only architectures with recorded results;
builds cancelled before recording their outputs and architectures without a corresponding per-architecture workflow output are omitted.
Downstream jobs can use `include: ${{ fromJSON(needs.build.outputs.successful-result) }}` and access fields such as
`${{ matrix.architecture }}` and `${{ matrix.artifact-name }}`. Guard against an empty array before starting a matrix job.
Use `always()` in downstream job conditions to inspect results when a build fails.
By default, the built snap is uploaded as an artifact unless publishing succeeds. Set `upload-artifact: true` to always upload or
`upload-artifact: false` to never upload. Each architecture's outputs remain distinct when the reusable workflow runs its internal matrix.

## Closing

`close-snap.yml` accepts `channel` (defaults to `edge/pr-<number>`), `name` (defaults to the caller repository name),
and the `snapcraft-token` secret. Snapcraft is installed from the stable channel.
Like the original close workflows, errors are ignored by default; set `continue-on-error: false` to make them fail the job.
Call it with a matrix of names and channels to close multiple snaps.
