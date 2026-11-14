# Release procedure

Use semantic versions for reviewed releases of the reusable modules and root wrapper. A release tag selects one repository revision, including both module subdirectories. Do not treat an untagged default branch as a reproducible dependency.

This page defines a process. It does not create a release or a Git tag.

## Version selection

- **Major:** incompatible public inputs, outputs, defaults, resource addresses, state expectations, provider requirements, or ownership behavior.
- **Minor:** backward-compatible module capability with unchanged existing behavior.
- **Patch:** backward-compatible corrections and documentation fixes.

The reusable-module extraction is a **breaking change**. Root resources move into child modules. Feature/runtime enable flags are removed. The child module requires a dedicated kubeconfig path. Root kubeconfig and static mapping defaults change. Name suffixing and custom alias switching are removed.

Treat these changes as a breaking release, not a compatible refactor. If a stable release line exists, use a new major version. For a pre-1.0 project, explicitly document the breaking boundary under its published version policy. Do not imply compatibility only because the major version is zero.

There are no moved blocks, compatibility shims, or automatic migration implementation. Release notes must state that old state is unsafe for blind apply. The supported procedure is to back up work/data first. Then use the prior configuration to destroy an approved disposable cluster. Start with fresh state after destruction. Expert explicit migration is outside the supported procedure.

## Prepare the release

1. Review prior published tags. Then select the intended version. Do not invent or reuse a tag that already identifies another revision.
2. Review the module input/output contract, example roots, root wrapper, provider constraints, and documentation together. Unless a separate upgrade is approved, keep these constraints: Terraform `~> 1.15.0`, Kind `~> 0.13.0`, Docker `~> 4.6.0`, and Random `~> 3.9.1`.
3. In the changelog/release notes, document the breaking behavior, supported fresh-start procedure, and known limitations. Link [compatibility evidence](compatibility.md) and [Gateway issue #3](https://github.com/nmdra/kind-cluster-terraform/issues/3).
4. Run the [documented static checks](compatibility.md#verification). If a separately maintained local mock suite is available, record its revision and results separately. The repository does not distribute that suite. Record exact commands, versions, results, and checks not run. Verify that examples initialize and validate with their required provider selections.
5. Run live acceptance only after separate approval for creation, replacement, fixture writes, destruction, and any daemon-wide networking activity. A release checklist does not authorize infrastructure commands.
6. Keep historical results separate from new results. If no live run of the module layout occurred, say so. Full networking acceptance remains blocked unless evidence shows that the Gateway restart HTTP assertion passes. Do not hide issue #3 or claim conformance from status conditions alone.
7. Review the final diff. Make sure that the diff does not include state, kubeconfig, private tfvars, saved plans, credentials, or raw diagnostic bundles.

## Tag and publish after approval

Obtain explicit approval before a commit, tag, push, or release publication. On the reviewed release commit, create the approved version tag. Prefer an annotated or signed tag according to repository policy. Push only the approved commit/tag. Publish notes that describe the evidence limits. Do not retag a published version. Correct a released problem with a new version.

No tag command is required to implement the module extraction. Do not create a placeholder tag only to make examples resolve.

After publication, consumers can pin a reviewed tag:

```hcl
# Replace <published-tag> with the actual reviewed tag. This is a source template.
source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=<published-tag>"
```

When you combine these modules, use the same reviewed tag for the controller subdirectory. The examples currently use Git subdirectory sources with `?ref=main` until a compatible release tag is published. Replace `main` with the approved tag in every example source. This includes both sources in the networking example. Then rerun `terraform init` and review the resulting plan. The root wrapper continues to use local module directories.

## Rollback limits

A Git revert or tag change does not restore deleted Kubernetes workloads or node-local data. Restoration of Terraform state does not restore infrastructure. Use a previously tested configuration/provider/node-image combination. Review replacement/destruction and obtain approval. Restore application backups separately. Never point old state at a different release and assume compatibility.
