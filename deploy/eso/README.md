# courier secrets through External Secrets (prepared, not cut over)

These manifests describe the target state for courier's secrets. They are not
synced yet: the live `deploy/kustomization.yaml` still reads
`deploy/secret.yaml` through KSOPS, and that file stays in place.

`secretstore.yaml` is a namespaced Infisical SecretStore for `courier`. It uses
the same Kubernetes Auth machine identity pattern as
`identity/deploy/secretstore.yaml`: the `identityId` is read from the
`infisical-diagnostics-auth` Secret in this namespace (see
`identity/deploy/infisical-diagnostics-auth.yaml`), and the store is scoped to
`ops` / `prod` at `/`. The host and the key names are identifiers, not
credentials.

`externalsecret.yaml` materialises `courier-secrets` — the name
`chart/values.yaml` already gives the Deployment and the migration Job — with
one explicit `data` entry per key. The `secretKey` and `remoteRef.key` names are
exactly the keys in `deploy/secret.yaml`; no value is committed here.

## Founder step, before the kustomization cutover

Seed every key named in `externalsecret.yaml` in Infisical project `ops`,
environment `prod`, path `/` **before** changing `deploy/kustomization.yaml` to
include `deploy/eso/`. The ExternalSecret only creates the target Secret once
those keys exist remotely; cutting over first would leave the Deployment with
no `courier-secrets` and take prod down for a secret that was never lost, only
not yet written. Keep `deploy/secret.yaml` and the KSOPS generator until the
Infisical-backed Secret has been observed in the cluster with all keys present.
