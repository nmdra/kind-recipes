# Compatibility and acceptance evidence

The module extraction retains the existing constraints. Only the installed selections were tested; no wider Terraform or provider compatibility is claimed. A constraint describes allowed versions, not a test result for every allowed version. This page separates targets from historical evidence. **It records no new live acceptance of the module layout.**

## Target matrix

| Component | Constraint or intended target | Evidence limit |
| --- | --- | --- |
| Terraform | `~> 1.15.0` | Existing constraint retained; do not infer support for older Terraform |
| `tehcyx/kind` | `~> 0.13.0`, locked selection 0.13.0 | Provider embeds Kind v0.33.0; host CLI changes do not change this library |
| `kreuzwerker/docker` | `~> 4.6.0`, locked selection 4.6.0 | Controller child requires Docker only; no general remote-daemon claim |
| `hashicorp/random` | `~> 3.9.1`, locked selection 3.9.1 | Used for generated cluster names |
| Kubernetes node image | v1.37.0 with the digest recorded in the README and Terraform defaults | Published amd64/arm64 images do not prove both architectures were tested |
| cloud-provider-kind | v0.12.0, standard Gateway channel | Experimental channel and ExternalAuth are not part of recorded acceptance |
| kubectl | 1.37 acceptance target | Historical run used 1.36.4, not this full target |
| Host Kind CLI | v0.33.0 for custom node builds and tooling | Historical host CLI was 0.32.0; provider-created clusters use embedded Kind |
| Host/runtime | Local Docker, standard socket | Historical Linux amd64 only; other platforms, rootless networking, and remote daemons unverified |

The reusable cluster child requires Kind and Random. The reusable controller child requires only Docker. Neither configures providers internally. The runnable root retains its provider blocks and version constraints. Review provider upgrades separately; do not broaden constraints only because the code moved into modules.

## Historical live results

These results predate the reusable-module layout. See the [recorded test result](../test/README.md#recorded-live-acceptance-result) for the original scope, host-local evidence paths, interruption/resumption details, and cleanup limits. Temporary logs are not durable CI artifacts.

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

[Issue #3](https://github.com/nmdra/kind-cluster-terraform/issues/3) remains unresolved. Missing routes after proxy restart are a suspected explanation, not an established root cause or acknowledged upstream fix. The HTTP recovery assertion remains. This project adds no custom controller image, automatic workaround, extra privilege, or connectivity override.

## What future acceptance must establish

Static validation and mocked plans cannot prove runtime readiness, image loading, replacement cleanup, or HTTP recovery. Module-layout live acceptance must be reported separately after an explicitly approved run. Preserve per-instance kubeconfig isolation, explicit canonical contexts, protected-file checks, exact resource ownership, and failure diagnostics.

Networking acceptance needs separate approval and an independently supplied disposable Docker environment. One controller watches all Kind clusters on its daemon. An opt-in environment variable does not create isolation. Never remove assertions, change versions, add privileges, or alter connectivity flags merely to report a passing matrix.

Follow the [test guide](../test/README.md) for checks and side effects. Follow the [user guide](user-guide.md#upgrade-or-replace-a-cluster) before replacing or destroying existing infrastructure. Old state is not safe for a blind apply to the new module layout.
