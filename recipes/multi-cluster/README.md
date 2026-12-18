# Multi-cluster recipe

Creates `dev` and `test` Kind clusters with module `for_each`. Each has a unique absolute kubeconfig path from `pathexpand` and empty host port mappings, so they do not compete for ingress ports. No controller is created.

The annotated [main.tofu](main.tofu) contains versions, providers, module calls, and outputs. Copy the whole directory; no other OpenTofu configuration file is needed.

```bash
tofu init -backend=false -lockfile=readonly
tofu validate
tofu plan
# Apply only after reviewing and approving:
tofu apply
```

`tofu apply` creates local Docker resources; `tofu destroy` removes them. The recipe pins module source `v0.2.0`; see [module sourcing](../README.md#module-sources).

Use the `clusters` output for contexts and kubeconfig paths. Each cluster has its own dedicated kubeconfig; the provider can still modify ambient kubeconfig files or the current context.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `clusters` | `dev = example-dev`, `test = example-test` | Map of key to `{ name = string, kubeconfig_path = optional(string) }`; null path derives `~/.kube/kind-<name>` |

Set overrides with `TF_VAR_*`, `-var`, or private `terraform.tfvars`. Use distinct names and kubeconfig paths for every entry. `recipe-status` is unavailable for this recipe because it exposes multiple clusters through `clusters`.
