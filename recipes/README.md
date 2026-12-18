# Runnable module recipes

Each directory is a separate OpenTofu root. Each root has its own state, a distinct cluster name, a dedicated kubeconfig path, and a committed provider lockfile. Run commands from the selected recipe directory, or use the shared `make recipe-*` targets from the repository root. Do not share state or reuse kubeconfig paths between recipes or concurrent copies.

Copy the whole recipe directory, not only `main.tofu`. Some recipes reference adjacent assets relative to `path.module`:

- `recipes/host-mounts/config/` is mounted into nodes and can be overridden with `host_config_path`.
- `recipes/nodeport/application.yaml` is the optional NodePort manifest.
- `recipes/kubernetes-1.38/` and `recipes/kubernetes-alpha/` expect you to build and tag a local node image before applying.
- `recipes/local-images/` expects each image named in `local_images` to exist in local Docker before applying.

## Choose an recipe

| Recipe | Purpose |
| --- | --- |
| [basic](basic) | One control-plane node and one worker node |
| [single-node](single-node) | One control-plane node and no worker nodes |
| [multi-cluster](multi-cluster) | Multiple module instances with for_each and separate dedicated kubeconfig paths |
| [feature-gates](feature-gates) | Version-specific feature gates and API runtime configuration |
| [node-labels](node-labels) | Kubeadm patches for both initial and joining nodes |
| [host-mounts](host-mounts) | Read-only host configuration mounted into nodes |
| [ha-cluster](ha-cluster) | Three control-plane nodes and two worker nodes on one Docker host |
| [nodeport](nodeport) | Optional HTTP application exposed through a static host port |
| [networking](networking) | One shared cloud-provider-kind controller for the Docker daemon |
| [local-images](local-images) | Load prebuilt local application images |
| [kubernetes-alpha](kubernetes-alpha) | Build a node image from published alpha binaries or a pinned source checkout |
| [kubernetes-1.38](kubernetes-1.38) | Kubernetes 1.38 node image with EvictionRequest, dynamic volumes, dynamic containers, and CompositePodGroup enabled |

Each recipe's README documents its main variables. Shared overrides are available on the cluster recipes: `cluster_name` (default `example-<recipe>`), `kubeconfig_path` (null derives `~/.kube/kind-<cluster_name>`), and `kind_cluster_node_image` where a custom image is used. `multi-cluster` uses a `clusters` map; `host-mounts` adds `host_config_path`; `nodeport` adds `host_port`; `networking` adds `http_host_port`, `https_host_port`, and `docker_host`; and image recipes expose `local_images` / `kind_cluster_node_image` / `feature_gates` / `runtime_config` as applicable. Override values with `TF_VAR_*`, `-var`, or a private `terraform.tfvars`; defaults preserve the original cluster names, paths, and ports.

## Module sources

All recipes use Git subdirectory module sources pinned to the planned `v0.2.0` release tag:

```hcl
# Cluster module
source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=v0.2.0"

# Shared controller, used only by the networking recipe
source = "git::https://github.com/nmdra/kind-recipes.git//modules/cloud-provider-kind?ref=v0.2.0"
```

The `//modules/...` part selects a directory inside the Git repository. The `?ref=v0.2.0` part selects an immutable release tag. Tag publication is a separate reviewed release step; until `v0.2.0` is published from the reviewed release commit, standalone GitHub initialization will not resolve that tag. CI and local branch validation use the tracked `scripts/validate-recipes.sh` script, which copies each recipe to a temporary directory and substitutes its remote module sources with the repository's local `modules/` paths. Do not replace pinned sources with `?ref=main` in tracked recipes or documentation.

OpenTofu can cache downloaded module code in `.terraform/`. The provider lockfile does not lock Git modules. A recipe with a Git module source does not use edits in your local `modules/` directory unless you publish them at the selected tag or use the local validation script. The repository root wrapper uses local module sources. Review module and provider updates separately before applying. Module source strings must be literal values, not OpenTofu variables. Git and access to GitHub are required during initialization from GitHub.

Provider lockfiles are committed per recipe root. Reusable modules have no lockfiles. Initialize recipes with the committed lockfile:

```bash
tofu init -backend=false -lockfile=readonly
```

## Requirements

- OpenTofu `~> 1.13.12`, Kind provider `~> 0.13.0`, and Random provider `~> 3.9.1`.
- The networking recipe also requires Docker provider `~> 4.6.0`.
- A trusted local Docker daemon with enough capacity for the chosen topology. Local Unix sockets are required for the controller; remote Docker daemons are unsupported.
- kubectl compatible with the selected Kubernetes server version. The default node image is Kubernetes 1.37. The kubernetes-1.38 recipe requires a node image built from v1.38 release binaries because Kind publishes no v1.38 image.
- Host Kind CLI v0.33.0 for custom node-image builds. It is not used by the OpenTofu provider to create clusters.
- Create the kubeconfig parent directory, normally `mkdir -p "$HOME/.kube"`.
- Network access for any images or release artifacts that are not already available locally.

Recipes configure providers in their calling root. The reusable child modules contain no provider configuration blocks. Normal initialization can download providers. It writes local metadata and verifies the committed lockfile. It does not create clusters.

## Run and verify safely

Read the chosen README before you create a plan. Use fresh state. Run formatting and validation. Review `tofu plan`. Apply only after approval. A real plan is not a mock. You must build images and apply application manifests as explicit manual steps. OpenTofu provisioners do not run these steps.

From the repository root, the shared recipe targets wrap `tofu -chdir=recipes/$(RECIPE)`:

```bash
make recipe-init RECIPE=basic
make recipe-plan RECIPE=basic
make recipe-apply RECIPE=basic
make recipe-status RECIPE=basic
make recipe-plan-destroy RECIPE=basic
make recipe-destroy RECIPE=basic
```

`recipe-apply` and `recipe-destroy` show the plan and require approval by default. Add `AUTO_APPROVE=1` only for an intentional unattended run. The `RECIPE` value is required. Recipe targets use the same `TOFU` binary override as root targets. `recipe-status` reads the cluster context and kubeconfig from the selected recipe's state and rejects recipes like `multi-cluster` that do not expose a single `cluster_context`/`kubeconfig_path` pair.

Use `cluster_context` and `kubeconfig_path` outputs for all kubectl commands. The modules do not create short-name aliases or run custom context-switching commands. The provider can still modify its dedicated kubeconfig. Keep kubeconfig files and state private.

Only the networking recipe creates cloud-provider-kind. This shared controller defaults to the container name `cloud-provider-kind` and operates across the Docker daemon. It must have one owner per Docker daemon. An existing controller can watch clusters created by any recipe. Static NodePort mappings do not publish the controller's Envoy proxies.

Never apply a second copy with the same cluster name, kubeconfig path, or conflicting host ports. Changes to node configuration and images can replace clusters. Cluster replacement and destruction delete workloads and node-local data. A local HA topology does not protect against Docker-host failure.

## Cleanup and evidence

Run `tofu plan -destroy` from the directory and state that own the recipe, or run `make recipe-plan-destroy RECIPE=<name>` then `make recipe-destroy RECIPE=<name>`. Destroy only after approval and after you save required data. Follow the recipe-specific fixture cleanup instructions as well.

Formatting, validation, and mock plans do not prove live Kubernetes behavior. See [compatibility and verification guidance](../docs/compatibility.md) for version limits, controller-based networking limits, static checks, and historical acceptance. Tracked mock-provider tests live in [`tests/`](../tests), and CI validates recipes against the current local modules. This documentation does not imply that anyone ran the new recipes in a live environment.
