# Read-only host configuration

Mounts the included `config/` directory into every node at `/etc/example-config` with `read_only = true`. OpenTofu resolves the host path from the recipe directory.

The annotated [main.tofu](main.tofu) contains versions, providers, module calls, and outputs. Copy the whole directory and keep `config/` with `main.tofu`.

Use the same local Docker daemon as Kind. The directory must exist on the Docker host. Do not put credentials in this sample. Pods need their own volume configuration; node mounts do not mount files into application pods automatically.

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
CLUSTER_NAME=$(tofu output -raw cluster_name)
docker exec "${CLUSTER_NAME}-control-plane" cat /etc/example-config/message.txt
kube get nodes
```

Expect the message from `config/message.txt`. The mount is read-only; do not replace it with a sensitive host directory.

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
| `cluster_name` | `example-host-mounts` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |
| `host_config_path` | `null` | Read-only host directory; null uses the recipe's `config/` relative to `path.module` |

Set overrides with `TF_VAR_*`, `-var`, or a private `terraform.tfvars`. Keep the recipe's `config/` when copying it.
