# Compatibility and acceptance evidence

The module extraction keeps the existing provider constraints. Only the installed selections were tested. No wider OpenTofu or provider compatibility is claimed. A constraint specifies allowed versions. It does not establish a test result for each allowed version. This page separates targets from historical evidence. **It records no new live acceptance of the module layout.**

## Target matrix

| Component | Constraint or intended target | Evidence limit |
| --- | --- | --- |
| OpenTofu | `~> 1.13.12` | Configuration requires this tested 1.13 patch line; do not infer support for older OpenTofu or Terraform |
| `tehcyx/kind` | `~> 0.13.0`, locked selection 0.13.0 | Provider embeds Kind v0.33.0; host CLI changes do not change this library |
| `kreuzwerker/docker` | `~> 4.6.0`, locked selection 4.6.0 | Controller child requires Docker only; no general remote-daemon claim |
| `hashicorp/random` | `~> 3.9.1`, locked selection 3.9.1 | Used for generated cluster names |
| Kubernetes node image | v1.37.0 with the digest recorded in the [configuration reference](reference.md) and module defaults | Published amd64/arm64 images do not prove both architectures were tested |
| cloud-provider-kind | v0.12.0, standard Gateway channel | Experimental channel and ExternalAuth are not part of recorded acceptance |
| kubectl | 1.37 acceptance target | Historical run used 1.36.4, not this full target |
| Host Kind CLI | v0.33.0 for custom node builds and tooling | Historical host CLI was 0.32.0; provider-created clusters use embedded Kind |
| Host/runtime | Local Docker, standard socket | Historical Linux amd64 only; other platforms, rootless networking, and remote daemons unverified |

The cluster module requires Kind and Random. The controller module requires only Docker. Neither module configures providers internally. The root wrapper keeps its provider blocks and version constraints. Review provider upgrades separately. Do not broaden constraints only because the code moved into modules.

OpenTofu module compatibility is intentionally narrow during migration. Child modules keep the same tested `~> 1.13.12` constraint as roots until CI covers a wider range.

## OpenTofu static verification

The migration was checked with OpenTofu 1.13.12 on 2026-12-18 using isolated local provider installations and temp directories. These checks did not create, replace, or destroy infrastructure.

| Check | Result |
| --- | --- |
| `tofu fmt -check -recursive` | Passed |
| `tofu init -backend=false -lockfile=readonly` and `tofu validate` at the repository root | Passed |
| `tofu test` with mock providers in `tests/` | Passed: 22 runs covering cluster, controller, composition, and root behavior |
| `scripts/validate-recipes.sh` with local-module substitution and `-lockfile=readonly` | Passed for all 12 recipe roots |

The tracked mock suite uses mock providers and never touches Docker, Kubernetes, or the host network. The recipe validation script copies each recipe to a temporary directory, substitutes the pinned Git module sources with the repository's local `modules/` directories, and runs initialization and validation without applying. The recipes pin the planned `v0.2.0` module tag; that tag must be published from the reviewed release commit before standalone recipe initialization from GitHub can succeed. Until publication, use the local validation script or publish the tag first. No TFLint check is part of this repository.

## Historical Terraform results

These results apply to the earlier Terraform layout before the reusable modules and before the OpenTofu migration. The networking run was interrupted and later resumed. It was not a successful end-to-end run. Temporary logs are not durable CI artifacts.

| Historical scenario | Result |
| --- | --- |
| Kubernetes v1.37.0, Ready nodes, scheduling API, contexts, empty baseline plans | Passed for the previous layout; old alias checks are not a new module contract |
| Local application images on both nodes before and after same-name replacement | Passed for the previous layout |
| Kubeadm patches and admission configuration | Passed; admission cleanup required a manual retry before a successful rerun |
| Controller platform image identity, Gateway CRDs, GatewayClass | Passed |
| Ingress HTTP routing | Passed |
| LoadBalancer original and added Service port | Passed |
| Gateway original and added listener | Passed |
| Gateway proxy restart HTTP recovery | **Failed** |
| Final networking plan/random-name assertion | Not reached after recovery failure |
| End-to-end networking matrix | **Not passed**; interrupted and later resumed |

During earlier example development, all 11 example roots passed Terraform validation and 52 local mocked plans passed with Terraform 1.15.9. Those were historical Terraform checks, not OpenTofu verification evidence, and they did not build images or create clusters.

[Issue #3](https://github.com/nmdra/kind-recipes/issues/3) remains unresolved. Missing routes after a proxy restart are a suspected explanation. This is not an established root cause or an acknowledged upstream fix. Future acceptance must include an explicit HTTP recovery assertion. This project adds no custom controller image, automatic workaround, extra privilege, or connectivity override.

## What future acceptance must establish

Static validation and mocked plans cannot prove runtime readiness, image loading, replacement cleanup, or HTTP recovery. After an explicitly approved run, report live acceptance of the module layout separately. Keep per-instance kubeconfig isolation, explicit canonical contexts, protected-file checks, exact resource ownership, and failure diagnostics.

Networking acceptance needs separate approval and a disposable Docker environment supplied independently. One controller watches all Kind clusters on its daemon. An opt-in environment variable does not create isolation. Never remove assertions, change versions, add privileges, or change connectivity flags only to report a passing matrix.

Follow the [user guide](user-guide.md#upgrade-or-replace-a-cluster) before replacing or destroying existing infrastructure. Old state is not safe for a blind apply to the new module layout. For the Terraform-to-OpenTofu migration, back up state and lockfile, review the lockfile diff, and confirm a no-change plan before applying; see the [migration notes](user-guide.md#migrate-from-terraform-to-opentofu).
