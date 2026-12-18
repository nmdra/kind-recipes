# Release procedure

Use semantic versions for releases of the reusable modules and root wrapper. A tag selects one revision containing both module subdirectories. Do not treat an untagged branch as a reproducible dependency.

This page describes the process; it does not create releases or tags.

## Version selection

- **Major:** incompatible inputs, outputs, defaults, resource addresses, state expectations, provider/OpenTofu requirements, or ownership behavior.
- **Minor:** backward-compatible capability with unchanged existing behavior.
- **Patch:** backward-compatible fixes and documentation.

The module extraction is **breaking**: root resources moved into child modules, feature/runtime enable flags were removed, the child requires a dedicated kubeconfig path, root kubeconfig and mapping defaults changed, and name suffixing and custom alias switching were removed. If a stable release line exists, use a new major version. For pre-1.0 projects, state the breaking boundary in the version policy; 0.x does not imply compatibility.

The OpenTofu migration is also breaking: configuration uses `.tofu`, Terraform cannot read it, apply/destroy targets prompt unless `AUTO_APPROVE=1`, and saved plans are not interchangeable between tools. The current release tag is `v0.2.0`, which recipes pin. If a future release uses another tag, update every recipe source before publishing.

There are no moved blocks, shims, or automatic migration. Release notes must say old state is unsafe for blind apply. The supported procedure is to back up work/data, destroy an approved disposable cluster with the prior configuration, and start fresh. Explicit state migration is outside the supported procedure.

## Prepare the release

1. Review prior tags and choose a version. Do not reuse or invent a tag for another revision.
2. Review module inputs/outputs, recipes, root wrapper, provider constraints, and docs together. Unless separately approved, keep: OpenTofu `~> 1.13.12`, Kind `~> 0.13.0`, Docker `~> 4.6.0`, Random `~> 3.9.1`. Record tested versions and provider selections.
3. Document breaking behavior, the fresh-start procedure, migration/rollback limits, and known limitations. Link [compatibility evidence](compatibility.md) and [issue #3](https://github.com/nmdra/kind-recipes/issues/3).
4. Run the [static checks](compatibility.md#opentofu-static-verification): formatting, root init with `-lockfile=readonly`, validation, `tofu test`, and local-module recipe validation. Record commands, versions, results, and skipped checks.
5. Run live acceptance only after separate approval for creation, replacement, fixture writes, destruction, and daemon-wide networking. A checklist does not authorize infrastructure commands.
6. Keep historical results separate. If no live run of the module layout occurred, say so. Full networking acceptance stays blocked unless the Gateway restart HTTP assertion passes. Do not claim conformance from status conditions alone.
7. Review the final diff. Exclude state, kubeconfig, private tfvars, saved plans, credentials, and raw diagnostics.

## Tag and publish

Get explicit approval before committing, tagging, pushing, or publishing a release. Tag the reviewed commit, preferably annotated or signed. Push only approved commits/tags and include evidence limits in release notes. Do not retag a published version; release fixes as a new version.

Do not create placeholder tags to make recipes resolve. Publish from the reviewed commit and update recipe refs if the tag differs. `v0.2.0` is published and current recipes pin it. After a new release, confirm both module sources in every recipe (including both in `networking`), then rerun `tofu init` with committed lockfiles and review the plan. The root uses local module directories.

Consumers can pin a reviewed tag:

```hcl
# Replace <published-tag> with the reviewed tag.
source = "git::https://github.com/nmdra/kind-recipes.git//modules/kind-cluster?ref=<published-tag>"
```

Use the same tag for the controller subdirectory.

## Rollback limits

A Git revert or tag change does not restore workloads or node-local data. Restoring state does not restore infrastructure. Use a previously tested configuration/provider/node-image combination, review replacement/destruction, get approval, and restore application backups separately. Never point old state at another release and assume compatibility.

For Terraform rollback, restore the previous commit, backed-up state, and previous lockfile before running Terraform again. Terraform cannot read `.tofu` files, and saved plans cannot be shared between Terraform and OpenTofu.
