# NodePort access from the host

This recipe creates one control-plane node and one worker node. It maps host TCP port 18080 to port 30080 on the first control-plane node. The optional application fixture exposes a NodePort Service on that same port, 30080.

The annotated [main.tf](main.tf) contains the versions, providers, module calls, and outputs. No other Terraform file is required. Keep `application.yaml` if you want to deploy the optional application.

This recipe does not need cloud-provider-kind, Ingress, or a LoadBalancer Service. Node mappings and controller-managed Envoy ports are different mechanisms.

## Create

Run from `recipes/nodeport`. See the [recipe index](../README.md) for requirements. Host port 18080 must be free. Choose a different `host_port` in main.tf if necessary. Then use that port for HTTP checks.

**Exposure:** the module does not set a listen address for these mappings. Kind's default binds the host port to all interfaces. Use a trusted development host and suitable host firewall rules. Do not assume this service is limited to localhost.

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

Changing node port mappings can replace the cluster. This recipe creates local Docker resources. It does not start a controller. However, an existing daemon-wide controller can watch the cluster.

## Deploy and verify the optional application

The manifest uses namespace `kind-nodeport-example`. Reserve that namespace for this recipe. The workload pulls `hashicorp/http-echo:1.0.0` from its registry. Registry access is required. Terraform does not apply the manifest.

```bash
# Read the target from this recipe's state, not the active kubectl context.
KUBECONFIG_PATH=$(terraform output -raw kubeconfig_path) &&
CLUSTER_CONTEXT=$(terraform output -raw cluster_context)
kube() {
  kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" \
    --request-timeout=15s "$@"
}
# These commands change workloads in this example's cluster:
kube apply -f application.yaml
kube -n kind-nodeport-example rollout status deployment/echo --timeout=180s
kube -n kind-nodeport-example get service echo
curl --noproxy '*' -fsS --connect-timeout 2 --max-time 5 http://127.0.0.1:18080/
```

Expect `kind-nodeport-ok`. The node mapping's container port must equal the Service's nodePort. The worker-hosted workload can receive traffic through the control-plane node's NodePort.

## Clean up

Delete the fixture only if this recipe owns its namespace. Deleting the manifest also deletes the namespace and anything else in it:

```bash
kube delete -f application.yaml --ignore-not-found --wait=true --timeout=120s
# Review destruction before you approve it.
terraform plan -destroy
# Only after approval:
terraform destroy
```

Cluster destruction deletes workloads and node-local data. Keep state and kubeconfig private. This recipe does not configure custom context switching. However, provider-managed kubeconfig changes can still occur.
