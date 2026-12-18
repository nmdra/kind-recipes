# Basic recipe

This recipe creates one named Kind cluster with one control-plane node and one worker node. It does not enable host port mappings or a controller.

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
| `cluster_name` | `example-basic` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |

Set overrides with `TF_VAR_cluster_name=dev`, `-var`, or a private `terraform.tfvars`.
