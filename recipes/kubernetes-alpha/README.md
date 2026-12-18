# Kubernetes alpha and source-build recipe

Creates a disposable single-node cluster from a node image you build first. `kind_cluster_node_image` has **no default**, so it cannot silently use the stable image.

The annotated [main.tofu](main.tofu) contains versions, providers, inputs, module calls, and outputs. Copy the whole directory; no other OpenTofu configuration file is needed.

Run commands from `recipes/kubernetes-alpha` and build into the same local Docker daemon as the provider. See the [recipe index](../README.md#requirements) for common requirements.

## Safety

- Use host Kind CLI v0.33.0 to match the provider's embedded Kind. Changing the CLI does not upgrade the provider.
- This recipe selects an image; it does not guarantee support for every alpha version or source commit. New Kubernetes code may need Kind support the pinned provider lacks.
- Alpha features are not all enabled automatically. Set only gates and APIs supported by your exact build.
- Use a separate cluster and kubeconfig. Node image changes can replace the cluster and delete workloads and node-local data.
- Use a new tag for each build. OpenTofu does not detect a changed local image behind the same tag.
- Match image architecture to the host. Source builds need Kubernetes build dependencies, Docker buildx, and substantial CPU, memory, and disk space. See [Kind's image-build guide](https://kind.sigs.k8s.io/docs/user/quick-start/#building-images).
- No alpha image build or live alpha acceptance has been recorded.

## Option A: published alpha release binaries

Pick an existing published alpha release and set `KUBERNETES_VERSION`. `vX.Y.0-alpha.N` is only a format example. Verify the release and artifacts in [Kubernetes releases](https://github.com/kubernetes/kubernetes/releases).

```bash
: "${KUBERNETES_VERSION:?Set KUBERNETES_VERSION to a published Kubernetes alpha version}"
NODE_IMAGE="kindest/node:${KUBERNETES_VERSION}-local"
kind build node-image --type release --image="$NODE_IMAGE" "$KUBERNETES_VERSION"
docker image inspect "$NODE_IMAGE"
```

This packages published server binaries; it does not compile Kubernetes. From the repository root, `make build-node-image KUBERNETES_VERSION=... IMAGE_NAME=...` runs the same release-binary workflow.

## Option B: pinned source checkout

Prepare a clean Kubernetes source checkout at the desired tag or commit, with any custom changes committed first.

```bash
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

The source checkout determines the Kubernetes version, not the tag. If build settings change for the same commit, use a new tag. The Makefile has no source-build target; use the command above.

## Configure and create

Keep `NODE_IMAGE` set after either build:

```bash
: "${NODE_IMAGE:?Build a node image first}"
export TF_VAR_kind_cluster_node_image="$NODE_IMAGE"
mkdir -p "$HOME/.kube"
tofu init -backend=false -lockfile=readonly
tofu validate
tofu plan
# Apply only after reviewing and approving:
tofu apply
```

The environment variable applies to both plan and apply. For repeatable use, save `kind_cluster_node_image` in private `terraform.tfvars` and remove the override. Do not reuse another recipe's state.

Optional private variables:

```hcl
feature_gates  = {}
runtime_config = {}
```

Feature gates are booleans; runtime settings are strings. Both apply directly and may replace the cluster. There is no universal alpha feature configuration.

## Verify

```bash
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

Compare `gitVersion`, `gitCommit`, and kubelet version with the selected build. Source builds may report a development version. Check feature-specific discovery separately. No controller is started; an existing daemon controller may watch the cluster.

## Clean up

Keep the image input available for plan and destroy:

```bash
tofu plan -destroy
# Only after approval:
tofu destroy
unset TF_VAR_kind_cluster_node_image
```

The built image remains in local Docker; remove only its exact tag if you own it and nothing else needs it. Keep state and kubeconfig private.

## Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `cluster_name` | `example-kubernetes-alpha` | Cluster name and default kubeconfig name |
| `kubeconfig_path` | `null` | Dedicated kubeconfig path; null derives `~/.kube/kind-<cluster_name>` |
| `kind_cluster_node_image` | required | Locally built alpha/source node image |
| `feature_gates` | `{}` | Gates supported by the exact build |
| `runtime_config` | `{}` | API settings supported by the exact build |

Set overrides with `TF_VAR_*`, `-var`, or private `terraform.tfvars`. Do not set gates or APIs unsupported by the build.
