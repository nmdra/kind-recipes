# Feature gates and API runtime configuration

This example creates a Kind cluster with the repository's Kubernetes 1.37 scheduling profile: `GenericWorkload=true` and `scheduling.k8s.io/v1beta1=true`. Feature gates use boolean values. Runtime configuration uses strings. Both maps apply directly, without separate enable flags.

This profile depends on the default node image. Check the gate names and served API versions before using another Kubernetes version. Enabling an API does not prove scheduling behavior.

## Create

Run these commands from `examples/feature-gates`. See the [example index](../README.md) for provider versions, prerequisites, and safety limits. Use fresh state. Create the kubeconfig parent directory:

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
kube get --raw /apis/scheduling.k8s.io/v1beta1
kube api-resources --api-group=scheduling.k8s.io
```

Expect API discovery to list the scheduling resources, including workloads and podgroups. This is a discovery check, not a workload scheduling test.

## Clean up

Back up anything you need. Then review destruction from this directory:

```bash
terraform plan -destroy
# Only after approval:
terraform destroy
```

This destroys only resources that this example's state owns. Kubeconfig files and Terraform state can contain credentials. Keep them private and outside Git. The module has no custom context-switching provisioners. However, the provider can modify its dedicated kubeconfig.
