# reel-vex Helm chart

Runs your own [reel-vex](https://github.com/getreeldev/reel-vex), the open-source VEX hub: every Linux vendor's VEX statements, served over one HTTP API. The chart installs the hub and a PostgreSQL database.

You may not need it. The public hub at [`vex.getreel.dev`](https://vex.getreel.dev/v1/stats) is free and needs no sign-up.

## Install

```bash
helm install reel-vex oci://docker.io/getreel/vex-helm -n reel-vex --create-namespace \
  --set adminToken="$(openssl rand -hex 32)" \
  --set postgres.password="$(openssl rand -hex 32)"
```

This asks for **600 GB of storage and 8 GB of memory**. Keep reading before you run it on a small cluster.

The first ingest starts at once and can take hours. Answers are incomplete until it ends:

```bash
kubectl -n reel-vex logs -f deployment/reel-vex
kubectl -n reel-vex port-forward service/reel-vex 8080:80
curl http://localhost:8080/v1/stats
```

## Pick a size

Ubuntu's OpenVEX feed is about 90% of the database. Leave it out and the rest fits on a much smaller volume. Ubuntu fixes still come from the Ubuntu OVAL feeds; you lose Canonical's `not_affected` and `under_investigation` statements.

These are starting points, with headroom for ingests:

| | Every feed (default) | Without Ubuntu OpenVEX |
|---|---|---|
| Storage | 600 GB | 100 GB |
| Database memory limit | 16 GB (8 GB requested) | 4 GB (2 GB requested) |

The smaller one, as a values file:

```yaml
feeds:
  disabled: [ubuntu-vex]
postgres:
  storage:
    size: 100Gi
  settings:
    shared_buffers: 1GB
    effective_cache_size: 3GB
    maintenance_work_mem: 512MB
  resources:
    requests:
      cpu: 500m
      memory: 2Gi
    limits:
      memory: 4Gi
```

- **Choose before the first install.** Leaving a feed out later stops updating it, but its statements stay in the database.
- **Leave room to grow.** Vendors add statements every day, and Kubernetes does not let `helm upgrade` change `postgres.storage.size`. To grow it, edit the volume claim `data-reel-vex-postgres-0`, if your StorageClass allows expansion.
- **Use SSD or NVMe storage.** The first ingest writes hundreds of millions of rows.

## Requirements

- Kubernetes 1.25 or later, Helm 3.8 or later.
- An `amd64` node for the hub. Its image has no ARM build yet.
- Outbound HTTPS to the vendor feeds. Behind a proxy, set `HTTPS_PROXY` in `extraEnv`.

## Common changes

**Expose it.** The API has no login and no rate limit of its own, so put both in front of it if it leaves your network.

```yaml
ingress:
  enabled: true
  className: nginx
  host: vex.example.com
  annotations:
    nginx.ingress.kubernetes.io/proxy-body-size: 10m   # SBOMs are larger than nginx's 1 MB
  tls:
    secretName: vex-example-com
```

**Use your own PostgreSQL 16.** Tune it like `postgres.settings` in [values.yaml](./values.yaml).

```yaml
postgres:
  enabled: false
database:
  existingSecret: my-database   # key "url": postgres://user:password@host:5432/vex?sslmode=require
```

**Keep secrets out of your values.** `existingAdminSecret`, `postgres.existingSecret` and `database.existingSecret` name Secrets you create. After changing one, restart the deployment.

**Several replicas.** One database takes one ingest at a time. Keep this release as the one that ingests, and add a second release with `ingest.enabled=false`, `postgres.enabled=false`, `replicaCount` as you like and `database` pointing at the first one's PostgreSQL.

**Start an ingest now.**

```bash
TOKEN=$(kubectl -n reel-vex get secret reel-vex -o jsonpath='{.data.admin-token}' | base64 -d)
curl -X POST http://localhost:8080/v1/ingest -H "Authorization: Bearer $TOKEN"
```

## Values

| Value | What it is | Default |
|---|---|---|
| `adminToken` / `existingAdminSecret` | Token for `POST /v1/ingest`. One is required | |
| `feeds.disabled` | Feed ids to leave out, from [files/config.yaml](./files/config.yaml) | `[]` |
| `config` | A whole `config.yaml` of your own instead | `""` |
| `ingest.interval` | Time between ingests | `4h` |
| `extraArgs` | Any other [reel-vex flag](https://github.com/getreeldev/reel-vex#flags) | `[]` |
| `postgres.password` / `postgres.existingSecret` | Password of the bundled database. One is required | |
| `postgres.storage.size`, `.className` | Its volume | `600Gi`, cluster default |
| `postgres.settings`, `postgres.resources` | Its tuning, for 16 GB of memory | see [values.yaml](./values.yaml) |
| `database.url` / `database.existingSecret` | Your own database, with `postgres.enabled=false` | |

[values.yaml](./values.yaml) has the rest.

## Upgrade

```bash
helm upgrade reel-vex oci://docker.io/getreel/vex-helm -n reel-vex --reset-then-reuse-values
```

**Don't run the install command again to upgrade.** It would make a new `postgres.password`, and the database keeps the first one. `--reset-then-reuse-values` needs Helm 3.14; on an older one, pass the values you installed with.

The chart has its own version. `appVersion` in [Chart.yaml](./Chart.yaml) is the reel-vex release it installs, so read the [reel-vex changelog](https://github.com/getreeldev/reel-vex/blob/main/CHANGELOG.md) for upgrade notes too. The hub is down for a moment while the new version starts.

## Uninstall

```bash
helm uninstall reel-vex -n reel-vex
```

The database's volume stays. Delete it with `kubectl -n reel-vex delete pvc data-reel-vex-postgres-0`.
