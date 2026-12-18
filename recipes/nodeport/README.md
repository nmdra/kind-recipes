# NodePort access from the host

Creates one control-plane node and one worker, mapping host TCP port 18080 to port 30080 on the first control-plane node. The optional fixture exposes a NodePort Service on the same port, 30080.

The annotated [main.tofu](main.tofu) contains versions, providers, module calls, and outputs. Copy the whole directory and keep `application.yaml` if you want the optional app. No cloud-provider-kind, Ingress, or LoadBalancer Service is used.

## Create

Host port 18080 must be free, or set another `host_port` and use it in HTTP checks. The module does not set a listen address; Kind binds host ports to all interfaces by default. Use a trusted host and firewall rules; do not assume localhost-only access.

```bash
mkdir -p "$HOME/.kube"
tofu init -backend=false -lockfile=readonly
tofu validate
tofu plan
# Apply only after reviewing and approving:
tofu apply
```

Changing node port mappings can replace the cluster. This recipe creates local Docker resources and does not start a controller, though an existing daemon controller can watch the cluster.

## Deploy and verify the optional app

The manifest uses namespace `kind-nodeport-example`; reserve it for this recipe. It pulls `hashicorp/http-echo:1.0.0` from its registry, so registry access is required. OpenTofu does not apply the manifest.

```bash
KUBECONFIG_PATH=$(tofu output -raw kubeconfig_path) &&
CLUSTER_CONTEXT=$(tofu output -raw cluster_context)
kube() {
  kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" \
    --request-timeout=15s "$@"
}
kube apply -f application.yaml
kube -n kind-nodeport-example rollout status deployment/echo --timeout=180s
kube -n kind-nodeport-example get service echo
curl --noproxy '*' -fsS --connect-timeout 2 --max-time 5 http://127.0.0.1:18080/
```

Expect `kind-nodeport-ok`. The node mapping's container port must equal the Service `nodePort`. Traffic reaches the worker-hosted pod through the control-plane node's NodePort.

## Clean up

Delete the fixture only if this recipe owns its namespace; this also deletes everything in that namespace:

```bash
kube delete -f application.yaml --ignore-not-found --wait=true --timeout=120s
tofu plan -destroy
# Only after approval:
tofu destroy
```

Destroy deletes workloads and node-local data. Keep state and kubeconfig private.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-nodeport` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |
| `host_port` | `18080` | Host TCP port for the NodePort Service |

Set overrides with `TF_VAR_*`, `-var`, or private `terraform.tfvars`. Use the chosen `host_port` in the HTTP check.
