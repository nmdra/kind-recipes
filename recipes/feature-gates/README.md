# Feature gates and API runtime configuration

Creates a Kind cluster with the Kubernetes 1.37 scheduling profile: `GenericWorkload=true` and `scheduling.k8s.io/v1beta1=true`. Feature gates use booleans; runtime configuration uses strings. Both maps apply directly without enable flags.

The annotated [main.tofu](main.tofu) contains versions, providers, module calls, and outputs. Copy the whole directory; no other OpenTofu configuration file is needed.

This profile assumes the default node image. Check gate names and served APIs before using another Kubernetes version. Enabling an API does not prove scheduling behavior.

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
kube get --raw /apis/scheduling.k8s.io/v1beta1
kube api-resources --api-group=scheduling.k8s.io
```

Discovery should list scheduling resources including workloads and podgroups. This checks discovery, not workload scheduling.

## Clean up

```bash
tofu plan -destroy
# Only after approval:
tofu destroy
```

Destroy removes only resources owned by this state. Keep state and kubeconfig private; the provider can still modify the dedicated kubeconfig.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-feature-gates` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |

The profile maps are defined in `main.tofu`. Copy the directory and edit them for a different version-specific profile.
