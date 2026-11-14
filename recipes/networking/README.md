# Networking recipe

This recipe creates one Kind cluster with HTTP and HTTPS mappings on host ports 30082 and 30443. It shows how lowercase protocols become uppercase. One shared cloud-provider-kind controller starts after the cluster through module-level `depends_on`. The root Docker provider uses the local socket mounted by the controller.

The annotated [main.tf](main.tf) contains the versions, providers, module calls, and outputs. No other Terraform file is required.

Run commands from this directory:

```sh
# Download the Git module and providers without creating a cluster.
terraform init -backend=false
# Check the single-file Terraform configuration.
terraform validate
```

Create resources only if you choose to do so. Review the configuration. Run `terraform plan` yourself. After approval, run `terraform apply`. The apply command creates local Docker resources. Run `terraform destroy` only when you intend to remove this recipe's resources.

This recipe configures providers and downloads the cluster module from this repository's Git `main` ref. See [module sourcing](../README.md#module-sources) before replacing it with a release tag. Terraform and provider version constraints match the child modules. Outputs contain only cluster names, canonical contexts, and dedicated kubeconfig paths, not credentials. Create the parent `~/.kube` directory if needed. Keep these kubeconfig files private.

Each recipe uses a dedicated kubeconfig path. The module has no kubectl provisioners or custom context aliases. However, the Kind provider can have kubeconfig side effects. Inspect ambient kubeconfig files and the current context before and after use. Dedicated paths do not guarantee isolation.

Controller scope is one shared controller instance per local Docker daemon/Kind network. Clusters share this controller. Only the networking recipe starts a controller. Do not start it if another controller already owns the fixed `cloud-provider-kind` container name. The controller's local socket mount does not support remote Docker.
