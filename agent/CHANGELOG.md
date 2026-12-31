# Changelog

All notable changes to the Reel Helm chart are documented here. CLI changes live in [`getreeldev/reel-cli`](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md); GitHub Action changes live in [`getreeldev/reel-action`](https://github.com/getreeldev/reel-action/blob/main/CHANGELOG.md).

The chart version tracks the reel CLI / agent image version (`vX.Y.Z` chart ⇄ `getreel/agent:vX.Y.Z`).

> Versions before 1.13.0 have been withdrawn and can no longer be downloaded. Their entries stay here for the record. Please use 1.13.0 or later.

## v1.13.1

The images move to v1.13.1; see the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md).

### Fixed

- **The text shown after installing the chart names commands that work.** Some of them did not exist.

## v1.13.0

A new chart address, fewer permissions, and a malware scanner that starts without waiting for downloads. The images move to v1.13.0; see the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md).

### Security

- **The agent asks only for the permissions it uses.** Its role is smaller, and read-only wherever it only reads.
- **The kubelet's certificate is checked.** If yours are self-signed, set `config.kubeletInsecureTLS=true` to keep using checkpoints.

### Fixed

- **Malware scanning is ready sooner.** ClamAV starts on the signatures it ships with, and updates run beside it. A slow download no longer restarts the pod.
- **A named licence Secret wins over a token.** Setting both used to stop the agent from starting.

### Changed

- **The chart moved to `oci://docker.io/getreel/agent-helm`.** `oci://docker.io/getreel/helm` is no longer used. To move an install, run `helm upgrade` on the same release with the new address and your values.

## v1.12.0

- **Image-tag pins bumped to v1.12.0** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`, and `getreel/clamav`. Picks up the CLI / agent release adding node-OS flavor detection with fleet telemetry and official Talos Linux support. See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md).
- **`values.yaml`: `initCriu.enabled` now defaults to `false` — checkpoint/restore is opt-in.** init-criu installs a patched CRIU binary onto the host and Kubernetes' `ContainerCheckpoint` feature is still beta, so it's off unless you ask for it. **To keep checkpoint, deploy with `--set initCriu.enabled=true`** on nodes with a writable host filesystem. Layer capture and live memory dump don't depend on CRIU and stay on by default.
- **Immutable-OS nodes (Talos, Bottlerocket, Flatcar) now run on stock values** — with checkpoint opt-in, no init-criu-on-a-read-only-host to work around, so no separate profile is needed. `reel status` reports checkpoint unavailable-with-reason on those nodes.

## v1.11.2

- **Image-tag pins bumped to v1.11.2** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`, and `getreel/clamav`. Picks up a CLI / agent release that fixes CBOM crypto-classification bugs (TLS 1.2/1.3, ECDSA, weak RSA, SSH key sizes) and hardens the CBOM scanner. See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md).
- **`templates/daemonset.yaml`: `init-clamav` now seeds the ClamAV DB from the sidecar image's baked baseline.** The `init-clamav` container switches from `busybox` to the `getreel/clamav` image (no extra pull — same image as the clamd sidecar) and copies the baked-in signature database into the node's DB dir when it's empty, so clamd always starts with signatures even if a runtime `freshclam` is rate-limited by ClamAV's CDN. Previously a throttled first-boot fetch left clamd signature-less and malware scans silently returned nothing. `getreel/clamav` grows ~115 MB compressed (baked DB, copied from the official `clamav/clamav` image at build); the DB hostPath and clamd sidecar are otherwise unchanged.

## v1.11.0

