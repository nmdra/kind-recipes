# Kubernetes 1.38 feature-profile recipe

Builds a cluster from a locally built Kubernetes v1.38 node image with these features:

| Feature | Gate | API runtime setting |
| --- | --- | --- |
| EvictionRequest API | `EvictionRequestAPI=true` | `lifecycle.k8s.io/v1alpha1=true` |
| Dynamic ephemeral volumes | `DynamicNodeLocalEphemeralVolumes=true` | None |
| Dynamic containers | `DynamicContainers=true` | None |
| Composite PodGroup | `CompositePodGroup=true` | `scheduling.k8s.io/v1beta1=true` |

`CompositePodGroup` also requires `GenericWorkload=true` and `TopologyAwareWorkloadScheduling=true`; the recipe enables both. `NodeDeclaredFeatures` and `InPlacePodLevelResourcesVerticalScaling` are on by default in v1.38.

Kind publishes no v1.38 node image, so `kind_cluster_node_image` has **no default**. Build it first.

The annotated [main.tofu](main.tofu) contains versions, providers, inputs, module call, and outputs. Copy the whole directory; no other OpenTofu file is needed.

## Build the node image

Use host Kind CLI v0.33.0 and the same local Docker daemon as the provider. v0.33.0 node-image tooling has not been fully tested with v1.38 binaries.

```bash
NODE_IMAGE="kindest/node:v1.38.0-local"
kind build node-image --type release --image="$NODE_IMAGE" v1.38.0
docker image inspect "$NODE_IMAGE"
```

The tag is local; OpenTofu does not detect a changed image behind the same tag. Use a new tag for each build.

## Safety

- Use host Kind CLI v0.33.0 to match the provider's embedded Kind. No v1.38 node image is published.
- Match image architecture to the Docker host. Builds need Docker buildx and access to Kubernetes release artifacts.
- Feature gates and runtime settings can change between patch releases; check them against the exact image.
- Node image changes can replace the cluster and delete workloads and node-local data. Use a separate cluster and kubeconfig.
- This recipe has not had a live acceptance run. Validation and discovery do not prove feature behavior.

## Create

```bash
mkdir -p "$HOME/.kube"
tofu init -backend=false -lockfile=readonly
tofu validate
export TF_VAR_kind_cluster_node_image="kindest/node:v1.38.0-local"
tofu plan
# Apply only after reviewing and approving:
tofu apply
```

For repeatable use, save `kind_cluster_node_image` in private `terraform.tfvars` and remove the environment override. This recipe does not start cloud-provider-kind; an existing daemon controller may watch the cluster.

## Verify

```bash
KUBECONFIG_PATH=$(tofu output -raw kubeconfig_path) &&
CLUSTER_CONTEXT=$(tofu output -raw cluster_context)
kube() {
  kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" \
    --request-timeout=15s "$@"
}
kube wait --for=condition=Ready nodes --all --timeout=300s
kube get nodes -o wide
kube version -o yaml
kube get --raw /apis/lifecycle.k8s.io/v1alpha1
kube get --raw /apis/scheduling.k8s.io/v1beta1
kube api-resources --api-group=scheduling.k8s.io
```

Expect server version v1.38.x. Discovery should list `evictionrequests` and `evictions` in `lifecycle.k8s.io/v1alpha1`, and `workloads`, `podgroups`, and `compositepodgroups` in `scheduling.k8s.io/v1beta1`. The dynamic volume/container subresource `pods/dynamic` does not appear in discovery. This checks discovery, not workloads.

## Clean up

```bash
tofu plan -destroy
# Only after approval:
tofu destroy
unset TF_VAR_kind_cluster_node_image
```

The built image remains in local Docker. Remove only its exact tag if you own it and no other cluster needs it; do not run broad Docker prune commands. Destroy removes only resources owned by this state. Keep state and kubeconfig private.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `kubernetes-138` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |
| `kind_cluster_node_image` | required | Locally built Kubernetes 1.38 node image |

Set the image with `TF_VAR_kind_cluster_node_image` or private `terraform.tfvars`.
