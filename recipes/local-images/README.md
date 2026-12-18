# Local Images recipe

This recipe creates one Kind cluster and loads the `local_images` set into all nodes. Build or pull each image into local Docker before applying. The default is the placeholder `example/app:dev`. Replace it with an application image you own. If you rebuild the same tag, explicitly replace the matching `kind_load.local_images` instance.

The annotated [main.tofu](main.tofu) contains the versions, providers, input variables, module calls, and outputs. Copy the whole recipe directory; no other OpenTofu configuration file is required.

Run commands from this directory:

```sh
# Download the Git module and providers without creating a cluster.
tofu init -backend=false -lockfile=readonly
# Check the single-file OpenTofu configuration.
tofu validate
```

Create resources only if you choose to do so. Review the configuration. Run `tofu plan` yourself. After approval, run `tofu apply`. The apply command creates local Docker resources. Run `tofu destroy` only when you intend to remove this recipe's resources.

For your own image, set `local_images` in a private `terraform.tfvars` file:

```hcl
local_images = ["my-app:dev"]
```

This recipe configures providers and pins the module source to the `v0.2.0` release tag. See [module sourcing](../README.md#module-sources) for tag publication and local branch validation. OpenTofu and provider version constraints match the child modules. Outputs contain only cluster names, canonical contexts, and dedicated kubeconfig paths, not credentials. Create the parent `~/.kube` directory if needed. Keep these kubeconfig files private.

Each recipe uses a dedicated kubeconfig path. The module has no kubectl provisioners or custom context aliases. However, the Kind provider can have kubeconfig side effects. Inspect ambient kubeconfig files and the current context before and after use. Dedicated paths do not guarantee isolation.

Controller scope is one shared controller instance per local Docker daemon/Kind network. Clusters share this controller. Only the networking recipe starts a controller. Do not start it if another controller already owns the default `cloud-provider-kind` container name. The controller's local socket mount does not support remote Docker.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-local-images` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |
| `local_images` | `["example/app:dev"]` | Tagged images already present in local Docker |

Set overrides with `TF_VAR_*`, `-var`, or a private `terraform.tfvars`. Use a new tag for each rebuild.
