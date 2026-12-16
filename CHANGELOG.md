# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/2.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Add provider-free child modules for Kind clusters and the shared cloud-provider-kind controller
- Add basic, multi-cluster, networking, and local application image examples
- Add feature-gate, node-label, host-mount, HA, NodePort, single-node, and Kubernetes alpha/source-build examples with an example index
- Add a Kubernetes 1.38 recipe with EvictionRequestAPI, DynamicNodeLocalEphemeralVolumes, DynamicContainers, and CompositePodGroup enabled
- Add stricter input validation and compatibility and release guidance

### Changed

- Rename the repository to `kind-recipes` and update Git module sources and project links
- **Breaking:** Move root resources into child modules without automatic state migration
- **Breaking:** Apply feature-gate and runtime-configuration maps directly instead of requiring separate enable flags
- **Breaking:** Default host-port mappings to an empty list and the root kubeconfig path to `~/.kube/kind-terraform`
- **Breaking:** Keep cluster names independent of controller enablement instead of adding `-ing`
- Require callers of the cluster child module to supply a dedicated kubeconfig path
- Manage the shared controller once per Docker daemon rather than once per cluster
- Move the sample root variables file to `config/terraform.tfvars.example` and detailed input/output documentation to `docs/reference.md`
- Source all recipe modules from Git subdirectories with `?ref=main` until a compatible release tag is published
- Rename `examples/` to `recipes/` and combine each recipe's versions, providers, inputs, module calls, and outputs in one annotated `main.tf`
- Show a complete, annotated single-file configuration in the README
- Keep the root wrapper thin by delegating validation and shared defaults to the child modules while retaining typed root overrides

### Removed

- **Breaking:** Remove distributed test files and the Makefile `test`, `clean-test`, `test-plan`, and `test-upgrade` targets; local test files remain ignored

- **Breaking:** Remove custom kubectl context aliases, automatic context switching, and shell-based kubeconfig cleanup
- **Breaking:** Remove `enable_feature_gates` and `enable_runtime_config` inputs and their Makefile overrides

### Fixed

- Reject fractional node counts, fractional ports, blank kubeconfig paths, invalid cluster names, and duplicate host-port/protocol mappings
- Normalize accepted port protocols to uppercase before passing them to Kind

[Unreleased]: https://github.com/nmdra/kind-recipes/compare/v0.1.0...HEAD