- **Image-tag pins bumped to v1.11.0** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`, and — new this release — `getreel/clamav`. Picks up the CLI / agent release adding linux/arm64 support end-to-end (multi-arch images, arm64 checkpoint/restore). See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md).
- **ClamAV sidecar switches to `getreel/clamav`** (was `clamav/clamav`, which is amd64-only across all tags): our multi-arch Alpine build, so malware scanning runs on arm64 nodes. The clamav tag is now release-pinned and bumped by the publish pipeline like the other `getreel/*` images (previously floated at `1.5`).
- **Multi-arch node support noted in README and values**: `linux/amd64` and `linux/arm64` nodes, including mixed-architecture clusters — Kubernetes pulls the right image per node from the manifest lists.
- **License copy refreshed** in README and values comments: 3-hour no-license grace wording (was "30-minute trial") with a pointer to the free 30-day trial license.

## v1.10.0

- **Image-tag pins bumped to v1.10.0** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. Picks up a CLI / agent release that repoints telemetry to a live endpoint (PostHog) with a privacy-vetted metering heartbeat, reframes the no-license grace period (3-hour in-memory grace; the real evaluation is a free 30-day issued license), and fixes checkpoint/layer/frame/memory uploads to S3. See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md).
- No chart template changes.

## v1.9.1

- **Image-tag pins bumped to v1.9.1** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. Picks up a CLI / agent release that hardens the agent API (the HTTP API now binds localhost by default) and fixes IPv6 rendering in volatile dumps. See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md).
- **`templates/clusterrole.yaml`: secrets RBAC narrowed to `get` only.** The agent fetches a user-referenced backup-credentials secret by name (or falls back to IRSA) — it no longer holds `list`/`watch` on secrets, so a compromised agent cannot enumerate cluster secrets. Self-service backup config (any namespace) is unaffected. ConfigMaps keep `get`/`list`/`watch`.
- **`templates/networkpolicy.yaml`: new opt-in default-deny-ingress NetworkPolicy** (`networkPolicy.enabled`, default `false`). The agent's forensic data path is node-local (`/host/proc`, hostPID, CRI socket), so it never needs inbound pod/cluster connectivity; when enabled, the policy denies all ingress and scopes egress to DNS + HTTPS (Kubernetes API, S3, vex-hub, telemetry), with `networkPolicy.extraEgress` for environment-specific ports. Defense-in-depth on top of the CLI's new localhost bind. A lint-time CI invariant asserts the secrets verb stays `get`-only and the policy denies ingress.

## v1.9.0

- **Image-tag pins bumped to v1.9.0** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. Picks up a CLI release that adds a standalone MCP server (`reel start mcp`) — used outside the cluster, on developer laptops. See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md) for what's new on the CLI side.
- **`templates/daemonset.yaml`: agent launch args `["server"]` → `["start", "server"]`.** The CLI renamed the long-running command from `reel server` to `reel start server` (no back-compat shim), so the agent container must invoke the new command or it crashloops on an unknown-command error. Required chart-side change paired with this release.

## v1.8.0

- **Image-tag pins bumped to v1.8.0** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. Picks up a CLI / agent release where the agent's HTTP API gains 12 new `POST /api/v1/{artifact}/upload` endpoints — the agent server now owns S3 talk for every artifact type. Remote callers (CLI in `--agent` mode, the in-pod scheduler, and the upcoming MCP gateway) POST to the agent and the agent handles credentials + S3. **Breaking for scheduler annotations using the `export` verb** — those now error; rewrite as `upload` with an S3 destination. See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md) for migration details. No chart-side template changes.

## v1.7.2

- **Image-tag pins bumped to v1.7.2** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. Picks up a CLI / agent release that **closes a tar symlink-escape vulnerability** in the image-extract path (reachable via scheduled `upload malware` / `upload cbom` against untrusted images — agent runs as root in pod, so host-file overwrite was in scope). Also extends the v1.7.1 pipe-keepalive shim to the remaining JSON/YAML exports (`inventory`, `malware`, `metadata`, `volatile`) and consolidates internal tar extraction to a single hardened implementation. **Upgrade is recommended for any cluster with scheduled malware/CBOM scans of third-party images.** See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md) for details. No chart-side template changes.

## v1.7.1

- **Image-tag pins bumped to v1.7.1** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. Picks up a CLI / agent release that adds a stdout pipe-keepalive shim — `reel export sbom|sarif|cbom ...` now survives downstream stdin-readiness timeouts on piped consumers (e.g. `| claude "..."`). See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md) for details. No chart-side template changes.

## v1.7.0

- **Image-tag pins bumped to v1.7.0** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. The agent and init-criu images carry the v1.7.0 CRIU detection overhaul — see the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md) for full details.

### Chart-side changes

- **Pod-shared `reel-init-state` emptyDir** (`templates/daemonset.yaml`). New emptyDir volume mounted rw in the init-criu container at `/reel-init` and ro in the agent container at the same path. init-criu writes a status marker (`source=reel|host|none`) that the agent reads to determine CRIU availability — no host filesystem access required from the agent container. Gated on `initCriu.enabled`: when disabled, no volume, no mount, no image pull.

- **`CRIU_ENABLED` env var removed from the agent's pod spec** (`templates/daemonset.yaml`). The agent no longer trusts this env var as a stand-in for CRIU presence; the marker file is the authoritative signal. Existing installs upgrading from v1.6.x will see the env var disappear from the agent container's environment.

### Migration

- Existing `helm upgrade --version 1.7.0` users will see a brief rolling restart of agent pods to pick up the new manifest. No values changes required for default behavior.
- Users who customized via `initCriu.enabled=false` will see `Checkpoint: ✓ (init-criu disabled in chart; CRIU presence not verified, checkpoint is best-effort)` in `reel status` instead of the previous `✗ Checkpoint`. Checkpoint commands now attempt and surface real runtime errors if no CRIU is on the host's PATH.
- Cleaning up reel's CRIU from a node: see the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md) for the `/uninstall.sh` invocation.

## v1.6.0

- **Image-tag pins bumped to v1.6.0** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. Picks up a CLI / agent release that adds (a) **VEX annotation in the scheduler** — `reel.io/schedule: "*/5 * * * * | upload sbom --scanners vuln,vex --s3-bucket evidence"` now ships vex-hub-annotated CycloneDX SBOMs to S3; (b) actionable runtime-detection errors and a `--socket` flag for non-default runtime socket paths; and (c) the **scheduler verb split** — `export` is local-only, `upload` is for S3. See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md) for migration details if any of your pods have `reel.io/schedule` annotations using `export X --s3-bucket Y`.
- **Namespace auto-create** (in-place chart patch, 2026-05-13). Adds `templates/namespace.yaml` so `helm install reel oci://docker.io/getreel/helm -n reel` works on a fresh cluster without `--create-namespace`. Gated on `namespace.create` (default `true`); set to `false` if a cluster admin pre-creates the namespace. The Namespace resource carries `helm.sh/resource-policy: keep` so `helm uninstall` doesn't delete it (which would take all forensic artifacts with it). Existing installs are unaffected — the existing namespace already has `helm uninstall` semantics from outside the chart.

