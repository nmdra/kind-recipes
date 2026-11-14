# Local Images example

This example creates one Kind cluster and loads the `local_images` set into all nodes. Build or pull each image into local Docker before applying. The default is the placeholder `example/app:dev`. Replace it with an application image you own. If you rebuild the same tag, explicitly replace the matching `kind_load.local_images` instance.

Run commands from this directory:

```sh
terraform init -backend=false
terraform validate
```

Create resources only if you choose to do so. Review the configuration. Run `terraform plan` and `terraform apply` yourself. These commands create local Docker resources. Run `terraform destroy` only when you intend to remove this example's resources.

For your own image, set `local_images` in a local `.tfvars` file, for example:

```hcl
local_images = ["my-app:dev"]
```

This example configures providers and downloads the cluster module from this repository's Git `main` ref. See [module sourcing](../README.md#module-sources) before replacing it with a release tag. Terraform and provider version constraints match the child modules. Outputs contain only cluster names, canonical contexts, and dedicated kubeconfig paths, not credentials. Create the parent `~/.kube` directory if needed. Keep these kubeconfig files private.

Each example uses a dedicated kubeconfig path. The module has no kubectl provisioners or custom context aliases. However, the kubeconfig provider can have side effects. Inspect ambient kubeconfig files and the current context before and after use. Dedicated paths do not guarantee isolation.

Controller scope is one shared controller instance per local Docker daemon/Kind network. Clusters share this controller. Only the networking example starts a controller. Do not start it if another controller already owns the fixed `cloud-provider-kind` container name. The controller's local socket mount does not support remote Docker.
