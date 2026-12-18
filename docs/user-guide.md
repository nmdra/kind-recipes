# User guide

This guide covers the root wrapper for one local development cluster. The reusable modules are in `modules/kind-cluster` and `modules/cloud-provider-kind`. Run commands from the repository root unless noted. Do not use this configuration for production.

- [Repository layout](#repository-layout)
- [Convenience commands](#convenience-commands)
- [Prerequisites](#prerequisites)
- [Create your first cluster](#create-your-first-cluster)
- [Select and inspect the cluster](#select-and-inspect-the-cluster)
- [Change configuration safely](#change-configuration-safely)
- [Load local application images](#load-local-application-images)
- [Build a custom node image](#build-a-custom-node-image)
- [Enable networking](#enable-networking)
- [Configure Kubernetes](#configure-kubernetes)
- [Migrate from Terraform to OpenTofu](#migrate-from-terraform-to-opentofu)
- [Upgrade or replace a cluster](#upgrade-or-replace-a-cluster)
- [Troubleshooting](#troubleshooting)
- [Clean up](#clean-up)

See the [configuration reference](reference.md), [recipe index](../recipes/README.md), [compatibility notes](compatibility.md), and [release policy](releases.md). Configure providers in the calling root. Each cluster needs a distinct name and dedicated kubeconfig path. The child module requires `kind_cluster_config_path`; the root defaults to `~/.kube/kind-terraform`. Validation cannot detect kubeconfig path conflicts between clusters.

## Repository layout

```text
config/             Sample root configuration
docs/               User guide, reference, compatibility, releases
recipes/            Independent single-file OpenTofu roots
modules/
  kind-cluster/     One Kind cluster and optional local images
  cloud-provider-kind/  One shared controller per Docker daemon
main.tofu           Root wrapper
variables.tofu      Root inputs
outputs.tofu        Root outputs
providers.tofu      Root provider configuration
versions.tofu       OpenTofu and provider requirements
Makefile            Root convenience commands
tests/              Mock-provider OpenTofu tests
scripts/            Recipe validation helper
```

Each recipe keeps requirements, providers, variables, module calls, and outputs in one annotated `main.tofu`. The root keeps separate `.tofu` files; reusable modules use their existing implementation layout.

The root declares pass-through input types and delegates defaults and validation to the child modules. An omitted value or `null` selects the child default. The root keeps its own defaults for kubeconfig path, controller enablement, and Docker endpoint.

OpenTofu keeps legacy names: `terraform {}` blocks, `terraform.tfvars`, `terraform.tfstate`, `.terraform.lock.hcl`, and `.terraform/`. Configuration files use `.tofu`, which Terraform cannot read. Private tfvars, state, backups, and `.terraform/` stay local and ignored. Tracked tests live in `tests/` and run with `tofu test` without Docker or Kubernetes.

## Convenience commands

| Command | Effect |
| --- | --- |
| `make help` | List targets |
| `make init` / `make validate` | Initialize or validate the root |
| `make plan` / `make plan-destroy` | Show the root plan |
| `make status` | Inspect the cluster through explicit outputs |
| `make check` | Check formatting and validation; `make lint` is an alias without TFLint |
| `make format` | Rewrite OpenTofu formatting |
| `make build-node-image` | Build a node image from Kubernetes release binaries |
| `make apply` / `make destroy` | Apply/destroy the root; prompts unless `AUTO_APPROVE=1` |
| `make up` / `make down` | Interactive apply/destroy aliases |
| `make recipe-init RECIPE=<name>` | Initialize a recipe with its lockfile |
| `make recipe-plan RECIPE=<name>` | Show a recipe plan |
| `make recipe-apply RECIPE=<name>` | Apply a recipe; prompts unless `AUTO_APPROVE=1` |
| `make recipe-status RECIPE=<name>` | Inspect a single-cluster recipe |
| `make recipe-plan-destroy RECIPE=<name>` | Show a recipe destruction plan |
| `make recipe-destroy RECIPE=<name>` | Destroy a recipe; prompts unless `AUTO_APPROVE=1` |

`RECIPE` is required and must name a directory under `recipes/`. Recipe targets run `tofu -chdir=recipes/$(RECIPE)` and honor the same `TOFU` override and approval behavior as root targets. Only `AUTO_APPROVE=1` skips approval; use it only for intentional unattended runs. Static checks use `tofu fmt` and `tofu validate`. Tracked mock tests run with `tofu test`, and `scripts/validate-recipes.sh` validates all recipes against local modules with `-lockfile=readonly`.

## Prerequisites

| Component | Requirement |
| --- | --- |
| OpenTofu | 1.13.x; configuration requires `~> 1.13.12` |
| Docker | Local daemon with a local Unix socket; default `/var/run/docker.sock` |
| kubectl | 1.37 target for Kubernetes 1.37 |
| Host Kind CLI | v0.33.0 for custom node builds; the provider uses embedded Kind |
| Make | Optional |

OpenTofu installs Kind 0.13.0, Docker 4.6.0, and Random 3.9.1. The Kind provider embeds Kind v0.33.0; the host CLI does not change it.

```bash
tofu version
docker info
kubectl version --client
kind version  # custom node builds
make help
```

The node image supports amd64 and arm64. Historical live tests ran on Linux amd64 with kubectl 1.36.4 and host Kind 0.32.0. Other platforms, remote Docker daemons, and rootless networking are unverified.

Docker socket access gives broad host control. Do not expose it to untrusted workloads. `docker_host` configures the Docker provider. When `enable_ingress_lb = true`, the root derives the controller socket by stripping `unix://`; both must point to the same local daemon. For Docker Desktop or rootless Docker, use its Unix socket, for example `unix:///run/user/1000/docker.sock`. Remote TCP/SSH endpoints fail controller validation. With the controller disabled, the root passes a placeholder so remote provider settings can still validate for other uses.

## Create your first cluster

Use a fresh checkout with no existing state. If the checkout already manages a cluster, follow [Upgrade or replace a cluster](#upgrade-or-replace-a-cluster).

```bash
if [ ! -e terraform.tfvars ]; then
  cp config/terraform.tfvars.example terraform.tfvars
fi
# Edit terraform.tfvars as described below.
mkdir -p "$HOME/.kube"
tofu init -lockfile=readonly
tofu fmt -check -recursive
tofu validate
tofu plan
# Apply only after reviewing and approving the plan:
tofu apply
make status
```

Before planning, set a dedicated kubeconfig path and keep the digest-pinned v1.37.0 node image. A small starting variable set:

```hcl
kind_cluster_name        = "dev"
kind_cluster_config_path = "~/.kube/kind-terraform-dev"
control_plane_node_count = 1
worker_node_count        = 1
enable_ingress_lb        = false
ingress_port_mappings    = []
```

`feature_gates` and `runtime_config` apply directly; the old enable flags are removed. `ingress_port_mappings` defaults to `[]`, so no static host ports are reserved. Counts must be whole numbers. Ports must be whole numbers from 1 to 65535; protocols accept TCP/UDP case-insensitively and are converted to uppercase. Each host port/protocol pair must be unique.

Initialization downloads providers and verifies the lockfile without creating a cluster. Tracked mock tests run with `tofu test`; `./scripts/validate-recipes.sh` validates recipes against local modules without applying. TFLint is not used.

`tofu apply` and `make up` prompt for approval. Use `tofu plan` or `make plan` first. If a plan includes unexpected destruction or replacement, stop. Do not run `tofu init -upgrade` just to hide a lockfile mismatch.

Read outputs with `tofu output` or `make status`. Do not assume your shell's `KUBECONFIG` points at the dedicated file.

## Select and inspect the cluster

The root forwards `cluster_name`, `cluster_context`, and `kubeconfig_path` from `module.cluster`. The provider sets the canonical context, normally `kind-<name>`; the project adds no alias or `-ing` suffix. The provider can modify the dedicated kubeconfig during resource operations.

```bash
KUBECONFIG_PATH=$(tofu output -raw kubeconfig_path)
CLUSTER_CONTEXT=$(tofu output -raw cluster_context)
kube() {
  if [ -z "${KUBECONFIG_PATH:-}" ] || [ ! -f "$KUBECONFIG_PATH" ] ||
     [ -z "${CLUSTER_CONTEXT:-}" ]; then
    printf 'Missing OpenTofu kubeconfig/context output. Stop and inspect state.\n' >&2
    return 1
  fi
  kubectl --kubeconfig="$KUBECONFIG_PATH" --context="$CLUSTER_CONTEXT" \
    --request-timeout=15s "$@"
}
kube config get-contexts
kube get nodes -o wide
kube get --raw /version
kube get pods -A
```

Load both outputs again after changing the cluster name or kubeconfig path. The helper does not rely on `current-context`. Do not use a guessed context in automation.

## Change configuration safely

Keep regular settings in `terraform.tfvars` (ignored by Git). If a plan differs from defaults, check `*.auto.tfvars`, `TF_VAR_*` environment variables, and `-var` options. A private value can still select an older image after a repository update.

For each change: edit the input, run `tofu validate` and `tofu plan`, review replacement/deletion actions, back up workloads if the cluster will be replaced, then run `tofu apply`.

Node count, image, kubeadm patch, mount, and Kind configuration changes do not upgrade Kubernetes in place. They can replace the cluster and delete workloads and node-local data.

Make overrides are temporary: `make up WORKER_NODE_COUNT=2` is not saved and a later apply can revert it. Prefer saved configuration. `control_plane_node_count = 3` gives a development HA topology, not production availability.

## Load local application images

Application images are separate from the node image.

1. Build with a unique tag in the same local Docker daemon:

   ```bash
   docker build -t myapp:dev-001 /absolute/path/to/myapp
   docker image inspect myapp:dev-001 --format '{{.Id}}'
   ```

2. Add it to `terraform.tfvars`:

   ```hcl
   local_images = ["myapp:dev-001"]
   ```

3. Run `tofu plan`, then `tofu apply`.
4. Use the tag in your workload. Set `imagePullPolicy: Never` for strictly local images or `IfNotPresent` for registry fallback.
5. Inspect with the `kube` helper, for example `kube get pods -A`.

The provider loads images onto all nodes but does not pull missing images. After a same-name cluster replacement it loads them again. Removing an entry leaves the image on the nodes.

Use a new tag for each build. Provider refresh does not compare rebuilt image IDs; it accepts an image present on any node. To reload an existing tag intentionally, review and approve:

```bash
tofu plan -replace='module.cluster.kind_load.local_images["myapp:dev"]'
tofu apply -replace='module.cluster.kind_load.local_images["myapp:dev"]'
```

Replace the key with your tag. Restart affected pods separately; do not replace the whole cluster to reload an image.

## Build a custom node image

```bash
make build-node-image KUBERNETES_VERSION=v1.37.0 IMAGE_NAME=kindest/node:v1.37.0-local
```

This downloads release artifacts and builds a local Docker image; it does not update the cluster. Set the result in `terraform.tfvars`:

```hcl
kind_cluster_node_image = "kindest/node:v1.37.0-local"
```

Review the replacement plan and back up first. Do not append a published digest to a different local build.

## Enable networking

Enabling `enable_ingress_lb` alone no longer changes the cluster name or causes name-driven replacement. It creates counted `module.cloud_provider` depending on `module.cluster`. Node settings, including `ingress_port_mappings`, can still replace the cluster.

```hcl
enable_ingress_lb                   = true
docker_host                         = "unix:///var/run/docker.sock"
cloud_provider_kind_image           = "registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0"
cloud_provider_kind_gateway_channel = "standard"
```

The controller module requires only the Docker provider. It owns uncounted `docker_image.cloud_provider` and `docker_container.cloud_provider` resources. The container defaults to `cloud-provider-kind` and can be renamed with `container_name`; outputs expose `container_name` and `container_id`.

Run at most one controller per Docker daemon; it watches all Kind clusters on that daemon and installs Gateway CRDs. Separate state does not isolate daemon access. Do not take over a controller owned by another checkout.

`docker_host` configures the Docker provider and supplies the controller socket path when `enable_ingress_lb = true`. Enabling the controller with a remote endpoint fails validation. In a custom root, keep `docker_host` and `docker_socket_path` aligned. The [networking recipe](../recipes/networking/README.md) derives the same socket from its `docker_host` variable.

| Channel | Behavior |
| --- | --- |
| `standard` | Standard Gateway API and bundled Ingress translation |
| `experimental` | Experimental Gateway resources/features and bundled Ingress; not live-tested here |
| `disabled` | No bundled Gateway/Ingress controller; LoadBalancer Services remain separate |

After an approved apply, load the outputs again and check readiness:

```bash
make status
kube get gatewayclass
kube get crd gateways.gateway.networking.k8s.io httproutes.gateway.networking.k8s.io
docker logs --tail 100 cloud-provider-kind
```

Use the [networking recipe](../recipes/networking/README.md) for the shared controller and the [NodePort recipe](../recipes/nodeport/README.md) for a controller-free HTTP example.

Wait for an assigned Gateway address and current-generation Accepted/Programmed conditions before testing traffic. Status alone does not prove routing. Do not send requests to guessed endpoints.

If direct proxy IPs are unreachable, use a discovered published host port only when the selected connectivity mode provides one. Static control-plane mappings do not expose Envoy proxies. No port-mapping/tunnel flags or extra privileges are configured; either upstream connectivity flag disables automatic detection even when set to false.

### Known Gateway restart limitation

[Issue #3](https://github.com/nmdra/kind-recipes/issues/3) records failed HTTP recovery after a Gateway proxy container restart. Ingress traffic, LoadBalancer added-port traffic, and Gateway added-listener traffic passed; full networking acceptance did not.

The v0.12.0 source installs Pod/Service routes for new containers but skips setup for existing running containers. Route loss after restart is a suspected cause supported by saved logs, not a confirmed root cause or known upstream fix.

No custom controller image or automatic workaround is provided. Future acceptance runs must keep an explicit HTTP recovery check.

## Configure Kubernetes

Set maps directly; `enable_feature_gates` and `enable_runtime_config` no longer exist:

```hcl
feature_gates = {
  GenericWorkload = true
}
runtime_config = {
  "scheduling.k8s.io/v1beta1" = "true"
}
```

After an approved replacement, verify discovery with `kube get --raw /apis/scheduling.k8s.io/v1beta1`. Kubernetes 1.37 does not serve the old scheduling `v1alpha1` example. `GangScheduling` is not a 1.37 gate; `OpportunisticBatching` is on by default.

Use kubeadm v1beta4 name/value lists for `extraArgs` and `kubeletExtraArgs`. Include both InitConfiguration and JoinConfiguration patches when a label must reach every node role. See [the template](../config/terraform.tfvars.example) for examples.

`extra_mounts` applies to all configured node roles. Use absolute host paths that exist on the Docker host and prefer `read_only = true`. Do not mount a credentials directory just for convenience.

## Migrate from Terraform to OpenTofu

OpenTofu `~> 1.13.12` uses `.tofu` files, which Terraform cannot read. Treat the switch as a deliberate migration and keep backups.

1. **Back up before switching.** With the existing Terraform checkout:

   ```bash
   umask 077
   BACKUP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/kind-tofu-migration.XXXXXXXX")
   for file in terraform.tfstate terraform.tfstate.backup .terraform.lock.hcl terraform.tfvars; do
     if [ -e "$file" ]; then
       cp -- "$file" "$BACKUP_DIR/"
     fi
   done
   git rev-parse HEAD > "$BACKUP_DIR/previous-commit"
   printf 'Secure migration backup directory: %s\n' "$BACKUP_DIR"
   ```

   Move backups to secure durable storage. Do not commit state, lockfile backups, tfvars, or credentials.

2. **Update the checkout and review the lockfile.** Compare with `git diff "$(cat "$BACKUP_DIR/previous-commit")" -- .terraform.lock.hcl`. Registry host and checksum changes are expected. Provider selections must remain Kind 0.13.0, Docker 4.6.0, and Random 3.9.1. Initialize with `tofu init -backend=false -lockfile=readonly`.

3. **Confirm a no-change plan.** Use the same private inputs and review `tofu plan`; the first plan against existing state should show no infrastructure changes. Do not apply during verification. `make plan`, `tofu test`, and `./scripts/validate-recipes.sh` do not apply changes.

4. **Know rollback limits.** Saved plans are not interchangeable between Terraform and OpenTofu. If OpenTofu has not written state, restore the previous commit, backup, lockfile, and tool. If it has written state, restore the pre-migration state and matching lockfile before running Terraform again.

5. **Review command changes.** `make up`, `make down`, `make apply`, `make destroy`, and recipe apply/destroy targets prompt unless `AUTO_APPROVE=1`. TFLint is removed; use `make check`. Legacy names such as `terraform {}`, `terraform.tfvars`, `TF_VAR_*`, `terraform.tfstate`, `.terraform.lock.hcl`, and `.terraform/` remain unchanged.

The [breaking module-layout procedure](#upgrade-or-replace-a-cluster) still applies if your state predates the reusable modules.

## Upgrade or replace a cluster

### Breaking module layout: existing state

Do not blindly apply this layout to old state. Resource addresses and inputs changed: the root now owns `module.cluster` and optional counted `module.cloud_provider`, feature/runtime enable flags are removed, ingress mappings default to empty, kubeconfig defaults are dedicated, and cluster names no longer gain `-ing`. There are no moved blocks or compatibility shims.

Supported procedure for disposable development clusters:

1. Keep the prior configuration and matching state/provider selections available to inspect cluster and controller ownership.
2. Back up state, kubeconfig, workload definitions, and persistent data outside the cluster and repository. A state backup is not a workload backup.
3. With the prior configuration, review `tofu plan -destroy`. Destroy only after explicit approval and only the intended cluster and owned controller.
4. Confirm cleanup. Keep old state and backups. Use a fresh checkout/state for the new layout; do not abandon running resources.
5. Remove obsolete private enable flags, review the new defaults and paths, then follow [Create your first cluster](#create-your-first-cluster). Restore workloads/data after the new cluster is ready.

If destruction is unacceptable, stop. Explicit state migration needs separate ownership review, planning, and approval; this guide provides no automatic recipe. Git rollback or restored state cannot recover deleted workloads.

### Later replacements within the new layout

Git or lockfile changes do not upgrade a running cluster. Applying a changed node image destroys and recreates the cluster.

1. Identify the target with `tofu output` and `make status`. Check private overrides and do not overwrite your variables file.
2. Make secure backups outside the repository:

   ```bash
   umask 077
   BACKUP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/kind-upgrade-backup.XXXXXXXX")
   tofu state pull > "$BACKUP_DIR/state-before-upgrade.json"
   KUBECONFIG_PATH=$(tofu output -raw kubeconfig_path)
   test -f "$KUBECONFIG_PATH" && cp -- "$KUBECONFIG_PATH" "$BACKUP_DIR/kubeconfig"
   printf 'Secure backup directory: %s\n' "$BACKUP_DIR"
   ```

   Move backups to durable storage. `/tmp` is not durable. `umask 077` affects later files in the shell.

3. Keep manifests or Helm values and persistent-data backups outside Kind nodes. Do not publish Secrets or raw diagnostics.
4. Run `tofu init -lockfile=readonly`, `tofu validate`, and `tofu plan`. Confirm provider selections, image digest, replacement actions, context paths, and image reloads.
5. Apply only when data can be restored. Review the fresh apply plan; `make up` prompts by default.
6. Load context outputs again, check versions, restore workloads/data, test networking, then run `tofu plan` again.

For rollback, use a previously tested configuration/provider/node-image combination, review the replacement plan, recreate the cluster, and restore data. A Git revert is not an in-place Kubernetes downgrade. Consider the Gateway limitation when deciding to upgrade.

## Troubleshooting

| Symptom | Check and safe action |
| --- | --- |
| Plan selects an older image | Check private tfvars, auto-loaded variables, `TF_VAR_*`, and CLI overrides. Defaults do not override explicit values. |
| Missing `cluster_context` output | Run `tofu output` and inspect state. Do not apply the new layout to old state just to get outputs or guess a context. |
| Docker socket permission failure | Check `docker info` and socket access. Do not make the socket world-writable. |
| `cloud-provider-kind` name conflict | Identify the owner and managing state. Do not import or remove it just to make this checkout apply. |
| Host port already allocated | Inspect `ingress_port_mappings`. Review the replacement plan before changing ports or using `[]`. |
| `ImagePullBackOff` or `ErrImageNeverPull` | Check the tag, local Docker image, `local_images`, and pull policy. Inspect pod events and rebuild with a new tag or replace the load resource. |
| Gateway address works but HTTP fails | Check conditions, events, controller logs, backend readiness, and connectivity mode. Status does not prove traffic works. |
| Traffic fails after Gateway proxy restart | See issue #3. Capture HTTP errors, proxy logs, and routes before changing anything. No automatic workaround is provided. |
| Controller `version` has no version suffix | v0.12.0 produced this output. Compare the running image ID with the platform manifest config digest; a local tag is not proof. |

Read-only diagnosis:

```bash
kube get nodes,pods -A
kube get ingress,service -A
kube get gateway,httproute -A
kube get events -A --sort-by=.lastTimestamp
docker logs --tail 200 cloud-provider-kind
```

Gateway queries require installed CRDs; they can fail normally when networking is disabled. Redact logs before sharing. Never attach state, kubeconfig credentials, private tfvars, or unreviewed workload exports to an issue.

## Clean up

Delete only manifests and namespaces you own. Follow the chosen recipe's cleanup. A generated Ingress Gateway can serve other Ingress resources; check ownership before deleting it.

```bash
tofu plan -destroy
# Run only after approval:
tofu destroy
```

`make down` also prompts unless `AUTO_APPROVE=1`. Destruction removes workloads, node-local data, and kubeconfig entries. The controller image stays in local Docker; loaded application images remain on nodes until the cluster is removed. Do not use `docker system prune`, blanket container removal, or an unrelated checkout's state.
