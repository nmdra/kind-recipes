# Basic example

Creates one named cluster with one control-plane node and one worker. No host port mappings or controller are enabled.

Run commands from this directory:

```sh
terraform init -backend=false
terraform validate
```

Creation is opt-in: review the configuration and run `terraform plan` and `terraform apply` yourself. These create local Docker resources. Run `terraform destroy` only when you intend to remove this example's resources.

The root configures providers and calls `../../modules/kind-cluster`. Terraform and provider version constraints match the child modules. Outputs contain only cluster names, canonical contexts, and dedicated kubeconfig paths, not credentials. Create the parent `~/.kube` directory if needed and keep these kubeconfig files private.

Each example uses a dedicated kubeconfig path. The module has no kubectl provisioners or custom context aliases, but kubeconfig provider side effects cannot be ruled out. Inspect ambient kubeconfig files and current context before and after use. Dedicated paths do not guarantee isolation.

Controller scope is one instance per local Docker daemon/Kind network, shared across clusters. Only the networking example starts a controller. Do not start it if another controller already owns the fixed `cloud-provider-kind` container name. Remote Docker is not supported by the controller's local socket mount.
