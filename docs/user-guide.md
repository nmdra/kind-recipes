# User guide

This guide covers the root wrapper for one local development cluster. The reusable child modules are in `modules/kind-cluster` and `modules/cloud-provider-kind`. Unless a section specifies a different location, run commands from the repository root. Do not use this configuration for production workloads.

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
- [Upgrade or replace a cluster](#upgrade-or-replace-a-cluster)
- [Troubleshooting](#troubleshooting)
- [Clean up](#clean-up)

See the [configuration reference](reference.md) for inputs and outputs. See the [recipe index](../recipes/README.md) for module composition and specific workflows. Configure providers in the calling root. Each cluster needs a distinct name and dedicated kubeconfig path. The child module requires `kind_cluster_config_path`. The root wrapper defaults to `~/.kube/kind-terraform`. Validation cannot detect file ownership conflicts. See [compatibility](compatibility.md) for verification limits and [releases](releases.md) for release policy.

## Repository layout

```text
config/             Sample configuration for the root wrapper
docs/               User guide, configuration reference, compatibility, releases
recipes/            Independent runnable single-file module recipes
modules/
  kind-cluster/     One Kind cluster and optional local application images
  cloud-provider-kind/  One shared controller per Docker daemon
main.tf             Runnable root wrapper
variables.tf        Root inputs
outputs.tf          Root outputs
providers.tf        Root provider configuration
versions.tf         Terraform and provider requirements
Makefile            Root convenience commands
```

Each recipe keeps its Terraform configuration in one annotated `main.tf`: version requirements, provider configurations, input variables, module calls, and outputs. Recipe READMEs explain prerequisites, approval steps, and cleanup. This single-file pattern applies only to recipe consumers. The root wrapper keeps the separate files shown above. Reusable modules keep their existing implementation layout.

The root wrapper declares pass-through input types but does not repeat child-module validation or shared defaults. For those inputs, an omitted value or `null` selects the child module default. The root keeps its own kubeconfig path, controller enable flag, and Docker endpoint defaults.

The root also retains its provider lockfile and standard tool configuration. Private tfvars, state, backups, and `.terraform/` stay local and are ignored by Git. Local test files are not distributed with the repository.

## Convenience commands

| Command | Effect |
| --- | --- |
| `make help` | List targets |
| `make init` | Initialize the root configuration |
| `make status` | Inspect the root-state cluster through explicit outputs |
| `make lint` | Check formatting, validate, and run TFLint |
| `make format` | Rewrite Terraform formatting; review the diff |
| `make build-node-image` | Build a node image from Kubernetes release binaries |
| `make up` / `make down` | Auto-approved root apply/destroy |

Commands that depended on untracked local tests are not public Makefile targets.

## Prerequisites

| Component | Requirement |
| --- | --- |
| Terraform | 1.15.x; the configuration requires `~> 1.15.0` |
| Docker | A working local daemon; the controller expects `/var/run/docker.sock` |
| kubectl | 1.37 is the acceptance target for Kubernetes 1.37 |
| Host Kind CLI | 0.33.0 for custom node-image builds. The Terraform provider does not use this executable to create clusters. |
| Make | Optional convenience commands from the repository root |
| Optional lint tool | TFLint for `make lint` |

Terraform installs the locked providers: Kind 0.13.0, Docker 4.6.0, and Random 3.9.1. The Kind provider includes an embedded Kind 0.33.0 library. A different host Kind executable does not change the provider's embedded library.

Check your tools and Docker access:

```bash
terraform version
docker info
kubectl version --client
make help
# Needed for custom node-image builds:
kind version
```

The node image supports amd64 and arm64 on matching host platforms. The live tests used Linux amd64 with kubectl 1.36.4 and host Kind 0.32.0. These results do not certify every host platform or the full target tool matrix. Remote Docker daemons and rootless networking are not verified.

Docker socket access gives broad control over the host. Do not expose the socket to untrusted workloads. Do not treat the controller container as a security boundary.

## Create your first cluster

**Use a new checkout with no existing Terraform state for this procedure.** If the checkout already manages a cluster, use [Upgrade or replace a cluster](#upgrade-or-replace-a-cluster) instead. A plan can replace existing infrastructure even if you only intended to try a new setting.

### Quick start

Use fresh state. Install Docker, Terraform 1.15.x, and a compatible kubectl. Then run from the repository root:

```bash
if [ ! -e terraform.tfvars ]; then
  cp config/terraform.tfvars.example terraform.tfvars
fi
# Review and edit terraform.tfvars without overwriting existing private settings.
mkdir -p "$HOME/.kube"
terraform init -lockfile=readonly
terraform validate
terraform plan
# Only after reviewing and approving the new plan:
terraform apply
make status
```

`terraform apply` asks for approval. **`make up` and `make down` auto-approve** and can replace or destroy infrastructure. Do not use these commands to bypass plan review.

### Detailed procedure

1. Create a private variables file only if it does not exist:

   ```bash
   if [ ! -e terraform.tfvars ]; then
     cp config/terraform.tfvars.example terraform.tfvars
   else
     printf 'terraform.tfvars already exists; review it without overwriting it.\n'
   fi
   ```

2. Edit `terraform.tfvars`. Replace the matching entries. Do not add duplicate keys. Use this small starting configuration:

   ```hcl
   # Keep this cluster separate from other local clusters.
   kind_cluster_name        = "dev"
   kind_cluster_config_path = "~/.kube/kind-terraform-dev"
   control_plane_node_count = 1
   worker_node_count        = 1
   enable_ingress_lb        = false
   ingress_port_mappings    = []
   ```

   Keep the example's digest-pinned v1.37.0 node image. Unless you need custom settings, leave `feature_gates` and `runtime_config` empty. The old enable flags are removed. Maps apply directly. A dedicated kubeconfig separates this cluster from your usual kubeconfig. If necessary, create the kubeconfig parent directory:

   ```bash
   mkdir -p "$HOME/.kube"
   ```

   `ingress_port_mappings` defaults to `[]`. Thus, the cluster reserves no static host ports. Enable mappings only when you need them. Ports must be whole numbers from 1 to 65535. Protocols accept TCP/UDP without regard to case. The module converts protocols to uppercase. Each host port/protocol pair must be unique. Node counts must also be whole numbers. These node mappings are not necessary to expose the controller's Envoy proxies.

3. Initialize the provider selections in the repository. Check the configuration:

   ```bash
   terraform init -lockfile=readonly
   terraform fmt -check -recursive
   terraform validate
   ```

   Initialization downloads providers and writes local metadata. Validation does not create a cluster. The repository does not distribute local test scripts.

4. Review the real infrastructure plan:

   ```bash
   terraform plan
   ```

   In a new checkout, expect the plan to create resources. If the plan includes unexpected destruction or replacement, stop. Do not run `terraform init -upgrade` only to remove a lockfile mismatch.

5. After approval, create the cluster:

   ```bash
   terraform apply
   ```

   `terraform apply` makes a new plan and asks for approval. Review the new plan. The alternative command `make up` uses `-auto-approve`. It does not include this approval step.

6. Inspect the results:

   ```bash
   terraform output
   make status
   ```

   Continue with the explicit-context helper below. Do not assume that your shell's `KUBECONFIG` already specifies the dedicated file.

## Select and inspect the cluster

The root wrapper forwards `cluster_name`, `cluster_context`, and `kubeconfig_path` from `module.cluster`. These values come from the cluster resource. For a cluster named `dev`, the canonical context is normally `kind-dev`. Always get the actual value from Terraform outputs. Cluster names never receive an `-ing` suffix. There is no custom local-exec or alias switching. The provider can modify the dedicated kubeconfig during resource operations.

In your Bash session, load the outputs. Define a helper that checks these outputs:

```bash
KUBECONFIG_PATH=$(terraform output -raw kubeconfig_path)
CLUSTER_CONTEXT=$(terraform output -raw cluster_context)
kube() {
  if [ -z "${KUBECONFIG_PATH:-}" ] || [ ! -f "$KUBECONFIG_PATH" ] ||
     [ -z "${CLUSTER_CONTEXT:-}" ]; then
    printf 'Missing Terraform kubeconfig/context output. Stop and inspect state.\n' >&2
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

After a cluster-name or kubeconfig-path change, load both outputs again. The helper does not depend on `current-context`. Repository Makefile commands also specify the target explicitly.

Do not put a guessed context into automation. The project does not restore a previous current-context. It does not create or select a short-name alias. Keep the provider's changes confined to the dedicated per-instance file.

## Change configuration safely

Keep settings that you use regularly in `terraform.tfvars`. Git ignores this file. If a plan does not match the defaults, review these inputs: `*.auto.tfvars`, environment variables such as `TF_VAR_kind_cluster_node_image`, and command-line `-var` options. After a repository update, a private value can still select an older image.

For each change:

1. Edit the intended input.
2. Run `terraform validate` and `terraform plan`.
3. Check replacement and deletion actions.
4. If the cluster will be replaced, back up workloads and get approval.
5. Run `terraform apply`. Verify the resulting cluster.

Changes to node counts, node images, kubeadm patches, mounts, and Kind configuration do not provide an in-place Kubernetes upgrade. Treat each cluster replacement as loss of workloads and node-local data.

Makefile overrides are temporary. For example, `make up WORKER_NODE_COUNT=2` does not save the value in your variables file. Without that override, a later apply can plan to change the value again. For normal use, prefer saved configuration. Do not use an auto-approved override to bypass plan review.

The setting `control_plane_node_count = 3` creates a development HA topology. This setting does not make the cluster or its single Docker host suitable for production.

## Load local application images

An application image is different from the node image that contains Kubernetes.

1. From your application's build directory, build an image with a unique tag. Use the same local Docker daemon that Kind uses:

   ```bash
   docker build -t myapp:dev-001 /absolute/path/to/myapp
   docker image inspect myapp:dev-001 --format '{{.Id}}'
   ```

2. Add the tag to the cluster's `terraform.tfvars`:

   ```hcl
   local_images = ["myapp:dev-001"]
   ```

3. From this repository, run `terraform plan`. After approval, run `terraform apply`.
4. Specify that tag in your workload manifest. For a strictly local image, set `imagePullPolicy: Never`. If you intend to use registry fallback, set `IfNotPresent`.
5. Inspect the workload with the explicit `kube` helper. For example, use `kube get pods -A` and `kube describe pod <pod-name> -n <namespace>`.

The provider loads images onto all cluster nodes. It does not pull missing images. After a same-name cluster replacement, the provider loads the images again. If you remove an entry, the image stays on the nodes.

Prefer a new tag for each build. Provider refresh does not compare the ID of a rebuilt local image. It accepts an image that is present on any one node. Thus, provider refresh does not provide full image drift reconciliation. If you intentionally reuse a tag already configured in `local_images`, review and approve an explicit reload:

```bash
terraform plan -replace='module.cluster.kind_load.local_images["myapp:dev"]'
terraform apply -replace='module.cluster.kind_load.local_images["myapp:dev"]'
```

Replace the resource key with your configured tag. After the reload, restart the affected application pods separately. Do not replace the whole cluster only to reload an application image.

## Build a custom node image

Use host Kind 0.33.0 for this optional workflow:

```bash
make build-node-image KUBERNETES_VERSION=v1.37.0 IMAGE_NAME=kindest/node:v1.37.0-local
```

The build downloads release artifacts and creates a local Docker image. It does not update the cluster. Set the image in `terraform.tfvars`:

```hcl
kind_cluster_node_image = "kindest/node:v1.37.0-local"
```

Before you apply the replacement plan, review the plan and follow the backup steps. A custom local build uses its own tag. Do not append the published image's digest to a different local build. Input validation supports tagged references with registry ports and optional SHA-256 digests.

## Enable networking

**Enabling `enable_ingress_lb` alone no longer changes the cluster name or causes name-driven replacement.** This setting enables counted `module.cloud_provider`, which depends on `module.cluster`. Node settings, including changes to `ingress_port_mappings`, can still replace the cluster. Before you apply a change, review the plan.

Edit these values in `terraform.tfvars`:

```hcl
enable_ingress_lb                   = true
cloud_provider_kind_image           = "registry.k8s.io/cloud-provider-kind/cloud-controller-manager:v0.12.0"
cloud_provider_kind_gateway_channel = "standard"
```

The controller module requires only the Docker provider. The module has no provider configuration blocks. It owns uncounted `docker_image.cloud_provider` and `docker_container.cloud_provider` resources. The controller has the fixed Docker name `cloud-provider-kind`.

Run at most one controller module instance per Docker daemon. This limit also applies when multiple cluster modules use that daemon. The controller watches all Kind clusters on the daemon and installs Gateway CRDs. Do not take over a controller owned by another checkout. Separate Terraform state alone does not isolate controller access to the daemon.

In a custom calling root, `docker_socket_path` defaults to `/var/run/docker.sock` and controls the host socket mount. This input does not configure the Docker or Kind provider endpoint. The root wrapper keeps `docker_host` for its Docker provider only. A change to that endpoint does not configure Kind or provide general remote-Docker support.

| Channel | Behavior |
| --- | --- |
| `standard` | Standard Gateway API resources and bundled Ingress translation |
| `experimental` | Experimental Gateway resources/features and bundled Ingress. The live acceptance result does not cover this channel. |
| `disabled` | No bundled Gateway/Ingress controller. LoadBalancer Services remain separate. |

After an approved apply, load the explicit-context outputs again. Inspect readiness:

```bash
make status
kube get gatewayclass
kube get crd gateways.gateway.networking.k8s.io httproutes.gateway.networking.k8s.io
docker logs --tail 100 cloud-provider-kind
```

Use the [networking recipe](../recipes/networking/README.md) to configure the shared controller. Deploy and verify your own application manifests in a namespace you own. For a self-contained HTTP demonstration without the controller, use the [NodePort recipe](../recipes/nodeport/README.md).

Before you check Gateway traffic, wait for an assigned address and current-generation Accepted/Programmed conditions. Status conditions alone do not prove that HTTP routing works. Do not send a request to a guessed endpoint.

If direct proxy IPs are unreachable on your platform, use only a discovered published host port. Use this port only if the controller's selected connectivity mode provides one. Static control-plane mappings do not expose Envoy proxy containers. No port-mapping/tunnel override flags or extra container privileges are configured. Either connectivity flag disables upstream automatic detection, even if the flag is false.

### Known Gateway restart limitation

[Issue #3](https://github.com/nmdra/kind-cluster-terraform/issues/3) records a failed HTTP recovery check after a Gateway proxy container restart. Normal Ingress traffic, LoadBalancer added-port traffic, and Gateway added-listener traffic passed. Full networking acceptance did not pass.

The v0.12.0 source installs Pod/Service routes when it creates a container. It skips that setup for an existing running container. Route loss after Docker restart is a suspected cause. The saved logs support this explanation. The logs do not conclusively identify the cause of this failure. The recorded searches did not establish an acknowledged upstream issue or fix that exactly matches this failure.

Before you use a proxy restart as a routine recovery step, understand this limitation. This repository does not implement a custom controller image or an automatic workaround. A future acceptance run must retain an explicit HTTP recovery check. Do not weaken the check only to report a passing matrix.

## Configure Kubernetes

For the optional scheduling profile, set the maps directly. `enable_feature_gates` and `enable_runtime_config` no longer exist:

```hcl
# Enable the scheduling profile with both the gate and API version.
feature_gates = {
  GenericWorkload = true
}
runtime_config = {
  "scheduling.k8s.io/v1beta1" = "true"
}
```

After an approved replacement, inspect discovery with `kube get --raw /apis/scheduling.k8s.io/v1beta1`. Kubernetes 1.37 does not serve the old scheduling v1alpha1 example. `GangScheduling` is not a 1.37 feature gate. `OpportunisticBatching` is already enabled by default.

Use kubeadm v1beta4 name/value lists for `extraArgs` and `kubeletExtraArgs`. If a label must reach every node role, include both InitConfiguration and JoinConfiguration patches. Use the examples in the [configuration template](../config/terraform.tfvars.example). Do not use old map-style extra arguments.

`extra_mounts` applies to all configured node roles. Use absolute host paths that exist on the Docker host. Where possible, use `read_only = true`. A mount can expose private host files to the cluster. Do not mount a credentials directory only for convenience.

## Upgrade or replace a cluster

### Breaking module layout: existing state

**Do not blindly apply this layout to old state.** Resource addresses and the public input contract changed. The root wrapper now owns `module.cluster` and optional counted `module.cloud_provider`. Feature/runtime enable flags were removed. Ingress mappings default to empty. Kubeconfig defaults are dedicated. Cluster names no longer gain `-ing`. There are no moved blocks, compatibility shims, or automatic migration implementation.

The supported procedure is a deliberate fresh start for disposable development infrastructure:

1. Keep the prior configuration and its matching state/provider selections available. Before any destructive action, identify the cluster and controller ownership with that configuration.
2. Back up state, kubeconfig, workload definitions, and persistent data outside the cluster and repository. Use the secure backup guidance below. A state backup is not a workload backup.
3. With the **prior configuration**, review `terraform plan -destroy`. Obtain explicit approval to destroy that disposable cluster and any owned controller. Only after approval, use the prior configuration for destruction. Do not destroy another state's daemon-wide controller.
4. Confirm cleanup. Keep the old state and backups as records. For the module layout, use a separate fresh checkout/state. Do not blindly apply or delete state in a way that abandons running resources.
5. Remove obsolete private enable flags. Review the new defaults and paths. Then follow [Create your first cluster](#create-your-first-cluster). Restore workloads/data only after the new cluster is ready.

If destruction of the cluster is not acceptable, stop. Expert, explicit state migration is outside the supported procedure. State migration needs its own ownership review, plan, and approval. This guide supplies no state-move or import recipe. Git rollback or a restored state file cannot recover deleted workloads.

### Later replacements within the new layout

Changes to Git files or the lockfile do not upgrade a running cluster. If you apply a changed node image, Terraform destroys and recreates the cluster. Git rollback and Terraform state restoration do not restore workloads.

1. **Identify the existing target.** Run `terraform output` and `make status`. Check private image, name, and networking overrides. Do not overwrite your existing variables file with the example.
2. **Make secure backups outside the repository.** State, kubeconfig, and saved plans can contain credentials. For example:

   ```bash
   umask 077
   BACKUP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/kind-upgrade-backup.XXXXXXXX")
   terraform state pull > "$BACKUP_DIR/state-before-upgrade.json"
   KUBECONFIG_PATH=$(terraform output -raw kubeconfig_path)
   test -f "$KUBECONFIG_PATH" && cp -- "$KUBECONFIG_PATH" "$BACKUP_DIR/kubeconfig"
   printf 'Secure backup directory: %s\n' "$BACKUP_DIR"
   ```

   If any backup step fails, stop. Before you rely on required backups, move the backups to secure, durable storage. `/tmp` is not durable storage. `umask 077` also affects files that you create later in this shell.
3. **Preserve workloads and data.** Keep source manifests or Helm values outside the Kind nodes. Also keep an application-specific backup of persistent data outside the Kind nodes. A state backup is not a data backup. Do not publish exported Secrets or raw diagnostic bundles.
4. **Initialize and review.** Run `terraform init -lockfile=readonly`, `terraform validate`, and `terraform plan`. Confirm expected provider selections, image digest, replacement actions, context paths, and image reloads. Check that the random name does not change unexpectedly.
5. **Approve the destructive change.** Apply only when required data can be restored. Before you accept the fresh `terraform apply` plan, review the plan. Avoid `make up` for an unreviewed migration because the command auto-approves.
6. **Restore and verify.** Load context outputs again. Check server/node versions. Restore application workloads/data. Test required networking. Then run `terraform plan` again. Investigate any unexpected changes that remain.

For rollback, select a previously tested configuration/provider/node image combination. Review the replacement plan. Recreate the cluster. Restore workloads/data. Do not treat a Git revert as an in-place Kubernetes downgrade. Consider the known Gateway limitation when you make the upgrade decision.

## Troubleshooting

| Symptom | First checks and safe action |
| --- | --- |
| Plan still selects an older image | Inspect private tfvars, auto-loaded variables, environment variables, and CLI overrides. Repository defaults do not override explicit values. |
| Missing `cluster_context` output | Run `terraform output` and inspect state. Do not apply the new layout to old state only to obtain outputs. Use the prior configuration and the breaking-layout procedure. Do not use a guessed current context as an alternative. |
| Docker socket permission failure | Check `docker info` and daemon/socket access. Do not make the socket world-writable. Docker access effectively gives host-admin access. |
| `cloud-provider-kind` name conflict | Identify the container owner and the state that manages the container. Do not remove or import the container only to make this checkout apply. |
| Host port already allocated | Inspect configured `ingress_port_mappings`. Before you use free ports or `[]`, review the resulting replacement plan. |
| `ImagePullBackOff` or `ErrImageNeverPull` | Check the exact tag, local Docker image presence, `local_images`, and workload pull policy. Inspect pod events. Use a versioned rebuild or explicit image-load replacement. |
| Gateway address exists but HTTP fails | Inspect conditions, events, controller logs, backend pod readiness, and the actual proxy connectivity mode. An address and Programmed status do not prove that traffic works. |
| Traffic fails after Gateway proxy restart | See issue #3. Before you change anything, capture HTTP status/errors, proxy logs, and routes. No automatic recovery workaround is implemented. |
| Controller `version` prints no version suffix | The tested v0.12.0 image gave this output. Compare the running image ID with the published platform manifest's config digest. A local tag string alone is not proof. |

Use the explicit `kube` helper for read-only diagnosis:

```bash
kube get nodes,pods -A
kube get ingress,service -A
kube get gateway,httproute -A
kube get events -A --sort-by=.lastTimestamp
docker logs --tail 200 cloud-provider-kind
```

Gateway API queries require installed CRDs. If networking is disabled, these queries can fail normally. Before you share logs, review and redact the logs. Never attach state, kubeconfig credentials, private tfvars, or unreviewed workload exports to an issue.

## Clean up

Delete only application manifests and namespaces that you own. Follow the chosen recipe's cleanup instructions. A generated Ingress Gateway can serve other Ingress resources. Before you delete the Gateway, check its ownership and use.

Before you remove the cluster managed by this checkout, preserve anything you need. Then review destruction:

```bash
terraform plan -destroy
# Run only after approval:
terraform destroy
```

`make down` also destroys the cluster, but the command auto-approves. Cluster destruction deletes workloads and node-local data. It also removes the cluster's kubeconfig entries. The controller image stays in local storage. Previously loaded application images are not individually unloaded. Their node storage is removed with the cluster.

Do not use `docker system prune`, blanket container removal, or an unrelated checkout's Terraform state to clean up this project.
