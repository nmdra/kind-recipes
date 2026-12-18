# Local images recipe

Creates one Kind cluster and loads `local_images` into all nodes. Build or pull each image into local Docker first. The default is the placeholder `example/app:dev`; replace it with an image you own. Rebuilding the same tag requires replacing the matching `kind_load.local_images` instance.

The annotated [main.tofu](main.tofu) contains versions, providers, inputs, module calls, and outputs. Copy the whole directory; no other OpenTofu configuration file is needed.

```bash
tofu init -backend=false -lockfile=readonly
tofu validate
tofu plan
# Apply only after reviewing and approving:
tofu apply
```

`tofu apply` creates local Docker resources; `tofu destroy` removes them. This recipe does not start cloud-provider-kind, though an existing daemon-wide controller can watch the cluster.

For your own image, set `local_images` in private `terraform.tfvars`:

```hcl
local_images = ["my-app:dev"]
```

Use the `cluster_context` and `kubeconfig_path` outputs for kubectl.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-local-images` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |
| `local_images` | `["example/app:dev"]` | Tagged images present in local Docker |

Set overrides with `TF_VAR_*`, `-var`, or private `terraform.tfvars`. Use a new tag for each rebuild.
