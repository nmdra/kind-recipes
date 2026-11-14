# Multi Cluster example

This example creates dev and test Kind clusters with module `for_each`. Each cluster has a unique absolute kubeconfig path from `pathexpand`. Both use empty host port mappings. Thus, they do not compete for ingress ports. This example does not create a controller.

Run commands from this directory:

```sh
terraform init -backend=false
terraform validate
```

Create resources only if you choose to do so. Review the configuration. Run `terraform plan` and `terraform apply` yourself. These commands create local Docker resources. Run `terraform destroy` only when you intend to remove this example's resources.

This example configures providers and downloads the cluster module from this repository's Git `main` ref. See [module sourcing](../README.md#module-sources) before replacing it with a release tag. Terraform and provider version constraints match the child modules. Outputs contain only cluster names, canonical contexts, and dedicated kubeconfig paths, not credentials. Create the parent `~/.kube` directory if needed. Keep these kubeconfig files private.

Each example uses a dedicated kubeconfig path. The module has no kubectl provisioners or custom context aliases. However, the kubeconfig provider can have side effects. Inspect ambient kubeconfig files and the current context before and after use. Dedicated paths do not guarantee isolation.

Controller scope is one shared controller instance per local Docker daemon/Kind network. Clusters share this controller. Only the networking example starts a controller. Do not start it if another controller already owns the fixed `cloud-provider-kind` container name. The controller's local socket mount does not support remote Docker.
