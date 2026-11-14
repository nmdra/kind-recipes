# Read-only host configuration

This example mounts the included `config/` directory into every node at `/etc/example-config`, with `read_only = true`. Terraform resolves the host path from this example directory.

Use the same local Docker daemon as Kind. The directory must exist on the Docker host. Do not put credentials in this sample directory. A node mount does not automatically mount the files into application pods. Pods need their own volume configuration.

## Create

Run these commands from `examples/host-mounts`. See the [example index](../README.md) for provider versions, prerequisites, and safety limits. Use fresh state. Create the kubeconfig parent directory:

```bash
mkdir -p "$HOME/.kube"
terraform init -backend=false
terraform validate
terraform plan
# Only after reviewing and approving the plan:
terraform apply
```

This creates local Docker infrastructure. This example does not start cloud-provider-kind. An existing daemon-wide controller can still watch this cluster. Changes to node configuration can replace the cluster and delete workloads and node-local data.

## Verify

Select the cluster through its outputs, not the active context:

```bash
KUBECONFIG_PATH=$(terraform output -raw kubeconfig_path) &&
CLUSTER_CONTEXT=$(terraform output -raw cluster_context)
kube() {
  kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" \
    --request-timeout=15s "$@"
}
CLUSTER_NAME=$(terraform output -raw cluster_name)
docker exec "${CLUSTER_NAME}-control-plane" cat /etc/example-config/message.txt
kube get nodes
```

Expect the message from config/message.txt. The fixture is harmless. The mount is read-only. Do not replace it with a sensitive host directory.

## Clean up

Back up anything you need. Then review destruction from this directory:

```bash
terraform plan -destroy
# Only after approval:
terraform destroy
```

This destroys only resources that this example's state owns. Kubeconfig files and Terraform state can contain credentials. Keep them private and outside Git. The module has no custom context-switching provisioners. However, the provider can modify its dedicated kubeconfig.
