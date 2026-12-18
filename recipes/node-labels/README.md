# Node labels through kubeadm

Creates one control-plane node and one worker with `example-profile=development`. The recipe supplies kubeadm v1beta4 InitConfiguration and JoinConfiguration patches, so both node roles get the label.

The annotated [main.tofu](main.tofu) contains versions, providers, module calls, and outputs. Copy the whole directory; no other OpenTofu configuration file is needed. Extra arguments use name/value lists, not the old map syntax.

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
kube get nodes -L example-profile
kube get nodes -l example-profile=development
```

Expect two Ready nodes with the label. Patches configure nodes at creation; they do not manage labels in place.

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
| `cluster_name` | `example-node-labels` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |

Set overrides with `TF_VAR_*`, `-var`, or private `terraform.tfvars`.
