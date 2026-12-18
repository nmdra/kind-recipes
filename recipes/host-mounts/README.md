# Read-only host configuration

This recipe mounts the included `config/` directory into every node at `/etc/example-config`, with `read_only = true`. OpenTofu resolves the host path from this recipe directory.

The annotated [main.tofu](main.tofu) contains the versions, providers, module calls, and outputs. Copy the whole recipe directory; no other OpenTofu configuration file is required. Keep the included `config/` directory with `main.tofu`.

Use the same local Docker daemon as Kind. The directory must exist on the Docker host. Do not put credentials in this sample directory. A node mount does not automatically mount the files into application pods. Pods need their own volume configuration.

## Create

Run these commands from `recipes/host-mounts`. See the [recipe index](../README.md) for provider versions, prerequisites, and safety limits. Use fresh state. Create the kubeconfig parent directory:

```bash
mkdir -p "$HOME/.kube"
# Download the Git module and providers without creating a cluster.
tofu init -backend=false -lockfile=readonly
# Check the single-file OpenTofu configuration.
tofu validate
# Review the planned changes before applying.
tofu plan
# Only after reviewing and approving the plan:
tofu apply
```

This creates local Docker infrastructure. This recipe does not start cloud-provider-kind. An existing daemon-wide controller can still watch this cluster. Changes to node configuration can replace the cluster and delete workloads and node-local data.

## Verify

Select the cluster through its outputs, not the active context:

```bash
# Read the target from this recipe's state, not the active kubectl context.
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

Expect the message from config/message.txt. The fixture is harmless. The mount is read-only. Do not replace it with a sensitive host directory.

## Clean up

Back up anything you need. Then review destruction from this directory:

```bash
# Review destruction before you approve it.
tofu plan -destroy
# Only after approval:
tofu destroy
```

This destroys only resources that this recipe's state owns. Kubeconfig files and OpenTofu state can contain credentials. Keep them private and outside Git. The module has no custom context-switching provisioners. However, the provider can modify its dedicated kubeconfig.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-host-mounts` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |
| `host_config_path` | `null` | Host directory mounted read-only; null uses the recipe's `config/` directory relative to `path.module` |

Set overrides with `TF_VAR_*`, `-var`, or a private `terraform.tfvars`. Keep the recipe's `config/` directory when copying it.
