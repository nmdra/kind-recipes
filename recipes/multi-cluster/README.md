# Multi Cluster recipe

This recipe creates dev and test Kind clusters with module `for_each`. Each cluster has a unique absolute kubeconfig path from `pathexpand`. Both use empty host port mappings. Thus, they do not compete for ingress ports. This recipe does not create a controller.

The annotated [main.tofu](main.tofu) contains the versions, providers, module calls, and outputs. Copy the whole recipe directory; no other OpenTofu configuration file is required.

Run commands from this directory:

```sh
# Download the Git module and providers without creating a cluster.
tofu init -backend=false -lockfile=readonly
# Check the single-file OpenTofu configuration.
tofu validate
```

Create resources only if you choose to do so. Review the configuration. Run `tofu plan` yourself. After approval, run `tofu apply`. The apply command creates local Docker resources. Run `tofu destroy` only when you intend to remove this recipe's resources.

This recipe configures providers and pins the module source to the `v0.2.0` release tag. See [module sourcing](../README.md#module-sources) for tag publication and local branch validation. OpenTofu and provider version constraints match the child modules. Outputs contain only cluster names, canonical contexts, and dedicated kubeconfig paths, not credentials. Create the parent `~/.kube` directory if needed. Keep these kubeconfig files private.

Each recipe uses a dedicated kubeconfig path. The module has no kubectl provisioners or custom context aliases. However, the Kind provider can have kubeconfig side effects. Inspect ambient kubeconfig files and the current context before and after use. Dedicated paths do not guarantee isolation.

Controller scope is one shared controller instance per local Docker daemon/Kind network. Clusters share this controller. Only the networking recipe starts a controller. Do not start it if another controller already owns the default `cloud-provider-kind` container name. The controller's local socket mount does not support remote Docker.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `clusters` | `dev = example-dev`, `test = example-test` | Map of module key to `{ name = string, kubeconfig_path = optional(string) }`; null kubeconfig derives `~/.kube/kind-<name>` |

Set overrides with `TF_VAR_*`, `-var`, or a private `terraform.tfvars`. Use distinct cluster names and kubeconfig paths for every entry. `recipe-status` is not available for this recipe because it exposes multiple clusters through the `clusters` output.
