# Configuration reference

This reference covers the cluster module, the controller module, and the root wrapper. Configure providers in the calling root. See [the user guide](user-guide.md) for root operations. See [the recipe index](../recipes/README.md) for independent module configurations. Each recipe has one annotated `main.tf` with version requirements, providers, variables, module calls, and outputs. This does not change the separate files in the root wrapper or reusable modules.

## Cluster inputs

The child module and root wrapper use the same input names. The table shows the effective module defaults. The root wrapper uses `null` for pass-through inputs and delegates shared defaults and validation to the child modules. An omitted override or an explicit `null` selects the child module default.

The root wrapper keeps its own defaults for `kind_cluster_config_path`, `enable_ingress_lb`, and `docker_host`. The child module still requires a kubeconfig path. Root input types remain declared so Terraform can check and convert values before forwarding them.

| Input | Type | Default / behavior |
| --- | --- | --- |
| `kind_cluster_name` | `string` | `""` generates a random name; an explicit name is never suffixed with `-ing` |
| `kind_cluster_node_image` | `string` | Digest-pinned Kubernetes v1.37.0 image below |
| `kind_cluster_config_path` | `string` | **Required in child**, nonblank and dedicated per instance; root defaults to `"~/.kube/kind-terraform"` |
| `control_plane_node_count` | `number` | `1`; whole number ≥ 1; use 3+ for development HA |
| `worker_node_count` | `number` | `1`; whole number ≥ 0 |
| `local_images` | `set(string)` | `[]`; nonblank application images already in local Docker |
| `feature_gates` | `map(bool)` | `{}`; applied directly |
| `runtime_config` | `map(string)` | `{}`; applied directly |
| `kubeadm_config_patches` | `list(string)` | `[]`; kubeadm YAML patches for all nodes |
| `extra_mounts` | `list(object)` | `[]`; `host_path`, `container_path`, optional `read_only` (false), `propagation`, `selinux_relabel` |
| `ingress_port_mappings` | `list(object)` | `[]`; opt-in first-control-plane mappings with `container_port`, `host_port`, `protocol` |

`enable_feature_gates` and `enable_runtime_config` are removed. Maps with entries apply without enable flags. Empty maps mean no custom settings. Counts and ports must be whole numbers. Ports must be 1–65535. Protocols accept TCP/UDP without regard to case. The module converts protocols to uppercase. Each host port/protocol pair must be unique.

Node image references require a tag. A reference can include a registry port and an optional SHA-256 digest with 64 hexadecimal digits. The default is:

```text
kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5
```

