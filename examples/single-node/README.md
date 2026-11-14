# Small single-node cluster

This example creates one control-plane node and no worker nodes. Kind normally permits workloads on the control-plane node for this single-node topology. Use it for small development experiments, not availability testing.

## Create

Run these commands from `examples/single-node`. See the [example index](../README.md) for provider versions, prerequisites, and safety limits. Use fresh state. Create the kubeconfig parent directory:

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
kube get nodes -o wide
```

Expect one Ready control-plane node. This reduces the node count, but workload resource requirements still apply.

## Clean up

Back up anything you need. Then review destruction from this directory:

```bash
terraform plan -destroy
# Only after approval:
terraform destroy
```

This destroys only resources that this example's state owns. Kubeconfig files and Terraform state can contain credentials. Keep them private and outside Git. The module has no custom context-switching provisioners. However, the provider can modify its dedicated kubeconfig.
