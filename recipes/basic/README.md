# Basic recipe

Creates one named Kind cluster with one control-plane node and one worker. No host port mappings or controller.

The annotated [main.tofu](main.tofu) contains versions, providers, module calls, and outputs. Copy the whole recipe directory; no other OpenTofu configuration file is needed.

```bash
mkdir -p "$HOME/.kube"
tofu init -backend=false -lockfile=readonly
tofu validate
tofu plan
# Apply only after reviewing and approving:
tofu apply
```

`tofu apply` creates local Docker resources; `tofu destroy` removes them. This recipe does not start cloud-provider-kind, though an existing daemon-wide controller can watch the cluster. Use the `cluster_context` and `kubeconfig_path` outputs for kubectl.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-basic` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |

Set overrides with `TF_VAR_cluster_name=dev`, `-var`, or a private `terraform.tfvars`.
