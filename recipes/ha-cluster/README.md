# Development HA topology

This recipe creates three control-plane nodes and two worker nodes. Allow substantially more Docker CPU, memory, and disk capacity than for the basic recipe.

The annotated [main.tf](main.tf) contains the versions, providers, module calls, and outputs. No other Terraform file is required.

All five nodes share one Docker host. This control-plane topology is for development. It does not provide production availability or protection from host failure.

## Create

Run these commands from `recipes/ha-cluster`. See the [recipe index](../README.md) for provider versions, prerequisites, and safety limits. Use fresh state. Create the kubeconfig parent directory:

```bash
mkdir -p "$HOME/.kube"
# Download the Git module and providers without creating a cluster.
terraform init -backend=false
# Check the single-file Terraform configuration.
terraform validate
# Review the planned changes before applying.
terraform plan
# Only after reviewing and approving the plan:
terraform apply
```

This creates local Docker infrastructure. This recipe does not start cloud-provider-kind. An existing daemon-wide controller can still watch this cluster. Changes to node configuration can replace the cluster and delete workloads and node-local data.

## Verify

Select the cluster through its outputs, not the active context:

```bash
# Read the target from this recipe's state, not the active kubectl context.
KUBECONFIG_PATH=$(terraform output -raw kubeconfig_path) &&
CLUSTER_CONTEXT=$(terraform output -raw cluster_context)
kube() {
  kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" \
    --request-timeout=15s "$@"
}
kube get nodes -o wide
kube get nodes -l node-role.kubernetes.io/control-plane
```

Expect five Ready nodes in total and three control-plane nodes. Readiness checks do not prove failover behavior.

## Clean up

Back up anything you need. Then review destruction from this directory:

```bash
# Review destruction before you approve it.
terraform plan -destroy
# Only after approval:
terraform destroy
```

This destroys only resources that this recipe's state owns. Kubeconfig files and Terraform state can contain credentials. Keep them private and outside Git. The module has no custom context-switching provisioners. However, the provider can modify its dedicated kubeconfig.
