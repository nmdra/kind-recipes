# Node labels through kubeadm

This example creates one control-plane node and one worker node with `example-profile=development`. The example supplies both kubeadm v1beta4 InitConfiguration and JoinConfiguration patches. These patches apply labels to both node roles.

Extra arguments use name/value lists, not the old map syntax. These labels can support node-selector experiments.

## Create

Run these commands from `examples/node-labels`. See the [example index](../README.md) for provider versions, prerequisites, and safety limits. Use fresh state. Create the kubeconfig parent directory:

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
kube get nodes -L example-profile
kube get nodes -l example-profile=development
```

Expect two Ready nodes, each with the development label. Label patches configure nodes at creation. Do not use them to manage nodes in place.

## Clean up

Back up anything you need. Then review destruction from this directory:

```bash
terraform plan -destroy
# Only after approval:
terraform destroy
```

This destroys only resources that this example's state owns. Kubeconfig files and Terraform state can contain credentials. Keep them private and outside Git. The module has no custom context-switching provisioners. However, the provider can modify its dedicated kubeconfig.
