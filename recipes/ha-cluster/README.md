# Development HA topology

Creates three control-plane nodes and two workers. All five nodes share one Docker host; allow substantially more Docker CPU, memory, and disk than `basic`.

The annotated [main.tofu](main.tofu) contains versions, providers, module calls, and outputs. Copy the whole directory; no other OpenTofu configuration file is needed.

This topology is for development. It provides no production availability or protection from Docker-host failure.

## Create

```bash
mkdir -p "$HOME/.kube"
tofu init -backend=false -lockfile=readonly
tofu validate
tofu plan
# Apply only after reviewing and approving:
tofu apply
```

This creates local Docker resources. It does not start cloud-provider-kind, though an existing daemon-wide controller can watch the cluster. Node configuration changes can replace the cluster.

## Verify

```bash
KUBECONFIG_PATH=$(tofu output -raw kubeconfig_path) &&
CLUSTER_CONTEXT=$(tofu output -raw cluster_context)
kube() {
  kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" \
    --request-timeout=15s "$@"
}
kube get nodes -o wide
kube get nodes -l node-role.kubernetes.io/control-plane
```

Expect five Ready nodes, three of them control-plane. Readiness does not prove failover.

## Clean up

```bash
tofu plan -destroy
# Only after approval:
tofu destroy
```

Destroy removes only resources owned by this state. Keep state and kubeconfig private.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-ha-cluster` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |

Set overrides with `TF_VAR_*`, `-var`, or a private `terraform.tfvars`.