## v1.5.3

- **Image-tag pins bumped to v1.5.3** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md) for what's in the corresponding agent release — in short, a release-pipeline fix so that `reel version` from inside the agent pod reports the chart's `appVersion` (e.g. `v1.5.3`) instead of the underlying RC suffix. No chart-side template changes.

## v1.5.2

- **Image-tag pins bumped to v1.5.2** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md) for what's in the corresponding agent release. No chart-side template changes — purely an agent version bump.

## v1.5.1

- **Image-tag pins bumped to v1.5.1** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. See the [CLI changelog](https://github.com/getreeldev/reel-cli/blob/main/CHANGELOG.md) for what's in the corresponding agent release.
- **Trivy binary now reaches the agent via the shared volume.** Renamed the `security-bins` volume to `trivy-bin` and mounted it at `/opt/trivy/bin` in both init-trivy and the agent container; updated the agent's `PATH` / `LD_LIBRARY_PATH` accordingly. Previously the shared volume was mounted at `/opt/security-tools/bin` while init-trivy wrote the binary to `/opt/trivy/bin` (the agent's expected location) — into its own filesystem layer, not the shared volume. The shared volume stayed empty and the agent re-downloaded Trivy on every cold start via its toolcache fallback.
- **ClamAV virus DB persists across pod restarts.** Added a `clamav-db` hostPath volume at `/var/tmp/reel/clamav` mounted at `/var/lib/clamav` in the clamd sidecar, plus an `init-clamav` busybox init container that `chmod 777`s the directory so clamd's runtime user can write to it. Without this, freshclam re-downloaded the full ClamAV DB (~110 MB) on every pod restart.

## v1.5.0

- **Image-tag pins bumped to v1.5.0** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy`. Picks up the CLI / agent VEX-support release (new `--scanners vex` flag on `reel export sbom`). No chart-side template changes — the agent simply gains the new CLI subcommand.

## v1.4.0

- **Image-tag pins bumped to v1.4.0** for `getreel/agent`, `getreel/init-criu`, `getreel/init-trivy` (catching up three minors of drift; the chart had been pinned to v1.0.1 while the agent images shipped through v1.4.0).
- **init-criu** at v1.4.0 carries CRIU v4.2 + the four MPTCP commits from the rebased `CRIU mptcp-upstream` branch — required to checkpoint Go 1.24+ services.
- **init-trivy** at v1.4.0 carries Trivy 0.70.0.
- **clamav image stays floating at `1.5`** (existing convention; resolves to the latest 1.5.x at pull time).
- **RC override pattern documented**: the release-rc.yml workflow in `reel` overrides `initCriu` / `initTrivy` image tags via `HELM_EXTRA_ARGS` during the agent-tests job so RC validation targets the just-built `:vX.Y.Z-rc.N` images, while end-user installs of the published chart at GA get the matching `:vX.Y.Z` images.

## v1.3.0 and earlier

Chart releases v1.0.0 through v1.3.0 tracked the corresponding reel agent image versions. Earlier history in the v0.6.x line predates the chart-version rename and is preserved in the git log.
