# Runnable module recipes

Each directory is a separate OpenTofu root with its own state, cluster name, kubeconfig path, and committed provider lockfile. Run commands from the recipe directory, or use `make recipe-*` from the repository root. Do not share state or kubeconfig paths between recipes or concurrent copies.

Copy the whole recipe directory, not just `main.tofu`. Some recipes use adjacent assets: `host-mounts/config/`, `nodeport/application.yaml`, and the image workflows for `kubernetes-1.38`, `kubernetes-alpha`, and `local-images`.

## Choose a recipe

| Recipe | Purpose |
| --- | --- |
| [basic](basic) | One control-plane node and one worker |
| [single-node](single-node) | One control-plane node, no workers |
| [multi-cluster](multi-cluster) | Multiple clusters with `for_each` and dedicated kubeconfigs |
| [feature-gates](feature-gates) | Kubernetes 1.37 feature gates and API runtime configuration |
| [node-labels](node-labels) | Kubeadm patches for initial and joining nodes |
| [host-mounts](host-mounts) | Read-only host config mounted into nodes |
| [ha-cluster](ha-cluster) | Three control-plane nodes and two workers on one Docker host |
| [nodeport](nodeport) | Optional HTTP application on a static host port |
| [networking](networking) | One shared cloud-provider-kind controller per Docker daemon |
| [local-images](local-images) | Load prebuilt local images |
| [kubernetes-alpha](kubernetes-alpha) | Build a node image from alpha binaries or a pinned source checkout |
| [kubernetes-1.38](kubernetes-1.38) | Kubernetes 1.38 image with eviction, dynamic volume/container, and CompositePodGroup features |

## Overrides

Cluster recipes expose:

- `cluster_name`, default `example-<recipe>`
- `kubeconfig_path`, default `null` to derive `~/.kube/kind-<cluster_name>`
- `kind_cluster_node_image` where a custom image is used

Recipe-specific inputs: `multi-cluster` uses a `clusters` map; `host-mounts` adds `host_config_path`; `nodeport` adds `host_port`; `networking` adds `http_host_port`, `https_host_port`, and `docker_host`; image and experimental recipes expose `local_images`, `kind_cluster_node_image`, `feature_gates`, and `runtime_config` as applicable.

Set overrides with `TF_VAR_*`, `-var`, or a private `terraform.tfvars`. Defaults preserve the original names, paths, and ports.

## Module sources

Recipes pin Git subdirectory sources to the published `v0.2.0` tag:

```hcl
source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=v0.2.0"

# networking recipe only
source = "git::https://github.com/nmdra/kind-recipes.git//modules/cloud-provider-kind?ref=v0.2.0"
```

`//modules/...` selects the subdirectory; `?ref=v0.2.0` selects an immutable tag. Do not replace it with `?ref=main`.

`scripts/validate-recipes.sh` validates recipes against local modules. It copies each recipe to a temp directory, substitutes the pinned Git source with local `modules/` paths, and runs init and validate without applying. CI uses the same script. OpenTofu may cache module code in `.terraform/`; provider lockfiles do not lock Git modules. Local edits to `modules/` do not affect a recipe using a Git source unless you use the validation script or publish a new tag. The root wrapper uses local module paths. Module sources must be literal strings.

Provider lockfiles are committed per recipe; modules have none. Initialize with:

```bash
tofu init -backend=false -lockfile=readonly
```

## Requirements

- OpenTofu `~> 1.13.12`, Kind provider `~> 0.13.0`, Random provider `~> 3.9.1`; `networking` also needs Docker provider `~> 4.6.0`.
- Local Docker daemon with capacity for the topology. The controller requires a local Unix socket; remote Docker is unsupported.
- kubectl matching the Kubernetes server version. Default image is 1.37; `kubernetes-1.38` requires building a v1.38 node image.
- Host Kind CLI v0.33.0 for custom node builds. The provider does not use it to create clusters.
- Kubeconfig parent directory, usually `mkdir -p "$HOME/.kube"`.
- Network access for missing images or release artifacts.

Recipes configure providers in their calling root; child modules have no provider blocks. Initialization can download providers and writes local metadata, but creates no clusters.

## Run and verify safely

Read the recipe README first. Use fresh state, format, validate, and review `tofu plan` before applying. A real plan is actual infrastructure, not a mock. Building images and applying manifests are manual steps; OpenTofu does not run them.

From the repository root:

```bash
make recipe-init RECIPE=basic
make recipe-plan RECIPE=basic
make recipe-apply RECIPE=basic
make recipe-status RECIPE=basic
make recipe-plan-destroy RECIPE=basic
make recipe-destroy RECIPE=basic
```

`recipe-apply` and `recipe-destroy` prompt unless `AUTO_APPROVE=1`; use that only for intentional unattended runs. `RECIPE` is required. Recipe targets honor the same `TOFU` override as root targets. `recipe-status` reads the context and kubeconfig from state and rejects recipes without a single pair, such as `multi-cluster`.

Use `cluster_context` and `kubeconfig_path` outputs for kubectl. The modules create no aliases or context-switching commands, but the provider can modify its dedicated kubeconfig. Keep kubeconfigs and state private.

Only `networking` creates cloud-provider-kind. The controller runs once per Docker daemon and can watch clusters from any recipe. Static NodePort mappings do not publish Envoy proxies.

Never apply a second copy with the same cluster name, kubeconfig path, or conflicting ports. Node configuration and image changes can replace clusters and delete workloads and node-local data. Local HA does not protect against Docker-host failure.

## Cleanup and evidence

Review and destroy only from the directory/state that owns the recipe:

```bash
make recipe-plan-destroy RECIPE=<name>
make recipe-destroy RECIPE=<name>
```

Save required data first and follow recipe-specific cleanup. Formatting, validation, and mock plans do not prove live behavior. See [compatibility and verification](../docs/compatibility.md), [`tests/`](../tests), and CI. The new recipes have not been live-tested as a set.
