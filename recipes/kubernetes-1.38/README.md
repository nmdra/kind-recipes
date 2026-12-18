# Kubernetes 1.38 feature-profile recipe

This recipe creates a Kind cluster from a locally built Kubernetes v1.38 node image and enables these v1.38 features:

| Feature | Feature gate | API runtime setting |
| --- | --- | --- |
| EvictionRequest API | `EvictionRequestAPI=true` | `lifecycle.k8s.io/v1alpha1=true` |
| Dynamic ephemeral volumes | `DynamicNodeLocalEphemeralVolumes=true` | None |
| Dynamic containers | `DynamicContainers=true` | None |
| Composite PodGroup | `CompositePodGroup=true` | `scheduling.k8s.io/v1beta1=true` |

`CompositePodGroup` requires `GenericWorkload=true` and `TopologyAwareWorkloadScheduling=true`. The recipe enables both dependencies. The `DynamicContainers` dependencies, `NodeDeclaredFeatures` and `InPlacePodLevelResourcesVerticalScaling`, are locked on by default in v1.38.

Kind has no published v1.38 node image. Thus, the required `kind_cluster_node_image` input has **no default**. Build the image before you apply the recipe.

The annotated [main.tofu](main.tofu) contains the versions, providers, input variable, module call, and outputs. Copy the whole recipe directory; no other OpenTofu configuration file is required.

## Build the node image

Run these commands from `recipes/kubernetes-1.38`. Use host Kind CLI v0.33.0 and the same local Docker daemon that the Kind provider uses. This recipe does not claim that v0.33.0 node-image tooling is fully tested with v1.38 binaries. Check the [compatibility notes](#compatibility-and-safety).

```bash
# Build a node image from the published Kubernetes v1.38.0 release binaries.
NODE_IMAGE="kindest/node:v1.38.0-local"
kind build node-image --type release --image="$NODE_IMAGE" v1.38.0
docker image inspect "$NODE_IMAGE"
```

The image tag is local. OpenTofu does not detect a changed image behind an unchanged tag. Use a new tag for each build.

## Compatibility and safety

- Use host Kind CLI v0.33.0 to match the provider's embedded Kind version. The latest Kind release, v0.33.0, has no published v1.38 node image.
- Match image architecture to the Docker host. Node-image builds require Docker buildx and access to Kubernetes release artifacts.
- Feature gates and runtime settings can change between Kubernetes patch releases. Check the gates with the exact image you build.
- Changes to the node image can replace the cluster and delete workloads and node-local data. Use a separate cluster and kubeconfig.
- This recipe does not claim a live acceptance run. Validation and API discovery do not prove all feature behavior.

## Create

See the [recipe index](../README.md) for common requirements. Use fresh state. Create the kubeconfig parent directory:

```bash
mkdir -p "$HOME/.kube"
# Download the Git module and providers without creating a cluster.
tofu init -backend=false -lockfile=readonly
# Check the single-file OpenTofu configuration.
tofu validate
# Supply the local image to the plan and the apply.
export TF_VAR_kind_cluster_node_image="kindest/node:v1.38.0-local"
# Review the planned changes before applying.
tofu plan
# Only after reviewing and approving the plan:
tofu apply
```

For repeatable use, save `kind_cluster_node_image` in this recipe's private `terraform.tfvars` and remove the environment override.

This recipe does not start cloud-provider-kind. An existing daemon-wide controller can still watch this cluster.

## Verify

Select the cluster through its outputs, not the active context:

```bash
# Read the target from this recipe's state, not the active kubectl context.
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

Expect server version v1.38.x. Expect discovery to list `evictionrequests` and `evictions` in `lifecycle.k8s.io/v1alpha1`. Expect discovery to list `workloads`, `podgroups`, and `compositepodgroups` in `scheduling.k8s.io/v1beta1`. Dynamic containers and dynamic ephemeral volumes use the `pods/dynamic` subresource, which does not appear in API discovery. This is a discovery check, not a workload test.

## Clean up

Back up anything you need. Then review destruction from this directory:

```bash
# Review destruction before you approve it.
tofu plan -destroy
# Only after approval:
tofu destroy
unset TF_VAR_kind_cluster_node_image
```

The built node image remains in local Docker after cluster destruction. Remove only its exact tag if you own it and no other cluster needs it. Do not use broad Docker prune commands.

This destroys only resources that this recipe's state owns. Kubeconfig files and OpenTofu state can contain credentials. Keep them private and outside Git. The module has no custom context-switching provisioners. However, the provider can modify its dedicated kubeconfig.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `kubernetes-138` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |
| `kind_cluster_node_image` | required | Locally built and tagged Kubernetes 1.38 node image |

Set the required image with `TF_VAR_kind_cluster_node_image` or a private `terraform.tfvars`.
