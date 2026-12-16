# Runnable module recipes

Each directory is a separate Terraform root. Each root has its own state, a distinct cluster name, and a dedicated kubeconfig path. Run commands from the selected recipe directory, not the repository root. Do not share state or reuse kubeconfig paths between recipes or concurrent copies.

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

## Module sources

All recipes download modules through Git subdirectory sources:

```hcl
# Cluster module
source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=main"

# Shared controller, used only by the networking recipe
source = "git::https://github.com/nmdra/kind-recipes.git//modules/cloud-provider-kind?ref=main"
```

The `//modules/...` part selects a directory inside the Git repository. The `?ref=main` part selects the current branch until a compatible release tag is published. It is not an immutable version pin. The existing `v0.1.0` tag is older than these modules. Do not use it for these sources.

After you publish a reviewed release, replace `main` in every source with that tag and rerun `terraform init`. Use the same ref for the cluster and controller modules. Module source strings must be literal values, not Terraform variables. Git and access to GitHub are required during initialization.

Terraform can cache downloaded module code in `.terraform/`. The provider lockfile does not lock Git modules. An recipe with a Git module source does not use edits in your local `modules/` directory. You must publish those edits at the selected ref. The repository root wrapper still uses local module sources. Review module and provider updates separately before applying. TFLint reports `terraform_module_pinned_source` warnings for these temporary branch refs. Replace them with the published release tag to resolve the warnings; do not disable the rule.

## Requirements

- Terraform `~> 1.15.0`, Kind provider `~> 0.13.0`, and Random provider `~> 3.9.1`.
- The networking recipe also requires Docker provider `~> 4.6.0`.
- A trusted local Docker daemon with enough capacity for the chosen topology.
- kubectl compatible with the selected Kubernetes server version. The default node image is Kubernetes 1.37. The kubernetes-1.38 recipe requires a node image built from v1.38 release binaries because Kind publishes no v1.38 image.
- Host Kind CLI v0.33.0 for custom node-image builds. It is not used by the Terraform provider to create clusters.
- Create the kubeconfig parent directory, normally `mkdir -p "$HOME/.kube"`.
- Network access for any images or release artifacts that are not already available locally.

Recipes configure providers in their calling root. The reusable child modules contain no provider configuration blocks. Normal initialization can download providers. It writes local metadata and a lockfile. It does not create clusters. Review and keep each deployment root's lockfile for reproducible use.

## Run and verify safely

Read the chosen README before you create a plan. Use fresh state. Run formatting and validation. Review `terraform plan`. Apply only after approval. A real plan is not a mock. You must build images and apply application manifests as explicit manual steps. Terraform provisioners do not run these steps.

Use `cluster_context` and `kubeconfig_path` outputs for all kubectl commands. The modules do not create short-name aliases or run custom context-switching commands. The provider can still modify its dedicated kubeconfig. Keep kubeconfig files and state private.

Only the networking recipe creates cloud-provider-kind. This shared controller has a fixed container name and operates across the Docker daemon. It must have one owner per Docker daemon. An existing controller can watch clusters created by any recipe. Static NodePort mappings do not publish the controller's Envoy proxies.

Never apply a second copy with the same cluster name, kubeconfig path, or conflicting host ports. Changes to node configuration and images can replace clusters. Cluster replacement and destruction delete workloads and node-local data. A local HA topology does not protect against Docker-host failure.

## Cleanup and evidence

Run `terraform plan -destroy` from the directory and state that own the recipe. Destroy only after approval and after you save required data. Follow the recipe-specific fixture cleanup instructions as well.

Formatting, validation, and mock plans do not prove live Kubernetes behavior. See [compatibility and verification guidance](../docs/compatibility.md) for version limits, controller-based networking limits, static checks, and historical acceptance. Local test scripts are not distributed with the repository. This documentation does not imply that anyone ran the new recipes in a live environment.
