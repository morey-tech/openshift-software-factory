# Agents

Guidelines for AI agents working in this repository.

## READMEs

Keep README.md files up to date when making changes. If you add, remove, or rename files in a directory, update the corresponding README to reflect the current state. Every `operator/` and `instance/` folder, every component, and every top-level directory should have an accurate README.

## Architecture Decision Records

When a decision is made about how something should be structured, deployed, or configured, create an ADR in `docs/decisions/` following the MADR template in `docs/decisions/adr-template.md`. Use the naming convention `NNNN-title-with-dashes.md` with the next sequential number.

## Human Review and Local Commit Workflow

Do not add `Co-Authored-By` lines or any AI attribution to commit messages.

### 1. Implement Changes

Work directly on `main` by default. Do not create a branch, GitHub issue, or pull request unless explicitly requested. Preserve unrelated changes in the working tree.

### 2. Validate Changes

- Run checks appropriate to the change.
- Before committing, use local validation, read-only cluster inspection, and non-persisting server-side dry runs. Do not modify the cluster to validate uncommitted changes.
- Defer tests that require changed cluster resources until the approved commits have been pushed by the human and deployed through GitOps.
- Report test results and any validation that could not be completed.

### 3. Stop for Human Review Before Committing

After implementing and validating the changes, leave them uncommitted and include a concrete commit proposal in the final response. Propose messages for the completed changes, after reviewing the diff, rather than only describing a commit plan before implementation.

The review summary must include:

- What changed and why.
- Validation results and any checks deferred until GitOps deployment.
- An ordered list of proposed semantic commits, giving the exact Conventional Commit message and a brief description of what belongs in each commit. For a single logical change, one proposed commit is sufficient.
- Whether the changes remain uncommitted and undeployed.

Break distinct changes into separate commits, even when they were implemented in the same session or touch the same files. Group by purpose, not by file type: keep a feature's implementation, generated artifacts, directly related tests, and documentation together. Put dependencies before the changes that use them. Account for task-related changes accumulated across turns; exclude unrelated working tree changes from the proposal.

For example, a session adding a collector, its dashboard, and an independent deployment-retention adjustment could propose:

1. `feat(monitoring): collect pfSense SNMPv3 metrics` — collector configuration, credential references, and SNMP module.
2. `feat(monitoring): add pfSense dashboard` — dashboard generator and JSON, provisioning, validation, and related documentation.
3. `chore(monitoring): limit deployment revision history` — ReplicaSet retention settings and their documentation.

Wait for explicit approval to commit; a request to implement a change is not approval to commit it. If additional work changes the scope before approval, update the proposed messages and grouping to reflect the final diff.

### 4. Commit After Approval

After human review and explicit approval, create the approved local commits:

- Follow the reviewed commit sequence and messages. A request to commit approves the proposed changes; it does not authorize sweeping unrelated working tree changes into those commits.
- Split changes into semantic commits by logical purpose, such as a feature, a bug fix, or an independent documentation update. Keep implementation and its directly related tests or documentation together; do not split mechanically by file or combine unrelated changes.
- Stage only the reviewed files or hunks for each commit, preserving unrelated working tree changes. Each commit should be coherent and independently understandable, with dependencies ordered first.
- Use Conventional Commit messages in the form `type(scope): description`, with an optional scope. Common types include `feat`, `fix`, `docs`, `refactor`, `test`, `build`, `ci`, and `chore`.
- Write a concise, imperative description, for example `feat(devspaces): persist Codex state` or `docs: clarify agent commit workflow`. Mark breaking changes with `!` after the type/scope or a `BREAKING CHANGE:` footer explaining the impact.

### 5. Leave Push to the Human

The human manually pushes the commits to `main`. Agents must not push automatically. Report the local commits and leave this command for the human to run:

```bash
git push origin main
```

### 6. Deploy Through GitOps

Do not apply changes to the cluster before they have been reviewed, committed, and pushed. This includes direct `oc` or `kubectl` apply, create, patch, edit, delete, and rollout restart operations, as well as ad hoc test Jobs or locally rendered manifests applied "for validation". A request to implement or deploy a change does not authorize bypassing this workflow.

After the human pushes, let Argo CD reconcile the committed manifests rather than applying local files directly. Observe the rollout and run the deferred cluster checks against the GitOps-deployed resources. Report any failures without introducing uncommitted cluster fixes.