Kubeadm patches use `kubeadm.k8s.io/v1beta4` name/value lists for extra arguments. Mounts expose host files to nodes. Use read-only mounts where possible. These settings apply when you create the cluster. They do not provide in-place Kubernetes upgrades. See the [user guide](user-guide.md#configure-kubernetes).

## Controller and root-only inputs

| Scope | Input | Default / behavior |
| --- | --- | --- |
| Controller child and root | `cloud_provider_kind_image` | `registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0`; nonblank |
| Controller child and root | `cloud_provider_kind_gateway_channel` | `standard`; also accepts `experimental` or `disabled` |
| Controller child only | `docker_socket_path` | `/var/run/docker.sock`; host socket mounted into the controller |
| Root only | `enable_ingress_lb` | `false`; controls whether to instantiate the controller child |
| Root only | `docker_host` | `unix:///var/run/docker.sock`; configures the root Docker provider only |

The controller module validates controller image and Gateway channel overrides only when `enable_ingress_lb` is `true`. When the controller is disabled, the root wrapper does not instantiate that module.

The standard channel enables Gateway API and the included Ingress-to-Gateway translation. The experimental channel adds experimental resources and features. The disabled channel disables the included Gateway/Ingress support. It does not disable LoadBalancer Services. The included workflow does not need a third-party Ingress controller.

The modules do not provide general remote-Docker support. The Kind endpoint, Docker provider endpoint, and mounted socket are separate settings. A change to `docker_host` does not configure Kind. It does not make the controller socket match that endpoint.

## Local application images

Before you apply, build images in the same local Docker daemon. Image loading does not pull missing images. Use immutable, versioned tags. Then set `local_images = ["myapp:dev-001"]`. For strictly local workloads, use `imagePullPolicy: Never`. If you intend to use registry fallback, use `IfNotPresent`.

The provider loads images onto all nodes. It loads the images again after cluster replacement. If you remove a load resource, the image stays on the nodes. Provider refresh accepts an image that is present on any one node. It does not compare the ID of a rebuilt local image. Provider refresh does not provide full image drift reconciliation.

For an intentional reload of an already configured mutable tag in the root wrapper:

```bash
terraform plan -replace='module.cluster.kind_load.local_images["myapp:dev"]'
# After approval, review the fresh apply plan:
terraform apply -replace='module.cluster.kind_load.local_images["myapp:dev"]'
```

If the calling root uses a different module address, use that address. Restart affected pods separately. See the [application walkthrough](user-guide.md#load-local-application-images).

## Outputs and explicit context

The cluster module supplies `cluster_name`, `cluster_context`, and `kubeconfig_path`. The root wrapper forwards these outputs. All three values come from the managed cluster resource. `cluster_context` is the provider's canonical context, normally `kind-<name>`. It is not a custom alias. `kubeconfig_path` is the expanded resource path.

```bash
# Read the managed target instead of using current-context.
KUBECONFIG_PATH=$(terraform output -raw kubeconfig_path) &&
CLUSTER_CONTEXT=$(terraform output -raw cluster_context) &&
kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" get nodes
```

Do not rely on current-context. The provider can change the dedicated file when it creates or deletes a cluster. This project does not switch aliases or restore a previous current-context.

## Networking limits and known issue

**Full networking acceptance remains blocked by [Gateway issue #3](https://github.com/nmdra/kind-cluster-terraform/issues/3).** Historical tests passed core cluster behavior, Ingress HTTP, LoadBalancer added-port traffic, and Gateway added-listener traffic. HTTP recovery failed after a Gateway proxy restart. These are historical results. They do not establish live acceptance of the new module layout. The repository does not distribute local acceptance checks. The project supplies no custom image or workaround. See [historical evidence](compatibility.md#historical-live-results).

Upstream chooses connectivity automatically. If you explicitly set `--enable-lb-port-mapping` or `--enable-lb-tunnel`, you disable automatic detection. This applies even if you set the flag to false. This project supplies neither flag and adds no tunnel privileges. A socket mount does not prove access to required host interfaces. Static Kind node mappings do **not** expose Envoy proxies. Use a discovered published host port only if the selected mode supplies one. Direct access to container IP addresses depends on the platform.

Ingress translation can differ from other controllers in wildcard-host behavior and shared namespace TLS/listener behavior. See [tagged translation semantics](https://github.com/kubernetes-sigs/cloud-provider-kind/blob/v0.12.0/pkg/ingress/README.md). Gateway status alone does not prove HTTP recovery. Accepted project capabilities do not include experimental ExternalAuth, custom Envoy templates, arbitrary port mutation, tunnel activation, or non-Docker runtimes.

## Requirements

| Component | Retained constraint / target |
| --- | --- |
| Terraform | `~> 1.15.0` |
| Kind provider | `~> 0.13.0` |
| Docker provider | `~> 4.6.0` |
| Random provider | `~> 3.9.1` |
| Kubernetes node image | v1.37.0 |
| kubectl | 1.37 target |
| Host Kind CLI | v0.33.0 for custom image builds and tooling |

The constraints are unchanged because only the installed selections were tested. This does not establish broad compatibility. The provider embeds Kind v0.33.0 and does not execute the host CLI. An update to the host CLI alone does not upgrade the provider. The published node image supports amd64/arm64. This is not evidence of live tests on both architectures. Remote daemons, rootless networking, and other host platforms are unverified. See [compatibility and historical evidence](compatibility.md).
