# Compatibility and acceptance evidence

The module extraction keeps the existing constraints. Only the installed selections were tested. No wider Terraform or provider compatibility is claimed. A constraint specifies allowed versions. It does not establish a test result for each allowed version. This page separates targets from historical evidence. **It records no new live acceptance of the module layout.**

## Target matrix

| Component | Constraint or intended target | Evidence limit |
| --- | --- | --- |
| Terraform | `~> 1.15.0` | Existing constraint retained; do not infer support for older Terraform |
| `tehcyx/kind` | `~> 0.13.0`, locked selection 0.13.0 | Provider embeds Kind v0.33.0; host CLI changes do not change this library |
| `kreuzwerker/docker` | `~> 4.6.0`, locked selection 4.6.0 | Controller child requires Docker only; no general remote-daemon claim |
| `hashicorp/random` | `~> 3.9.1`, locked selection 3.9.1 | Used for generated cluster names |
| Kubernetes node image | v1.37.0 with the digest recorded in the [configuration reference](reference.md) and Terraform defaults | Published amd64/arm64 images do not prove both architectures were tested |
| cloud-provider-kind | v0.12.0, standard Gateway channel | Experimental channel and ExternalAuth are not part of recorded acceptance |
| kubectl | 1.37 acceptance target | Historical run used 1.36.4, not this full target |
| Host Kind CLI | v0.33.0 for custom node builds and tooling | Historical host CLI was 0.32.0; provider-created clusters use embedded Kind |
| Host/runtime | Local Docker, standard socket | Historical Linux amd64 only; other platforms, rootless networking, and remote daemons unverified |

The cluster module requires Kind and Random. The controller module requires only Docker. Neither module configures providers internally. The root wrapper keeps its provider blocks and version constraints. Review provider upgrades separately. Do not broaden constraints only because the code moved into modules.

## Historical live results

These results apply to the layout before the reusable modules. The networking run was interrupted and later resumed. It was not a successful end-to-end run. The repository does not distribute the detailed local test files. Temporary logs are not durable CI artifacts.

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

[Issue #3](https://github.com/nmdra/kind-cluster-terraform/issues/3) remains unresolved. Missing routes after a proxy restart are a suspected explanation. This is not an established root cause or an acknowledged upstream fix. Future acceptance must include an explicit HTTP recovery assertion. This project adds no custom controller image, automatic workaround, extra privilege, or connectivity override.

## Verification

From the repository root, these commands check local configuration without applying infrastructure:

```bash
terraform init -backend=false -lockfile=readonly
terraform fmt -check -recursive
terraform validate
tflint --recursive
```

Initialization can download providers and write local metadata. Run initialization and validation separately in each example that you intend to use. For a real plan, the alpha example requires a custom node-image input. Validation alone does not require an image build.

During example development, all 11 example roots passed Terraform validation. Also, 52 local mocked plans passed with Terraform 1.15.9. These checks used isolated temporary roots and approved local provider installations. The checks did not build images or create clusters. The mock suite is now local-only and ignored. A fresh clone does not include the mock suite. Do not describe these results as an included, reproducible test suite or as live acceptance.

The Git-sourced examples also passed initialization and validation against remote `main` at commit `03fccd57de5b20b981e083591c607520e75de106`. All 11 example roots were checked in temporary directories. These checks did not apply infrastructure. TFLint reports 12 `terraform_module_pinned_source` warnings because `main` is temporary until a compatible release tag is published. No rule was disabled.

## What future acceptance must establish

Static validation and mocked plans cannot prove runtime readiness, image loading, replacement cleanup, or HTTP recovery. After an explicitly approved run, report live acceptance of the module layout separately. Keep per-instance kubeconfig isolation, explicit canonical contexts, protected-file checks, exact resource ownership, and failure diagnostics.

Networking acceptance needs separate approval and a disposable Docker environment supplied independently. One controller watches all Kind clusters on its daemon. An opt-in environment variable does not create isolation. Never remove assertions, change versions, add privileges, or change connectivity flags only to report a passing matrix.

Follow the [user guide](user-guide.md#upgrade-or-replace-a-cluster) before replacing or destroying existing infrastructure. Old state is not safe for a blind apply to the new module layout.
