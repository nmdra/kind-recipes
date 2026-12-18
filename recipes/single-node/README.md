# Small single-node cluster

Creates one control-plane node and no workers. Kind normally permits workloads on the control-plane node in this topology. Use it for small development experiments, not availability testing.

The annotated [main.tofu](main.tofu) contains versions, providers, module calls, and outputs. Copy the whole directory; no other OpenTofu configuration file is needed.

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
```

Expect one Ready control-plane node. Workload resource requirements still apply.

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
| `cluster_name` | `example-single-node` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |

Set overrides with `TF_VAR_*`, `-var`, or private `terraform.tfvars`.
