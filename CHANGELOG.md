# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/2.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Migrate the repository to OpenTofu `~> 1.13.12` with `.tofu` configuration files and an OpenTofu-registry provider lockfile
- Add tracked mock-provider OpenTofu tests under `tests/` covering cluster defaults and validation, local image loading, composition, controller configuration, and root behavior
- Add GitHub Actions CI using a branded composite validation action and `scripts/validate-recipes.sh` local-module recipe validation
- Add `cluster_name`, `kubeconfig_path`, port, Docker host, host-mount, and image overrides to recipes while preserving existing default names, paths, and ports
- Commit provider lockfiles for every recipe root
- Add `container_name` input and `container_name`/`container_id` outputs to the cloud-provider-kind module
- Add shared `make recipe-*` targets with `RECIPE` validation and `-lockfile=readonly` recipe initialization
- Add OpenTofu migration, rollback, Docker socket, and release-tag guidance

### Changed

- Rename all tracked `.tf` configuration files to `.tofu`; retain OpenTofu's legacy `terraform {}`, `terraform.tfvars`, `terraform.tfstate`, and `.terraform.lock.hcl` names
- **Breaking:** Make `make apply`, `make destroy`, `make up`, `make down`, and recipe apply/destroy interactive by default; unattended approval requires `AUTO_APPROVE=1`
- **Breaking:** Require OpenTofu `~> 1.13.12` instead of Terraform `~> 1.15.0`
- **Breaking:** Pin recipe module sources to the planned `v0.2.0` release tag instead of mutable `?ref=main`; publish that tag before standalone recipe initialization from GitHub
- Align the controller Docker socket with `docker_host` in the root wrapper and networking recipe, reject remote controller sockets, and document local Docker Desktop/rootless socket guidance
- Replace Terraform commands and TFLint checks with OpenTofu formatting and validation in Makefile targets and documentation
- Add `make validate`, `make plan-destroy`, `make check`, and `make recipe-*` targets; keep `make lint` as a compatibility alias for `make check` without TFLint
- Update documentation, compatibility evidence, release guidance, and configuration examples for OpenTofu, recipe overrides, lockfiles, tracked tests, CI, and migration
- Rename the repository to `kind-recipes` and update Git module sources and project links
- **Breaking:** Move root resources into child modules without automatic state migration
- **Breaking:** Apply feature-gate and runtime-configuration maps directly instead of requiring separate enable flags
- **Breaking:** Default host-port mappings to an empty list and the root kubeconfig path to `~/.kube/kind-terraform`
- **Breaking:** Keep cluster names independent of controller enablement instead of adding `-ing`
- Require callers of the cluster child module to supply a dedicated kubeconfig path
- Manage the shared controller once per Docker daemon rather than once per cluster
- Move the sample root variables file to `config/terraform.tfvars.example` and detailed input/output documentation to `docs/reference.md`
- Rename `examples/` to `recipes/` and combine each recipe's versions, providers, inputs, module calls, and outputs in one annotated `main.tofu`
- Show a complete, annotated single-file configuration in the README
- Keep the root wrapper thin by delegating validation and shared defaults to the child modules while retaining typed root overrides

### Removed

- **Breaking:** Remove TFLint configuration, Makefile checks, and documentation requirements; OpenTofu formatting and validation replace TFLint
- **Breaking:** Remove distributed test files and the Makefile `test`, `clean-test`, `test-plan`, and `test-upgrade` targets; local test files remain ignored while focused mock tests live under `tests/`
- **Breaking:** Remove custom kubectl context aliases, automatic context switching, and shell-based kubeconfig cleanup
- **Breaking:** Remove `enable_feature_gates` and `enable_runtime_config` inputs and their Makefile overrides

### Fixed

- Reject fractional node counts, fractional ports, blank kubeconfig paths, invalid cluster names, duplicate host-port/protocol mappings, and non-local controller Docker sockets
- Normalize accepted port protocols to uppercase before passing them to Kind

[Unreleased]: https://github.com/nmdra/kind-recipes/compare/v0.1.0...HEAD
