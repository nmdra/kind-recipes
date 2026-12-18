# Compatibility and acceptance evidence

Only the installed versions were tested. Version constraints allow other versions; they do not mean those versions were tested. This page separates targets from historical results and records no new live acceptance of the module layout.

## Target matrix

| Component | Constraint / target | Evidence limit |
| --- | --- | --- |
| OpenTofu | `~> 1.13.12` | Requires this tested 1.13 patch line; older OpenTofu and Terraform are not claimed |
| `tehcyx/kind` | `~> 0.13.0`, locked 0.13.0 | Embeds Kind v0.33.0; host CLI changes do not change the library |
| `kreuzwerker/docker` | `~> 4.6.0`, locked 4.6.0 | Controller needs Docker only; no general remote-daemon claim |
| `hashicorp/random` | `~> 3.9.1`, locked 3.9.1 | Used for generated cluster names |
| Kubernetes node image | v1.37.0, digest in [reference](reference.md) | Published amd64/arm64 images do not prove both were tested |
| cloud-provider-kind | v0.12.0, `standard` channel | `experimental` and ExternalAuth are not part of recorded acceptance |
| kubectl | 1.37 target | Historical run used 1.36.4 |
| Host Kind CLI | v0.33.0 for node builds and tooling | Historical host CLI was 0.32.0; provider clusters use embedded Kind |
| Host/runtime | Local Docker, standard socket | Historical Linux amd64 only; other platforms, rootless networking, and remote daemons unverified |

The cluster module requires Kind and Random; the controller requires Docker only. Neither configures providers. The root keeps provider blocks and constraints. Review provider upgrades separately and do not widen constraints just because the code moved into modules.

Module compatibility stays narrow during migration: child modules keep the same tested `~> 1.13.12` constraint as roots until CI covers a wider range.

## OpenTofu static verification

Checked with OpenTofu 1.13.12 on 2026-12-18 in temp directories with isolated local providers. No infrastructure was created, replaced, or destroyed.

| Check | Result |
| --- | --- |
| `tofu fmt -check -recursive` | Passed |
| Root `tofu init -backend=false -lockfile=readonly` and `tofu validate` | Passed |
| `tofu test` with mock providers in `tests/` | Passed: 22 runs for cluster, controller, composition, and root behavior |
| `scripts/validate-recipes.sh` with local-module substitution and `-lockfile=readonly` | Passed for all 12 recipe roots |

Mock tests never touch Docker, Kubernetes, or the host network. The recipe script copies each recipe to a temporary directory, substitutes its pinned Git sources with local `modules/` paths, and runs init and validate without applying. Recipes pin the published `v0.2.0` tag. TFLint is not used.

## Historical Terraform results

These results belong to the earlier Terraform layout before reusable modules and before the OpenTofu migration. The networking run was interrupted, resumed, and never passed end to end. Temporary logs are not durable CI artifacts.

| Scenario | Result |
| --- | --- |
| Kubernetes v1.37.0, Ready nodes, scheduling API, contexts, empty baseline plans | Passed for the previous layout; old alias checks are not a current contract |
| Local images on both nodes before and after same-name replacement | Passed for the previous layout |
| Kubeadm patches and admission configuration | Passed; cleanup needed a manual retry before a successful rerun |
| Controller image identity, Gateway CRDs, GatewayClass | Passed |
| Ingress HTTP routing | Passed |
| LoadBalancer original and added Service port | Passed |
| Gateway original and added listener | Passed |
| Gateway proxy restart HTTP recovery | **Failed** |
| Final networking plan/random-name assertion | Not reached after recovery failure |
| End-to-end networking matrix | **Not passed** |

Earlier example development ran Terraform validation on 11 example roots and 52 mocked plans with Terraform 1.15.9. Those were not OpenTofu checks and did not build images or create clusters.

[Issue #3](https://github.com/nmdra/kind-recipes/issues/3) remains unresolved. Missing routes after proxy restart are a suspected cause, not a confirmed root cause or acknowledged upstream fix. Future acceptance must include an explicit HTTP recovery assertion. The project adds no custom controller image, workaround, extra privilege, or connectivity override.

## Future acceptance

Static validation and mocked plans cannot prove runtime readiness, image loading, replacement cleanup, or HTTP recovery. After an approved run, report live acceptance of the module layout separately. Keep per-instance kubeconfig isolation, canonical contexts, protected-file checks, exact resource ownership, and failure diagnostics.

Networking acceptance needs separate approval and a disposable Docker environment supplied independently. One controller watches all Kind clusters on its daemon; an opt-in environment variable does not create isolation. Do not remove assertions, change versions, add privileges, or change connectivity flags just to report a passing matrix.

Follow the [user guide](user-guide.md#upgrade-or-replace-a-cluster) before replacing or destroying infrastructure. Old state is unsafe for blind apply. For Terraform migration, back up state and lockfile, review the lockfile diff, and confirm a no-change plan; see [migration notes](user-guide.md#migrate-from-terraform-to-opentofu).
