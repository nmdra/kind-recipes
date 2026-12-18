# Configuration reference

Inputs, outputs, and requirements for the cluster module, controller module, and root wrapper. Configure providers in the calling root. Each recipe keeps requirements, providers, variables, module calls, and outputs in one annotated `main.tofu`. See the [user guide](user-guide.md) and [recipe index](../recipes/README.md).

## Cluster inputs

The child module and root use the same input names. The table shows child module defaults. The root passes `null` through so omissions select those defaults. The root keeps its own defaults for `kind_cluster_config_path`, `enable_ingress_lb`, and `docker_host`. Root input types let OpenTofu validate values before forwarding them.

| Input | Type | Default / behavior |
| --- | --- | --- |
| `kind_cluster_name` | `string` | `""` generates a random name; explicit names never get `-ing` |
| `kind_cluster_node_image` | `string` | Digest-pinned Kubernetes v1.37.0 image below; requires a tag |
| `kind_cluster_config_path` | `string` | Required nonblank dedicated path in child; root defaults to `"~/.kube/kind-terraform"` |
| `control_plane_node_count` | `number` | `1`; whole number >= 1; 3+ for development HA |
| `worker_node_count` | `number` | `1`; whole number >= 0 |
| `local_images` | `set(string)` | `[]`; nonblank images already in local Docker |
| `feature_gates` | `map(bool)` | `{}`; applied directly |
| `runtime_config` | `map(string)` | `{}`; applied directly |
| `kubeadm_config_patches` | `list(string)` | `[]`; kubeadm YAML patches for all nodes |
| `extra_mounts` | `list(object)` | `[]`; `host_path`, `container_path`, optional `read_only` (`false`), `propagation`, `selinux_relabel` |
| `ingress_port_mappings` | `list(object)` | `[]`; opt-in first-control-plane mappings with `container_port`, `host_port`, `protocol` |

`enable_feature_gates` and `enable_runtime_config` are removed. Maps with entries apply directly; empty maps mean no custom settings. Counts and ports must be whole numbers, with ports from 1 to 65535. Protocols accept TCP/UDP case-insensitively and are converted to uppercase. Each host port/protocol pair must be unique.

Node image references require a tag and may include a registry port and optional SHA-256 digest with 64 hexadecimal digits. Default:

```text
kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5
```

Kubeadm patches use `kubeadm.k8s.io/v1beta4` name/value lists. Mounts expose host files to nodes; prefer read-only mounts. These settings apply at cluster creation and do not upgrade Kubernetes in place. See [Configure Kubernetes](user-guide.md#configure-kubernetes).

## Controller and root inputs

| Scope | Input | Default / behavior |
| --- | --- | --- |
| Controller only | `container_name` | `cloud-provider-kind`; nonblank container name |
| Controller and root | `cloud_provider_kind_image` | `registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0`; nonblank |
| Controller and root | `cloud_provider_kind_gateway_channel` | `standard`; also `experimental` or `disabled` |
| Controller only | `docker_socket_path` | `/var/run/docker.sock`; absolute local socket mounted at `/var/run/docker.sock` in the controller; remote endpoints rejected |
| Root only | `enable_ingress_lb` | `false`; instantiates the controller module when `true` |
| Root only | `docker_host` | `unix:///var/run/docker.sock`; configures the Docker provider and, with the controller enabled, derives the socket via `trimprefix(var.docker_host, "unix://")` |

The root instantiates the controller only when `enable_ingress_lb = true`. The controller validates nonblank names and image, valid Gateway channel, and absolute local `docker_socket_path`. With the controller disabled, the root passes a placeholder local socket so unrelated remote Docker provider settings can validate.

The `standard` channel enables Gateway API and included Ingress translation. `experimental` adds experimental resources and features. `disabled` turns off included Gateway/Ingress support but not LoadBalancer Services. No third-party Ingress controller is required.

Only local Docker is supported for the controller. The root and networking recipe derive the mounted socket from a `unix://` `docker_host`, so provider and controller use the same daemon. Enabling the controller with a remote endpoint fails validation. Changing `docker_host` does not configure Kind. Custom roots must keep `docker_host` and `docker_socket_path` aligned.

## Local application images

Build images in the same local Docker daemon before applying. Loading does not pull missing images. Use immutable tags and set `local_images = ["myapp:dev-001"]`. Use `imagePullPolicy: Never` for local-only workloads or `IfNotPresent` for registry fallback.

The provider loads images onto all nodes and again after cluster replacement. Removing a load resource leaves images on nodes. Refresh accepts an image present on any node and does not compare rebuilt image IDs, so drift detection is incomplete.

To reload a configured mutable tag in the root:

```bash
tofu plan -replace='module.cluster.kind_load.local_images["myapp:dev"]'
# After approval, review the fresh apply plan:
tofu apply -replace='module.cluster.kind_load.local_images["myapp:dev"]'
```

Use your module address and tag. Restart affected pods separately. See [Load local application images](user-guide.md#load-local-application-images).

## Outputs and explicit context

The cluster module outputs `cluster_name`, `cluster_context`, and `kubeconfig_path`; the root forwards them. All come from the cluster resource. `cluster_context` is the provider's canonical context, normally `kind-<name>`, not a custom alias. `kubeconfig_path` is the expanded path.

The controller module outputs `container_name` and `container_id`. No output exposes credentials.

```bash
KUBECONFIG_PATH=$(tofu output -raw kubeconfig_path) &&
CLUSTER_CONTEXT=$(tofu output -raw cluster_context) &&
kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" get nodes
```

Do not rely on `current-context`. The provider can change the dedicated file during cluster create/delete; this project does not switch aliases or restore a previous context.

## Networking limits and known issue

**Full networking acceptance is blocked by [Gateway issue #3](https://github.com/nmdra/kind-recipes/issues/3).** Historical tests passed core cluster behavior, Ingress HTTP, LoadBalancer added-port traffic, and Gateway added-listener traffic. HTTP recovery failed after a Gateway proxy restart. This does not establish live acceptance of the module layout. See [historical evidence](compatibility.md#historical-terraform-results).

Upstream selects connectivity automatically. Explicitly setting `--enable-lb-port-mapping` or `--enable-lb-tunnel` disables automatic detection, even when set to false. This project sets neither flag and adds no tunnel privileges. A socket mount does not prove host interface access. Static Kind node mappings do not expose Envoy proxies. Direct container IP access depends on the platform.

Ingress translation can differ in wildcard-host and shared namespace TLS/listener behavior. See [tagged translation semantics](https://github.com/kubernetes-sigs/cloud-provider-kind/blob/v0.12.0/pkg/ingress/README.md). Gateway status alone does not prove HTTP recovery. The project does not cover experimental ExternalAuth, custom Envoy templates, arbitrary port mutation, tunnel activation, or non-Docker runtimes.

## Requirements

| Component | Constraint / target |
| --- | --- |
| OpenTofu | `~> 1.13.12` |
| Kind provider | `~> 0.13.0` |
| Docker provider | `~> 4.6.0` |
| Random provider | `~> 3.9.1` |
| Kubernetes node image | v1.37.0 |
| kubectl | 1.37 target |
| Host Kind CLI | v0.33.0 for custom image builds and tooling |

Only the installed selections were tested; constraints do not prove broad compatibility. The provider embeds Kind v0.33.0 and does not run the host CLI. The published node image supports amd64/arm64, but both architectures were not live-tested here. Remote daemons, rootless networking, and other host platforms are unverified. See [compatibility](compatibility.md).
