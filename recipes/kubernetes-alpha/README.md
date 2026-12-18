# Kubernetes alpha and source-build recipe

This recipe creates a disposable single-node Kind cluster from a node image that you build first. The required `kind_cluster_node_image` input has **no default**. Thus, the recipe cannot silently use the stable node image.

The annotated [main.tofu](main.tofu) contains the versions, providers, input variables, module calls, and outputs. Copy the whole recipe directory; no other OpenTofu configuration file is required.

Choose one build workflow below. Run all commands from `recipes/kubernetes-alpha` unless stated otherwise. Build into the same local Docker daemon that the Kind provider uses. See the [recipe index](../README.md) for common requirements.

## Compatibility and safety

- Use host Kind CLI v0.33.0 to match the provider's embedded Kind version. Changing the CLI does not upgrade the OpenTofu provider.
- This recipe demonstrates image selection. It does not guarantee support for every alpha version or source commit. Very new Kubernetes code can need Kind support that the pinned provider does not have.
- Alpha features are not all enabled automatically. Supply only feature gates and APIs supported by the exact build.
- Use a separate cluster and kubeconfig. Changing the node image can replace the cluster and delete workloads and node-local data.
- Use a new tag for each build. OpenTofu does not detect a changed local image behind an unchanged tag.
- Match image architecture to the Docker host. Source builds require Kubernetes build dependencies, Docker buildx, and substantial CPU, memory, and disk space. See [Kind's image-build guide](https://kind.sigs.k8s.io/docs/user/quick-start/#building-images).
- These instructions do not claim an alpha image build or live alpha-cluster acceptance.

## Option A: published alpha release binaries

First select an **existing published alpha release** and set `KUBERNETES_VERSION` in your shell. A value such as `vX.Y.0-alpha.N` shows only the format. It is not a real release selection. Verify the release and matching binary artifacts in the [Kubernetes releases](https://github.com/kubernetes/kubernetes/releases).

```bash
# Set KUBERNETES_VERSION to your verified published alpha version before running.
: "${KUBERNETES_VERSION:?Set KUBERNETES_VERSION to a published Kubernetes alpha version}"
NODE_IMAGE="kindest/node:${KUBERNETES_VERSION}-local"
kind build node-image --type release --image="$NODE_IMAGE" "$KUBERNETES_VERSION"
docker image inspect "$NODE_IMAGE"
```

Kind packages the published Kubernetes server binaries into a node image. This does not compile Kubernetes from source. From the repository root, the existing `make build-node-image KUBERNETES_VERSION=... IMAGE_NAME=...` target provides the same release-binary workflow.

## Option B: a pinned Kubernetes source checkout

Prepare a clean Kubernetes source checkout at the tag or commit you want to test. Commit any custom changes in that checkout first. Then the image tag can identify the exact source.

```bash
# Set KUBE_SOURCE to the absolute path of your prepared Kubernetes checkout.
: "${KUBE_SOURCE:?Set KUBE_SOURCE to a clean Kubernetes source checkout}"
SOURCE_COMMIT=$(git -C "$KUBE_SOURCE" rev-parse --verify HEAD)
if [ -n "$(git -C "$KUBE_SOURCE" status --porcelain)" ]; then
  printf 'Use a clean, pinned source checkout before building.\n' >&2
  exit 1
fi
NODE_IMAGE="kindest/node:alpha-${SOURCE_COMMIT}"
kind build node-image --type source --image="$NODE_IMAGE" "$KUBE_SOURCE"
docker image inspect "$NODE_IMAGE"
```

The source checkout determines the Kubernetes version, not the image tag. If you change build settings while keeping the same source commit, use a new image tag as well. The current Makefile has no source-build target. Use the explicit Kind command above.

## Configure and create

After either build workflow, keep `NODE_IMAGE` set in the same shell:

```bash
: "${NODE_IMAGE:?Build a node image first}"
export TF_VAR_kind_cluster_node_image="$NODE_IMAGE"
mkdir -p "$HOME/.kube"
# Download the Git module and providers without creating a cluster.
tofu init -backend=false -lockfile=readonly
# Check the single-file OpenTofu configuration.
tofu validate
# Review the planned changes before applying.
tofu plan
# Only after reviewing and approving the plan:
tofu apply
```

The environment variable supplies the same image to plan and apply. For repeatable use, save `kind_cluster_node_image` in this recipe's private `terraform.tfvars` instead and remove the environment override. Review the same inputs for every plan and apply. Do not reuse another recipe's state.

Optional settings in that private variables file:

```hcl
# Empty by default. Add only names supported by your selected build.
feature_gates  = {}
runtime_config = {}
```

Feature gate values are booleans. Runtime configuration values are strings. These maps apply directly and can require cluster replacement. There is no universal feature-gate configuration for all alpha releases.

## Verify

```bash
# Read the target from this recipe's state, not the active kubectl context.
KUBECONFIG_PATH=$(tofu output -raw kubeconfig_path) &&
CLUSTER_CONTEXT=$(tofu output -raw cluster_context)
kube() {
  kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" \
    --request-timeout=15s "$@"
}
kube wait --for=condition=Ready nodes --all --timeout=300s
kube version -o yaml
kube get nodes -o wide
kube get --raw /version
```

Compare the server gitVersion, gitCommit, and node kubelet version with the build you selected. A custom source build can report a development version string. Check feature-specific API discovery separately if you configured feature gates or runtime settings. Successful plan validation does not prove a working alpha cluster.

This recipe starts no cloud-provider-kind controller. An existing daemon-wide controller can still watch it.

## Clean up

Keep the required image input available while reviewing and destroying this recipe's resources:

```bash
# Review destruction before you approve it.
tofu plan -destroy
# Only after approval:
tofu destroy
# After destruction, stop exporting example inputs into later OpenTofu commands:
unset TF_VAR_kind_cluster_node_image
```

State and kubeconfig can contain credentials. Keep them private. The module has no custom context-switching provisioners. However, the provider can modify its dedicated kubeconfig.

The built node image remains in local Docker after cluster destruction. Remove only its exact tag if you own it and no other cluster needs it. Do not use broad Docker prune commands.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-kubernetes-alpha` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |
| `kind_cluster_node_image` | required | Locally built and tagged alpha/source node image |
| `feature_gates` | `{}` | Gates supported by the exact build |
| `runtime_config` | `{}` | API settings supported by the exact build |

Set overrides with `TF_VAR_*`, `-var`, or a private `terraform.tfvars`. Do not set feature gates or runtime APIs that the selected build does not support.
