# kind-cluster-terraform

Reusable Terraform modules for local Kind (Kubernetes in Docker) development clusters. The repository root is a runnable single-cluster wrapper. This project is for development and testing, not production workloads.

**Breaking layout change:** resources now live in child modules. Existing state is **not safe for a blind apply**. There are no compatibility shims, moved blocks, or supported automatic state migration. Back up workloads and data, then use the prior configuration to destroy an approved disposable cluster before starting with fresh state. Expert, explicit state migration is outside the supported procedure. See [replacement safety](docs/user-guide.md#upgrade-or-replace-a-cluster).

## Choose a module

| Entry point | Responsibility |
| --- | --- |
| [`modules/kind-cluster`](modules/kind-cluster) | One Kind cluster, optional local image loads, and resource-derived outputs. Requires Kind and Random providers. |
| [`modules/cloud-provider-kind`](modules/cloud-provider-kind) | One daemon-wide cloud-provider-kind controller. Requires only the Docker provider. |
| Repository root | Configures providers, calls `module.cluster`, and optionally calls counted `module.cloud_provider` after the cluster. |

Child modules declare provider requirements but contain **no provider configuration blocks**. Configure providers in your calling root. There is no custom `local-exec` kubeconfig manipulation or short-name alias switching. The Kind provider can modify its dedicated kubeconfig during resource operations. Use the resource-derived canonical context explicitly.

### Reuse the cluster module

From a separate Terraform root, use the Git subdirectory source below. For reproducible use, append `?ref=<reviewed-release-tag>` after selecting a published release. Do not assume that an example tag already exists.

```hcl
terraform {
  required_version = "~> 1.15.0"
  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.13.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9.1"
    }
  }
}

provider "kind" {}
provider "random" {}

module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster"

  kind_cluster_name        = "dev"
  kind_cluster_config_path = pathexpand("~/.kube/kind-dev")
  worker_node_count        = 1
}

output "cluster_context" {
  value = module.cluster.cluster_context
}
output "kubeconfig_path" {
  value = module.cluster.kubeconfig_path
}
```

Each instance requires a **nonblank, dedicated kubeconfig file**. Use distinct cluster names and paths for multiple instances. Validation rejects blank paths but cannot prove ownership or prevent two callers from choosing the same file. Never use a shared personal kubeconfig as the module's dedicated file.

Examples: [basic](examples/basic), [multi-cluster](examples/multi-cluster), [networking](examples/networking), and [local-images](examples/local-images). These are independent Terraform roots. Each has its own state and must use its own kubeconfig paths.

### Add the optional controller

The controller is separate because it watches **all Kind clusters on one Docker daemon**. Deploy at most one controller module instance per daemon, not one per cluster. Separate state does not isolate its access. The container name is fixed as `cloud-provider-kind`.

```hcl
# Add kreuzwerker/docker ~> 4.6.0 to required_providers in this root.
provider "docker" {
  host = "unix:///var/run/docker.sock"
}

module "cloud_provider" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/cloud-provider-kind"

  docker_socket_path = "/var/run/docker.sock"
  depends_on         = [module.cluster]
}
```

The module owns uncounted `docker_image.cloud_provider` and `docker_container.cloud_provider` resources. `docker_socket_path` controls the host socket mount. It does not configure the Docker provider endpoint or the Kind provider endpoint. Socket access gives broad control over the daemon and host. Use a trusted, disposable Docker environment for networking acceptance.

## Run the root wrapper

Use this procedure only for a fresh checkout/state. For old state, follow the breaking-change procedure first. Install [the required tools](#requirements), then:

```bash
if [ ! -e terraform.tfvars ]; then
  cp terraform.tfvars.example terraform.tfvars
fi
# Review and edit terraform.tfvars. Do not overwrite an existing private file.
mkdir -p "$HOME/.kube"
terraform init -lockfile=readonly
terraform validate
make test-plan
terraform plan
# Only after reviewing and approving the new plan:
terraform apply
make status
```

Root defaults create one control-plane node and one worker, use `~/.kube/kind-terraform`, and disable the controller. `ingress_port_mappings = []` reserves no static host ports. `enable_ingress_lb` controls counted `module.cloud_provider`, which depends on `module.cluster`. **Enabling the controller alone no longer adds `-ing` to the cluster name and causes no name-driven cluster replacement.** Changes to node settings, including static port mappings, can still replace the cluster.

`terraform apply` asks for approval of a fresh plan. **`make up` and `make down` auto-approve** and can replace or destroy infrastructure. Do not use these targets to bypass review. Make overrides apply only to that invocation. Save recurring settings in private tfvars.

| Command | Effect |
| --- | --- |
| `make help` | List targets |
| `make status` | Inspect root outputs and the explicitly selected cluster |
| `make test-plan` | Mocked plans without private tfvars or live infrastructure |
| `make lint` | Formatting, validation, and TFLint |
| `make format` | Rewrite Terraform formatting; review the diff |
| `make test` / `make clean-test` | Apply/delete httpbin fixtures in the root-state development cluster |
| `make test-upgrade` | Create, replace, and destroy disposable infrastructure; requires approval and `RUN_CLUSTER_TESTS=1` |
| `make up` / `make down` | Auto-approved root apply/destroy |

Networking acceptance needs separate approval and daemon isolation. The [test guide](test/README.md) defines side effects and gates. Commands shown here are instructions, not evidence of a new live acceptance run.

## Cluster inputs

The child and root share these names and defaults, except for the required child kubeconfig path.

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

`enable_feature_gates` and `enable_runtime_config` are removed. Nonempty maps apply without enable flags. Empty maps mean no custom settings. Counts and ports must be whole numbers. Ports must be 1–65535; protocols accept TCP/UDP case-insensitively and are normalized to uppercase. Host port/protocol pairs must be unique.

Node image references require a tag and can include a registry port and an optional SHA-256 digest with 64 hexadecimal digits. The default is:

```text
kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5
```

Kubeadm patches use `kubeadm.k8s.io/v1beta4` name/value lists for extra arguments. Mounts expose host files to nodes; prefer read-only mounts. These settings are creation-time configuration, not in-place Kubernetes upgrades. See the [user guide](docs/user-guide.md#configure-kubernetes).

## Controller and root-only inputs

| Scope | Input | Default / behavior |
| --- | --- | --- |
| Controller child and root | `cloud_provider_kind_image` | `registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0`; nonblank |
| Controller child and root | `cloud_provider_kind_gateway_channel` | `standard`; also accepts `experimental` or `disabled` |
| Controller child only | `docker_socket_path` | `/var/run/docker.sock`; host socket mounted into the controller |
| Root only | `enable_ingress_lb` | `false`; controls whether to instantiate the controller child |
| Root only | `docker_host` | `unix:///var/run/docker.sock`; configures the root Docker provider only |

The standard channel enables Gateway API and bundled Ingress-to-Gateway translation. The experimental channel adds experimental resources/features. The disabled channel disables bundled Gateway/Ingress, but not LoadBalancer Services. No third-party Ingress controller is needed for the bundled workflow.

The modules do not provide general remote-Docker support. The Kind endpoint, Docker provider endpoint, and mounted socket are distinct concerns. Changing `docker_host` does not configure Kind or make the controller socket match that endpoint.

## Local application images

Build images in the same local Docker daemon before apply. Loading does not pull missing images. Use immutable, versioned tags, then set `local_images = ["myapp:dev-001"]`. Use `imagePullPolicy: Never` for strictly local workloads or `IfNotPresent` when registry fallback is intended.

Images load onto all nodes and reload after cluster replacement. Removing a load resource does not unload the image. Provider refresh accepts presence on any one node and does not compare a rebuilt local image ID. It is not full image drift reconciliation.

For an intentional reload of an already configured mutable tag in the root wrapper:

```bash
terraform plan -replace='module.cluster.kind_load.local_images["myapp:dev"]'
# After approval, review the fresh apply plan:
terraform apply -replace='module.cluster.kind_load.local_images["myapp:dev"]'
```

Use your caller's module address if different. Restart affected pods separately. See the [application walkthrough](docs/user-guide.md#load-local-application-images).

## Outputs and explicit context

The cluster child exposes `cluster_name`, `cluster_context`, and `kubeconfig_path`. The root forwards them. All three derive from the managed cluster resource. `cluster_context` is the provider's canonical context, normally `kind-<name>`, not a custom alias. `kubeconfig_path` is the expanded resource path.

```bash
KUBECONFIG_PATH=$(terraform output -raw kubeconfig_path) &&
CLUSTER_CONTEXT=$(terraform output -raw cluster_context) &&
kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" get nodes
```

Do not rely on current-context. The provider may change the dedicated file during create/delete; this project does not switch aliases or restore a previous current-context.

## Networking limits and known issue

**Full networking acceptance remains blocked by [Gateway issue #3](https://github.com/nmdra/kind-cluster-terraform/issues/3).** Historical tests passed core cluster behavior, Ingress HTTP, LoadBalancer added-port traffic, and Gateway added-listener traffic. Gateway proxy restart HTTP recovery failed. These are historical results, not new module-layout live acceptance. The failing assertion remains; no custom image or workaround is provided.

Upstream chooses connectivity automatically. Explicitly setting either `--enable-lb-port-mapping` or `--enable-lb-tunnel`, even to false, disables automatic detection. This project exposes neither flag and adds no tunnel privileges. A socket mount does not prove access to required host interfaces. Static Kind node mappings do **not** expose Envoy proxies. Use a discovered published host port only when the selected mode supplies one. Direct container IP reachability varies by platform.

Ingress translation can differ from other controllers in wildcard-host and shared namespace TLS/listener behavior. See [tagged translation semantics](https://github.com/kubernetes-sigs/cloud-provider-kind/blob/v0.12.0/pkg/ingress/README.md). Gateway status alone does not prove HTTP recovery. Experimental ExternalAuth, custom Envoy templates, arbitrary port mutation, tunnel activation, and non-Docker runtimes are not accepted capabilities of this project.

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

Constraints are intentionally unchanged because only installed selections were tested. This is not a broad compatibility claim. The provider embeds Kind v0.33.0 and does not execute the host CLI. Updating the host CLI alone does not upgrade it. The node image publishes amd64/arm64 images; that is not evidence of live tests on both architectures. Remote daemons, rootless networking, and other host platforms are unverified. See [compatibility and historical evidence](docs/compatibility.md).

## Safety and further documentation

Cluster replacement destroys workloads and node-local data. Terraform state backups do not back up Kubernetes data. Back up manifests, Helm values, and persistent data outside the cluster before approved replacement or destruction. State, kubeconfig, plans, tfvars, and diagnostic exports can contain credentials. Store them outside Git in access-controlled durable storage.

Reverting Git or restoring state does not restore deleted workloads or provide an in-place Kubernetes downgrade. Do not use Docker prune, blanket container removal, or another checkout's state as cleanup.

- [User guide](docs/user-guide.md): first use, contexts, images, networking, replacement, and cleanup
- [Compatibility](docs/compatibility.md): target matrix versus historical live results
- [Release procedure](docs/releases.md): semantic versions, breaking releases, and reviewed tags
- [Test guide](test/README.md): approvals, static checks, live tests, diagnostics, and historical evidence
- [Root input example](terraform.tfvars.example)
- [Kind v0.33.0](https://github.com/kubernetes-sigs/kind/releases/tag/v0.33.0)
- [Kind provider 0.13.0](https://registry.terraform.io/providers/tehcyx/kind/0.13.0/docs)
- [cloud-provider-kind v0.12.0](https://github.com/kubernetes-sigs/cloud-provider-kind/releases/tag/v0.12.0)
