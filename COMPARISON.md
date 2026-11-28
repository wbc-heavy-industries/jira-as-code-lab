# Provider comparison — Jira configuration as code

Evaluation of two community Terraform providers against one identical baseline
(`baseline/baseline.yaml`) in a sandbox Jira project.

**Work item:** [FL-121](https://washedbutclean.atlassian.net/browse/FL-121) ·
**Epic:** [FL-7](https://washedbutclean.atlassian.net/browse/FL-7)

| | `procorp-solutions/jira` | `gothub97/atlassian` |
|---|---|---|
| Version under test | `0.0.4` (pinned `=`) | `0.4.0` (pinned `=`) |
| Released | 2026-02-20 | 2026-06-17 |
| Releases to date | 2 (`0.0.3`, `0.0.4`) | 6 (`0.1.0` → `0.4.0`) |
| Scope | Jira Cloud | Jira Cloud + Confluence |
| Resources / data sources | 10 / 6 | 25 / 16 |
| Auth env vars | `JIRA_URL`, `JIRA_EMAIL`, `JIRA_API_TOKEN` | `ATLASSIAN_URL`, `ATLASSIAN_EMAIL`, `ATLASSIAN_API_TOKEN` |
| Protocol | 6.0 | 6.0 |
| Source | [github](https://github.com/procorp-solutions/terraform-provider-jira) · 7 commits · 0 stars | [github](https://github.com/gothub97/terraform-provider-atlassian) · 16 commits · 0 stars |

> **Status of this document.** Rows marked **(static)** were verified by
> inspecting the real provider schemas (`terraform providers schema -json`) and
> the published repositories at scaffold time — they are findings, not guesses.
> Rows marked **(needs apply)** cannot be scored without running `terraform
> apply` against the sandbox; they are left as `—` with the exact measurement to
> take. Fill them in after the first successful apply of both stacks.

Scores are 1–5, where **5** = production-ready with no caveats and **1** =
unusable for the baseline.

---

## Evaluation matrix

### 1. Resource coverage vs the baseline **(static)**

| | procorp | gothub97 |
|---|---|---|
| **Score** | **2** | **4** |

Baseline requirement by requirement:

| Baseline item | procorp | gothub97 |
|---|---|---|
| Sandbox project | ✅ `jira_project` | ✅ `atlassian_jira_project` |
| …with a project template (board) | ❌ no `project_template_key` | ✅ `project_template_key` |
| `prevent_destroy` on the project | ✅ (Terraform feature, provider-independent) | ✅ |
| Issue types × 2 | ✅ `jira_issue_type` | ✅ `atlassian_jira_issue_type` |
| Issue type **scheme** | ✅ `jira_issue_type_scheme` | ❌ no resource |
| …attached to the project | ✅ `issue_type_scheme_id` on the project | ❌ no attachment path |
| Custom field (select) | ⚠️ shell only | ⚠️ shell only |
| …select **options** | ❌ **neither** (gap G1) | ❌ **neither** (gap G1) |
| …field on a screen / required | ❌ no resource | ✅ `screen`, `screen_scheme`, `field_configuration` |
| Group | ✅ `jira_group` | ✅ `atlassian_jira_group` |
| Group membership from a variable list | ✅ by group **name** | ✅ by group **UUID** |
| Permission scheme | ✅ `jira_permission_scheme` | ✅ `atlassian_jira_permission_scheme` |
| …`ADMINISTER_PROJECTS` → group | ✅ | ✅ |
| …attached to the project | ✅ `permission_scheme_id` on the project | ✅ `atlassian_jira_project_permission_scheme` |
| Workflow scheme | ✅ `jira_workflow_scheme` | ✅ `atlassian_jira_workflow_scheme` |
| …attached to the project | ✅ `workflow_scheme_id` on the project | ❌ **no attachment path** (gap G4) |
| Actual workflow (To Do → In Review → Approved/Rejected) | ❌ **no `jira_workflow` resource** (gap G2) | ✅ `atlassian_jira_workflow` with statuses, transitions, validators, conditions, post-functions |
| Custom statuses | ❌ | ✅ `atlassian_jira_status` |
| Automation rules | ✅ `jira_automation_rule` — **only provider with this** | ❌ |
| Confluence | ❌ out of scope | ✅ `confluence_space` + permissions |
| Notification / security schemes, priorities, project roles | ❌ | ✅ |

**Reading:** gothub97 covers roughly twice the surface and is the only one that
can build the workflow the baseline asks for. procorp's one unique capability is
`jira_automation_rule`. Each provider can express part of the baseline the other
cannot, which is the single most important finding here — see
[Gaps & workarounds](#gaps--workarounds).

### 2. Plan accuracy / idempotency **(needs apply)**

| | procorp | gothub97 |
|---|---|---|
| **Score** | — | — |

**Measurement.** Already automated: `terraform-apply.yml` runs
`terraform plan -detailed-exitcode` immediately after every apply and writes
`Idempotency: clean` or `DIRTY` to the run summary. Merge once, then read the
job summary for each stack.

Score 5 = empty second plan. 3 = cosmetic perpetual diff (e.g. a computed
field re-ordering). 1 = the provider wants to replace real resources on every
plan.

Things to look for specifically:

- **procorp** `jira_permission_scheme.permissions` is a list of objects. Jira
  returns grants in its own order, so a provider that does not sort them will
  show a permanent diff. Watch this one.
- **gothub97** `atlassian_jira_permission_scheme.permission` blocks carry a
  computed `id` per grant, which is the usual cause of grant churn.
- **gothub97** `atlassian_jira_workflow` `status.status_id` is computed after
  creation; check it does not force replacement on the next plan.
- **gothub97** `assignee_type` and `default_workflow` are `optional/computed`,
  so leaving them unset should be stable — confirm.

### 3. Import support **(partly static)**

| | procorp | gothub97 |
|---|---|---|
| **Score** | **3** | **3** |

**(static)** Both document an import ID format for every resource used in the
baseline, and both support Terraform ≥ 1.7 `import` blocks (protocol 6.0).
Pre-written, commented blocks for every baseline resource are in each stack's
`imports.tf`.

ID formats differ in ways that will catch you out:

| Resource | procorp | gothub97 |
|---|---|---|
| Project | project key (`TFPRO`) | project key (`TFGOT`) |
| Group | group **name** | group **UUID** |
| Group membership | `name/accountId` | `uuid/accountId` |
| Custom field | `customfield_10050` | `customfield_10050` |
| Workflow | n/a | workflow **entity UUID** |

**(needs apply)** Score 5 requires that an imported resource produces an empty
plan afterwards. Neither provider documents whether `-generate-config-out`
produces valid HCL. Test: create an object in the Jira UI, import it, run
`plan`, and record whether the plan is empty. Held at 3 until measured.

### 4. Drift detection fidelity **(needs apply)**

| | procorp | gothub97 |
|---|---|---|
| **Score** | — | — |

**Measurement.** `drift-detect.yml` runs nightly and on demand. Make a specific
UI change, run the workflow, and record whether it is caught:

| UI change | Caught by procorp? | Caught by gothub97? |
|---|---|---|
| Rename the project | | |
| Change the project lead | | |
| Add a user to `tf-lab-approvers-*` | | |
| Remove `ADMINISTER_PROJECTS` from the group | | |
| Rename an issue type | | |
| Add a select option to Data Classification | **No** — not managed (G1) | **No** — not managed (G1) |
| Detach the permission scheme from the project | | |

Score 5 = every managed attribute is refreshed and drift is reported. A provider
whose `Read` only fetches the ID and never the attributes will report a clean
plan while Jira has silently diverged — the most dangerous possible failure for
a compliance use case, and worth checking explicitly rather than assuming.

### 5. Error message quality **(needs apply)**

| | procorp | gothub97 |
|---|---|---|
| **Score** | — | — |

**Measurement.** Run these four deliberate failures against each stack and
record whether the message names the field and the cause, or just surfaces a
raw HTTP status:

1. Invalid project key (`key = "tf-lab"` — lowercase, has a hyphen).
2. Duplicate project key (apply a second project with the same key).
3. Bad `lead_account_id` (a plausible but non-existent accountId).
4. Revoked API token (clear `JIRA_API_TOKEN` to a wrong value).

Score 5 = diagnostic names the attribute and the Jira error. 1 = bare
`400 Bad Request` with no attribute path.

### 6. Documentation quality **(static)**

| | procorp | gothub97 |
|---|---|---|
| **Score** | **2** | **4** |

**procorp — three verified docs defects:**

1. The README's install snippet pins `version = "~> 0.1"`. Only `0.0.3` and
   `0.0.4` exist, and `~> 0.1` matches **neither** — copying the provider's own
   README gives you an unresolvable constraint. (Verified against
   `registry.terraform.io/v1/providers/procorp-solutions/jira/versions`.)
2. `docs/resources/issue_type.md` lists `description` under **Required**. The
   real schema has it **optional**.
3. `docs/resources/workflow_scheme.md` lists `default_workflow` under
   **Required**. The real schema has it **optional**.

Every resource has a doc page with examples, and the field-type and permission-key
reference tables are genuinely useful. But a doc set with three
required/optional errors in the handful of pages needed for one baseline cannot
be trusted without checking the schema.

**gothub97:** doc page per resource, each with examples, argument reference and
an import stanza; nested blocks documented to the right depth (the workflow page
covers validators, conditions and post-functions). Its docs example also pins
the stale `~> 0.1`, which would silently resolve to the much older `0.1.x`
schema. One minor mismatch found: the workflow `condition.operator` is
documented Required but is optional in the schema. No resource needed by the
baseline was undocumented or mis-documented in a way that broke `validate`.

Both configurations in this repo pass `terraform validate` against the real
schemas, so the argument names used here are confirmed correct for these two
versions.

### 7. Release cadence / maintenance risk **(static)**

| | procorp | gothub97 |
|---|---|---|
| **Score** | **1** | **2** |

| | procorp | gothub97 |
|---|---|---|
| Releases | 2 | 6 |
| Commits | 7 | 16 |
| Stars | 0 | 0 |
| Last push | 2026-02-20 | 2026-06-17 |
| Months since last release | ~9 | ~5 |
| Contributors | effectively 1 | effectively 1 |
| Open-source community | none evident | none evident |

Both are single-maintainer projects with no community, no stars and no evidence
of a release process. **Neither has a bus factor above 1.** gothub97 scores
marginally higher only for being more recent and more active. The honest reading
is that both carry a real risk of being abandoned, and any production use needs
a fork-and-maintain plan budgeted in advance.

### 8. License clarity **(static)**

| | procorp | gothub97 |
|---|---|---|
| **Score** | **2** | **1** |

**procorp — contradictory.** `README.md` line 121 states "This project is
licensed under the MIT License — see [LICENSE] for details." The `LICENSE` file
in the repository is **MPL-2.0** (confirmed by GitHub's license API). MIT and
MPL-2.0 impose materially different obligations: MPL-2.0 carries a per-file
copyleft that MIT does not. A contradiction between README and LICENSE is
exactly the ambiguity a procurement or legal review will stop on. Resolvable —
the actual `LICENSE` file normally governs — but it needs a written answer from
the maintainer.

**gothub97 — absent.** `README.md` line 166 says "See [LICENSE] for details."
**There is no `LICENSE` file in the repository** (verified: HTTP 404 on the raw
path, and GitHub's license API reports none). With no license granted, default
copyright applies: all rights reserved. Strictly, there is no grant permitting
redistribution or derivative works, which makes the fork-and-maintain mitigation
for the maintenance risk above legally unavailable. **This is the single hardest
blocker in this evaluation** and it needs resolving with the maintainer before
any production use.

### 9. Production readiness **(static, pending the needs-apply rows)**

| | procorp | gothub97 |
|---|---|---|
| **Score** | **1** | **2** |

Neither provider is production-ready for a governed Jira estate today.

- Both are `0.x` and pre-1.0: no API stability promise, so every upgrade is a
  breaking-change review. Hence `=` pins, not `~>`.
- Both are single-maintainer with no community.
- **Neither covers JSM (Jira Service Management) or Assets / Insight.** No
  queues, request types, SLAs, approvals, object schemas or object types. If
  service-desk configuration or a CMDB is in scope, these providers do not
  address it at all and the work falls to the REST API or scripts.
- Neither can manage select-field options (G1) — so no provider here can fully
  express even a single-select custom field.
- Neither can be relied on for workflow *and* project-attachment in one tool
  (G2 + G4).

gothub97 edges ahead on capability; procorp edges ahead on license. Neither
clears the bar on its own.

---

## Gaps & workarounds

| | Gap | Affects | Impact | Workaround |
|---|---|---|---|---|
| **G1** | **Select-field options cannot be managed.** Neither `jira_custom_field` nor `atlassian_jira_field` has an `options` attribute; both create the field shell only. Verified in both schemas. | **Both** | The baseline's `Public / Internal / Confidential / Restricted` values are not under version control. Editing the `options:` list in `baseline.yaml` produces **no plan diff** — which is worse than being unsupported, because the repo looks like it owns a value it does not. | `scripts/sync-field-options.py --stack <stack> --apply`. Reads the field ID and desired options straight from the stack's Terraform outputs, reconciles via `POST /rest/api/3/field/{id}/context/{ctx}/option`. Additive and idempotent; never deletes an option, because deleting one rewrites the stored value on every issue that used it. |
| **G2** | **procorp cannot create a workflow.** `jira_workflow` exists as a data source only — there is no workflow resource. | procorp | The To Do → In Review → Approved/Rejected lifecycle cannot be expressed. `jira_workflow_scheme` can only point at a workflow that already exists. | Build the workflow in the Jira UI once, then reference it by name via `workflow_scheme.default_workflow`. Not as-code. The gothub97 stack builds it properly. |
| **G3** | **procorp cannot set a project template.** No `project_template_key` on `jira_project`. | procorp | A software project may be created without a configured board, so `TFPRO` and `TFGOT` are not identical even though the baseline intent is. | None via the provider. Configure the board manually, or accept the difference and note it when demoing. |
| **G4** | **gothub97 cannot attach a workflow scheme or issue type scheme to a project.** No `workflow_scheme_id` / `issue_type_scheme_id` on `atlassian_jira_project`, and no `atlassian_jira_project_workflow_scheme` or `..._issue_type_scheme` resource. Only the permission, notification and security schemes have attachment resources. | gothub97 | The workflow and workflow scheme are created correctly but **dangle**, unattached to `TFGOT`. The two baseline issue types exist globally but are not added to the project. The most capable provider cannot finish the wiring. | Attach manually in the UI, or `PUT /rest/api/3/workflowscheme/project`. Marked with a `TODO: verify` in `stacks/gothub97/main.tf` in case a release after `0.4.0` adds it. |
| **G5** | **Site-global name collisions.** Only *projects* are project-scoped in Jira. Issue types, custom fields, groups, workflows, workflow schemes and permission schemes are all **site-global**, so two stacks on one site collide by name and whichever applies second fails or silently adopts the other's object. Not a provider defect — a Jira data-model fact that bites any multi-stack setup. | **Both** | Without mitigation the two stacks cannot coexist on one Jira site at all. | `var.namespace` (`TFPRO` / `TFGOT`) suffixes every global object: `Access Request (TFPRO)`, `tf-lab-approvers-tfgot`. Set it to `""` when a single stack owns a site. |
| **G6** | **No JSM, no Assets / Insight.** Neither provider models request types, queues, SLAs, approvals, object schemas or object types. | **Both** | Anything service-desk or CMDB shaped is entirely outside Terraform. | REST API or scripts. Out of scope for this lab; call it out explicitly in any recommendation. |

---

## Recommendation

**Do not put either provider in the path of a production Jira estate yet.**

**For this lab and for demonstrating the GitOps control pattern:** use
**`gothub97/atlassian`** as the primary. It covers roughly twice the surface, is
the only one that can build a real workflow as code, has materially better
documentation, and is the more recently maintained of the two. Keep the
`procorp` stack as the comparison arm and as the only way to reach
`jira_automation_rule`.

**Three conditions before anything beyond a sandbox:**

1. **Resolve the gothub97 license.** There is no `LICENSE` file, so no rights
   are granted. This is a blocker, not a caveat, and it also removes
   fork-and-maintain as a mitigation for the single-maintainer risk. Ask the
   maintainer to add one, or do not depend on the provider.
2. **Fill in the needs-apply rows.** Idempotency (§2) and drift fidelity (§4)
   are the two rows that decide whether this pattern delivers its actual value.
   A provider that reports a clean plan while Jira has drifted gives you an
   audit trail that lies — worse than no automation. Both are already automated;
   they need one merge and one deliberate UI change to populate.
3. **Budget for maintenance.** Both providers are single-maintainer with a bus
   factor of 1. Production use means planning to fork and maintain, with the
   capacity for it allocated up front.

**What is genuinely reusable regardless of which provider wins:** the control
pattern, not the provider. PR-gated plan, CODEOWNERS review, environment-gated
apply with a required reviewer, nightly drift detection that opens an auditable
issue, `prevent_destroy` on anything that holds data, and a provider-agnostic
desired state in `baseline/baseline.yaml`. That scaffolding survives swapping the
provider underneath it, and it is the part that maps onto an IAM/GRC control
narrative. If both providers are eventually rejected, the same workflows can
drive a thin REST-API script with the review and audit properties intact.

**Where the baseline would land today, honestly:** neither stack can fully
express it. procorp cannot build the workflow (G2); gothub97 cannot attach it
(G4); neither can manage the field options (G1). The baseline is only fully
satisfiable by combining both providers plus a REST script — which is itself the
headline result of this evaluation.
