# jira-as-code-lab

Manage Jira Cloud configuration with Terraform through a GitOps pull-request
workflow, and compare two community Terraform providers on the same baseline.

**Repo:** `wbc-heavy-industries/jira-as-code-lab` ·
**Work item:** [FL-121](https://washedbutclean.atlassian.net/browse/FL-121) ·
**Epic:** [FL-7](https://washedbutclean.atlassian.net/browse/FL-7) ·
**Site:** `washedbutclean.atlassian.net`

---

## Why this exists

Jira configuration normally changes by someone clicking in an admin UI. There is
no diff, no review, no approval and no audit trail — the change just happens.
For anything access-related that is a control gap.

This repo moves Jira configuration behind the same controls as code:

| Control | How it is enforced here |
|---|---|
| Peer review | Branch protection + `CODEOWNERS`; nothing reaches `main` directly |
| Change preview | `terraform plan` runs on the PR and is posted as a comment |
| Explicit approval | `terraform apply` is gated on a GitHub Environment with a required reviewer |
| Least privilege | `ADMINISTER_PROJECTS` is held by one named group, not by individuals |
| Audit trail | Every change is a commit, a PR, a plan and an apply log |
| Detection | A nightly plan opens a GitHub issue when Jira drifts from the repo |
| Blast-radius limit | `prevent_destroy` on the projects; a dedicated service account, never a personal admin token |

The second purpose is the evaluation in [`COMPARISON.md`](COMPARISON.md): the
same baseline is implemented twice, once per provider, so their differences are
visible rather than theoretical.

---

## Architecture

```mermaid
flowchart TB
    subgraph dev["Local"]
        direction LR
        E["baseline/baseline.yaml<br/><i>provider-agnostic desired state</i>"]
        P["pre-commit<br/>fmt · validate · tflint · detect-secrets"]
        E --> P
    end

    subgraph gh["GitHub"]
        direction TB
        PR["Pull request<br/><i>feat/* → main</i>"]
        PLAN["<b>terraform-pr.yml</b><br/>fmt-check · init · validate<br/>tflint · plan<br/><i>matrix: both stacks</i>"]
        CMT["Plan posted as a<br/>sticky PR comment"]
        REV["Review gate<br/><i>1 approval · CODEOWNERS<br/>· required checks</i>"]
        MAIN["main"]
        APPLY["<b>terraform-apply.yml</b><br/>apply + idempotency re-plan"]
        ENV{{"Environment <b>jira-sandbox</b><br/><i>required reviewer</i>"}}
        DRIFT["<b>drift-detect.yml</b><br/>nightly plan -detailed-exitcode"]
        ISSUE["GitHub issue<br/><i>opened on drift</i>"]
    end

    subgraph state["State"]
        HCP[("HCP Terraform<br/><i>one workspace per stack</i><br/>remote state + locking")]
    end

    subgraph jira["Jira Cloud — washedbutclean"]
        direction LR
        TFPRO["<b>TFPRO</b><br/><i>procorp-solutions/jira 0.0.4</i>"]
        TFGOT["<b>TFGOT</b><br/><i>gothub97/atlassian 0.4.0</i>"]
    end

    SVC["svc_jac_terraform<br/><i>service account + API token</i>"]

    P --> PR
    PR --> PLAN --> CMT --> REV
    REV -->|merge| MAIN
    MAIN --> APPLY
    ENV -.->|blocks until approved| APPLY
    APPLY --> TFPRO
    APPLY --> TFGOT
    DRIFT -->|reads| TFPRO
    DRIFT -->|reads| TFGOT
    DRIFT -->|exit code 2| ISSUE
    ISSUE -.->|"encode it, or revert it"| PR

    PLAN <--> HCP
    APPLY <--> HCP
    DRIFT <--> HCP

    SVC -.->|auth| APPLY
    SVC -.->|auth| PLAN
    SVC -.->|auth| DRIFT

    classDef gate fill:#fff4e5,stroke:#d97706,stroke-width:2px
    classDef jiraNode fill:#e8f0fe,stroke:#1a73e8
    classDef warn fill:#fdecea,stroke:#d93025
    class ENV,REV gate
    class TFPRO,TFGOT jiraNode
    class ISSUE warn
```

### The two stacks

Both root modules read the **same** `baseline/baseline.yaml`. Every difference
between them is a provider capability difference, not a difference in intent.

| | `stacks/procorp` | `stacks/gothub97` |
|---|---|---|
| Provider | `procorp-solutions/jira` `= 0.0.4` | `gothub97/atlassian` `= 0.4.0` |
| Sandbox project | `TFPRO` | `TFGOT` |
| Env vars | `JIRA_*` | `ATLASSIAN_*` |
| HCP workspace | `jira-lab-procorp` | `jira-lab-gothub97` |
| Global-object namespace | `(TFPRO)` / `-tfpro` | `(TFGOT)` / `-tfgot` |

### Why names are namespaced

Only **projects** are project-scoped in Jira. Issue types, custom fields,
groups, workflows, workflow schemes and permission schemes are all
**site-global**. Two stacks on one Jira site would therefore fight over the same
objects by name, and whichever applied second would fail or silently adopt the
other's resource.

`var.namespace` suffixes every global object: `Access Request (TFPRO)` vs
`Access Request (TFGOT)`, `tf-lab-approvers-tfpro` vs `tf-lab-approvers-tfgot`.
Set it to `""` when a single stack owns a whole site. See gap **G5** in
[`COMPARISON.md`](COMPARISON.md).

---

## Repository layout

```
.
├── README.md                      this file
├── COMPARISON.md                  the provider evaluation matrix
├── CODEOWNERS                     who must review what
├── .envrc.example                 local credential template (direnv)
├── .pre-commit-config.yaml        fmt · validate · tflint · detect-secrets
├── .tflint.hcl
├── baseline/
│   └── baseline.yaml              provider-agnostic desired state (read by BOTH stacks)
├── stacks/
│   ├── procorp/                   root module — procorp-solutions/jira
│   │   ├── versions.tf            required_version + exact provider pin
│   │   ├── providers.tf           empty block; credentials come from the environment
│   │   ├── backend.tf             HCP Terraform; S3+DynamoDB alternative commented
│   │   ├── variables.tf
│   │   ├── main.tf                locals + resources
│   │   ├── outputs.tf
│   │   ├── imports.tf             pre-written import blocks for adopting existing objects
│   │   ├── .terraform.lock.hcl    committed, locked for linux_amd64 + darwin_arm64/amd64
│   │   └── terraform.tfvars.example
│   └── gothub97/                  root module — gothub97/atlassian (same file set)
├── scripts/
│   └── sync-field-options.py      workaround for gap G1 (select options)
└── .github/
    ├── pull_request_template.md
    └── workflows/
        ├── terraform-pr.yml       on PR: fmt · init · validate · tflint · plan → PR comment
        │                           (no path filter — see README on required checks)
        ├── terraform-apply.yml    on push to main: apply, gated on the jira-sandbox environment
        └── drift-detect.yml       nightly: plan -detailed-exitcode → opens/updates an issue
```

---

## Setup

### 1. Prerequisites

```bash
brew install terraform tflint pre-commit direnv gh
pipx install detect-secrets
```

Terraform must be **≥ 1.7** (this repo is tested on `1.17.2`, which CI pins).
1.7 is the floor because `import` blocks are used in `imports.tf`.

### 2. Jira service account and tokens

Already created: **`svc_jac_terraform`**
(accountId `712020:447483b8-c6bf-4e83-b340-206966ceda75`), in
[Atlassian admin → Service accounts](https://admin.atlassian.com/o/6b39afa2-51f5-402f-8661-35f012419add/service-accounts).

**Never use a personal admin token.** A service account can be scoped, rotated
and revoked without touching a human's access, and every change in the Jira
audit log is attributable to automation rather than to a person.

#### Two tokens, not one

Service accounts can only issue **scoped** API tokens, and a token's scopes
**cannot be changed after creation**. Use that to your advantage — create two:

| Token | Scopes | Used by | Can it change Jira? |
|---|---|---|---|
| `jira-lab-ro` | `read:jira-work`, `read:jira-user`, `read:group:jira` | `terraform-pr`, `drift-detect`, your laptop | **No** |
| `jira-lab-rw` | the above plus `write:jira-work`, `manage:jira-project`, `manage:jira-configuration`, `write:group:jira` | `terraform-apply` only | Yes |

`manage:jira-configuration` is the scope that permits creating projects, custom
fields, schemes and workflows. Group management has no classic scope, so the
granular `read:group:jira` / `write:group:jira` are needed for
`tf-lab-approvers-*`. Grant `delete:group:jira` only if you intend Terraform to
be able to destroy groups.

This split is the point: **a leaked plan token cannot modify Jira.** Planning and
drift detection need read access only, so nothing that runs automatically and
unattended holds write capability. Only the human-approved apply job does.

#### The API URL is not the browse URL

Scoped tokens must go through the platform API gateway. They return **401**
against `https://washedbutclean.atlassian.net`.

```
browse URL (for humans)   https://washedbutclean.atlassian.net
API base  (for Terraform) https://api.atlassian.com/ex/jira/b8807c33-518e-442d-b49e-6c71b22c87ba
```

So `JIRA_URL` / `ATLASSIAN_URL` must be set to the **gateway** form. The cloudId
is recorded in `baseline/baseline.yaml` under `site.cloud_id`; re-derive it any
time with `curl -s https://washedbutclean.atlassian.net/_edge/tenant_info`.

> **No trailing slash.** Both providers build request URLs by plain
> concatenation (`BaseURL + "/rest/api/3/..."`) with no normalising, so a
> trailing slash yields a double slash and a 404.

A service account's email is of the form `<name>@serviceaccount.atlassian.com`.
Copy the exact address from its page in admin.atlassian.com rather than guessing.

### 3. Local credentials

```bash
# Store the tokens in the macOS Keychain. `-w` with no value prompts, so the
# token never enters your shell history.
security add-generic-password -a "$USER" -s jira-lab-token-ro -w
security add-generic-password -a "$USER" -s jira-lab-token-rw -w

cp .envrc.example .envrc
$EDITOR .envrc          # set JIRA_EMAIL
direnv allow
```

`.envrc` reads the token out of the Keychain at shell-entry time, so **no token
is ever written to disk in plaintext**. It defaults to the **read-only** token:
local runs should only ever plan, because applies belong in CI where the
approval gate and the audit trail are.

`.envrc` is gitignored; `.envrc.example` contains placeholders only.

To rotate a token: revoke it in admin.atlassian.com, create a replacement, then

```bash
security delete-generic-password -a "$USER" -s jira-lab-token-ro
security add-generic-password -a "$USER" -s jira-lab-token-ro -w
```

and update the corresponding GitHub environment secret.

### 4. HCP Terraform (remote state + locking)

State must be remote and locked: the apply job on `main` and the nightly drift
plan can otherwise race and corrupt state.

1. Sign up at [app.terraform.io](https://app.terraform.io) — the free tier is
   enough. Creating an organization is part of signup.
2. Create two workspaces, both with **Execution mode: Local**:
   - `jira-lab-procorp`
   - `jira-lab-gothub97`
3. Replace `<HCP_ORG>` in both `stacks/*/backend.tf` with your org name.
4. `terraform login` once.

> **Execution mode must be Local.** Terraform runs in GitHub Actions here; HCP
> is used only for state storage and locking. In the default "Remote" mode HCP
> would try to run the plan itself and would not have the `JIRA_*` environment
> variables.

An **S3 + DynamoDB** alternative is in each `backend.tf` in commented form.

### 5. Pre-commit

```bash
pre-commit install
detect-secrets scan > .secrets.baseline   # first time only
pre-commit run --all-files
```

### 6. Local verification (no credentials needed)

```bash
terraform fmt -recursive -check
for s in procorp gothub97; do
  terraform -chdir="stacks/$s" init -backend=false
  terraform -chdir="stacks/$s" validate
done
```

---

## GitHub configuration

### Repository and org

Org: **`wbc-heavy-industries`** (GitHub Free). Repo:
**`jira-as-code-lab`**, which must be **public**.

> **Keep the repo public.** On a GitHub **Free** org, branch protection,
> rulesets and Environments apply to **public** repos only — private repos need
> GitHub Team (~$4/user/month). Public + free org gives the full control set at
> no cost. The trade-off is that plan comments are world-readable (see
> [How secrets stay out of the repository](#how-secrets-stay-out-of-the-repository)),
> which is acceptable for a sandbox project and would not be for production.

#### Create the `platform-team` team

`CODEOWNERS` points every path at `@wbc-heavy-industries/platform-team`. Teams
are the reason an org is worth having here: review ownership expressed as a team
is how it works in a real estate, and it cannot be practised on a personal
account.

1. [Create the team](https://github.com/orgs/wbc-heavy-industries/new-team) —
   name it exactly `platform-team`.
2. Add yourself to it.
3. **Grant it `Write` access to the repo**: Settings → Collaborators and teams →
   Add team → `platform-team` → Write.

> **Step 3 is not optional and fails silently.** A team without at least write
> access to the repository is **not a valid code owner**. GitHub ignores the
> rule at merge time and surfaces the problem only in the CODEOWNERS editor
> view. After pushing, open a throwaway PR and confirm a review is actually
> requested from the team.

#### Self-approval, restated

An org does **not** let you approve your own pull request — not even as org
owner. With `Require approvals: 1` and no second member, your own PRs are
unmergeable. The approval that works solo is the **environment** gate below, and
that is where this repo puts the human decision. See the caveat under
[Branch protection](#branch-protection-on-main--already-configured).

### Environments

Two environments, deliberately split so that planning never waits on a human,
applying always does, and nothing unattended holds write access.

| Environment | Used by | Required reviewers | Token |
|---|---|---|---|
| `jira-sandbox-plan` | `terraform-pr.yml`, `drift-detect.yml` | **none** | `jira-lab-ro` (read-only) |
| `jira-sandbox` | `terraform-apply.yml` | **you** | `jira-lab-rw` (read-write) |

If the credentials lived only in the gated environment, every PR plan would also
block on an approval, and the plan comment — the thing a reviewer needs *before*
approving — would never appear.

Set these secrets in **each** environment, with the token differing between them:

| Secret | `jira-sandbox-plan` | `jira-sandbox` |
|---|---|---|
| `JIRA_URL` | `https://api.atlassian.com/ex/jira/b8807c33-518e-442d-b49e-6c71b22c87ba` | same |
| `JIRA_EMAIL` | the `svc_jac_terraform` email | same |
| `JIRA_API_TOKEN` | **`jira-lab-ro`** | **`jira-lab-rw`** |
| `TF_API_TOKEN` | HCP Terraform API token | same |

The workflows map `JIRA_*` onto `ATLASSIAN_*` themselves, so one set of secrets
drives both stacks.

### How secrets stay out of the repository

GitHub Actions secrets are **not stored in git**. They live encrypted in
repository settings, are decrypted only into the runner at job runtime, and are
automatically masked if echoed to a log. Making this repository public publishes
the *code*, never the secrets.

What keeps that true here:

- **`on: pull_request`, never `pull_request_target`.** On a public repo anyone
  can fork and open a PR. With `pull_request`, fork PRs receive **no secrets**
  and a read-only `GITHUB_TOKEN`. `pull_request_target` runs the *base* branch's
  workflow with full secrets against attacker-authored code, and is the most
  common way public Actions setups leak credentials. The plan job simply fails
  for fork PRs, which is the correct outcome.
- **Provider blocks are empty**, so credentials arrive only via the environment
  and cannot reach a `.tf` file, a `.tfvars` file, the state file or a plan.
- **Plan files are never uploaded as artifacts** — only a trimmed text summary.
- **`.gitignore` covers** `.envrc`, `*.tfvars` (keeping `*.tfvars.example`),
  `*.tfstate*` and `crash.log`.
- **`detect-secrets` runs in pre-commit**, so a pasted credential fails the
  commit rather than reaching a branch.
- **`persist-credentials: false`** on every checkout, so `GITHUB_TOKEN` is not
  left in `.git/config` for a later step to pick up.

Two residual exposures to be aware of rather than surprised by:

- **Plan output is posted publicly.** On a public repo the plan comment is
  world-readable. It contains no credentials — but it does contain Atlassian
  accountIds, group names and project structure. That is acceptable for a
  sandbox project; it would not be for a production estate, where the repo
  should be private (GitHub Pro / Team) or the comment reduced to a summary.
- **Terraform state can contain resource attributes.** State lives in HCP
  Terraform, never in git, and `*.tfstate*` is gitignored. The API token is
  provider configuration rather than a resource attribute, so it is not written
  to state.

### Branch protection on `main` — already configured

Applied via the API; verify or change at
[Settings → Branches](https://github.com/wbc-heavy-industries/jira-as-code-lab/settings/branches).

| Setting | State | Why |
|---|---|---|
| Require a pull request before merging | **on** | no direct commits to `main` |
| Required approvals | **0** | see below |
| Require review from Code Owners | **off** | see below |
| Dismiss stale approvals on new commits | **on** | an approval covers the code it was given for |
| Require status checks | **on**, strict | `plan (procorp)`, `plan (gothub97)` |
| Require branches to be up to date | **on** | plan is computed against current `main` |
| Require conversation resolution | **on** | review comments cannot be ignored |
| Force pushes | **blocked** | history is the audit trail |
| Deletions | **blocked** | |
| Enforce on administrators | **on** | the rules apply to you too |

#### The two rules that are deliberately off

Both are off for the same single reason: **GitHub never lets you approve your own
pull request.** On a one-person repo, each of these makes every PR permanently
unmergeable rather than merely reviewed.

- **Required approvals: 0.** With `1`, your own PRs can never be merged.
- **Require review from Code Owners: off.** This is the subtle one. It demands an
  *approving review from a code owner* — so with you as the only member of
  `platform-team`, it reintroduces exactly the same deadlock even though
  approvals are set to 0. Enabling it would silently undo the choice above.

**CODEOWNERS is still doing real work.** It automatically requests review from
`@wbc-heavy-industries/platform-team` on every PR, documents accountable
ownership per path, and is validated by GitHub (`gh api
repos/wbc-heavy-industries/jira-as-code-lab/codeowners/errors` returns zero
errors). What it is not, right now, is a hard merge gate.

**The human approval gate is real, and it is the environment.** GitHub *does*
permit approving your own *deployment*, so `terraform apply` genuinely cannot run
until a human clicks approve. Nothing in this configuration is bypassed or
pretended.

To upgrade to the full control set, invite a second account to the org, add it to
`platform-team`, then set required approvals to `1` and turn on code owner
reviews. No other change is needed.

#### Deployment environments — already configured

| Environment | Reviewers | Branches | Token to store |
|---|---|---|---|
| `jira-sandbox-plan` | none | any | **read-only** |
| `jira-sandbox` | `rdc-wbc` | **`main` only** | **read-write** |

`jira-sandbox` is restricted to the `main` branch, so the read-write token cannot
be reached from a feature branch even by a workflow that asked for it.

`prevent_self_review` is **off** on `jira-sandbox` — deliberately, since it is
what makes the solo approval possible. Turn it on if a second reviewer joins.

## Demo script (5–10 minutes)

Have these tabs open: the Jira project, the repo's Actions tab, and a terminal.

### 0 · Before you start (30s)

```bash
terraform -chdir=stacks/gothub97 output project_url
```

Open `TFGOT` in Jira. Show **Project settings → People / Permissions**:
`ADMINISTER_PROJECTS` is held by `tf-lab-approvers-tfgot`, and that group has
exactly one member. *"This is the current state, and all of it is in git."*

### 1 · Make a change the right way (90s)

```bash
git switch -c feat/add-approver
```

Edit `baseline/baseline.yaml` and add an accountId under
`groups.approvers.members`:

```yaml
    members:
      - 712020:066fe7da-4d33-4074-9529-3dff7a2d0ba9
      - 712020:447483b8-c6bf-4e83-b340-206966ceda75   # svc_jac_terraform
```

```bash
git commit -am "Add service account to tf-lab-approvers (FL-121)"
git push -u origin feat/add-approver
gh pr create --fill
```

> Use a **group member** or an **issue type** as the demo change. Adding a
> *Data Classification option* looks like the obvious edit but produces **no
> plan diff** — neither provider manages select options (gap **G1**). Mentioning
> that out loud is a good demo beat; discovering it live is not.

### 2 · Show the plan on the PR (90s)

The `terraform-pr` workflow runs for both stacks. Point out:

- Two plan comments, one per stack, each showing
  `+ 1 to add` for the group membership.
- The checks list: `plan (procorp)`, `plan (gothub97)` — both required.
- The PR template's plan-reviewed and rollback sections.
- *"Nothing has touched Jira yet. This is a preview."*

### 3 · Approve and merge (30s)

Approve the PR (or merge, if demoing solo — see the caveat above). CODEOWNERS
requested the review; the required checks gate the merge button.

### 4 · Approve the environment gate (60s)

`terraform-apply` starts on `main` and immediately pauses:
**"Review pending deployments → jira-sandbox"**.

*"This is the second gate. Merging the code was not the same as changing Jira."*

Approve it. Watch the apply, then the **idempotency re-plan** that runs straight
after — `No changes` is the provider proving it is well-behaved, and the result
feeds §2 of `COMPARISON.md`.

### 5 · Show the change in Jira (30s)

Refresh the group in Jira. The new member is there. *"Code review added that
person, and the PR is the audit record of who approved it and why."*

### 6 · Break it on purpose, then catch it (2 min)

In the Jira UI, add some other user to `tf-lab-approvers-tfgot` by hand — a
privilege escalation that bypassed review entirely.

```bash
gh workflow run drift-detect.yml
```

The nightly job runs on demand too. `terraform plan -detailed-exitcode` returns
**2**, and the workflow opens an issue titled **"Drift detected:
stacks/gothub97"** containing the diff, the timestamp and the two ways to
resolve it:

1. The UI change was wrong → re-run `terraform-apply` to revert Jira.
2. The UI change was right → open a PR that encodes it in `baseline.yaml`.

*"The UI is still there and people can still use it. The difference is that now
it gets noticed, and there is a dated artifact saying so."*

### 7 · Close (30s)

Open [`COMPARISON.md`](COMPARISON.md) and land the headline finding: **the
baseline is not fully satisfiable by either provider alone.** procorp cannot
build the workflow (G2); gothub97 cannot attach it (G4); neither can manage the
field options (G1). The reusable asset is the control pattern, not the provider.

---

## Operations

### Everyday change

Branch → edit `baseline/baseline.yaml` (or a stack's `.tf`) → PR → read the plan
comment → approve → merge → approve the environment gate → verify in Jira.

Never `terraform apply` from a laptop against the sandbox. It works, and it
defeats the entire point.

### Adopting an object that already exists

Each stack's `imports.tf` has a commented `import` block for every baseline
resource, with the ID format documented (they differ between the providers —
groups import by name in procorp and by UUID in gothub97).

```bash
# inspect what Terraform would write
terraform -chdir=stacks/procorp plan -generate-config-out=generated.tf
```

Uncomment the block, fill in the `id`, open a PR. The plan should say
`1 to import`. Delete the block after it has applied.

### Destroy / recreate safety

Both sandbox projects carry:

```hcl
lifecycle {
  prevent_destroy = true
}
```

A Jira project cannot be deleted and recreated without losing every issue in it.
Any plan that wants to replace the project **will fail at apply time, by
design**.

If you hit it: do not remove the lifecycle block. Work out why Terraform wants a
replacement (usually a `ForceNew` attribute like `key` or `project_type_key`
changing), and either revert that change or `terraform state mv` / re-import
instead.

### Select-field options (gap G1)

Neither provider manages them.

```bash
scripts/sync-field-options.py --stack gothub97            # dry run
scripts/sync-field-options.py --stack gothub97 --apply    # write
```

It reads the field ID and the desired options from the stack's Terraform
outputs, so `baseline.yaml` stays the single source of truth. Additive and
idempotent; it never deletes an option.

### Provider upgrades

Both providers are pinned with `=`, not `~>`, because both are pre-1.0 and make
breaking changes in patch releases. The provider READMEs both suggest `~> 0.1` —
for procorp that constraint matches **no published release at all**.

To upgrade:

```bash
# bump the version in stacks/<stack>/versions.tf, then
terraform -chdir=stacks/<stack> init -upgrade
terraform -chdir=stacks/<stack> providers lock \
  -platform=linux_amd64 -platform=darwin_arm64 -platform=darwin_amd64
```

Commit the updated `.terraform.lock.hcl` and let the PR plan show you what the
new schema wants to change.

`.terraform.lock.hcl` **is committed** for both stacks, locked for Linux CI and
both Mac architectures, so CI and local runs resolve byte-identical provider
binaries. CI runs `terraform init -lockfile=readonly` and fails rather than
silently re-resolving.

---

## Security notes

Credential handling is covered in detail under
[How secrets stay out of the repository](#how-secrets-stay-out-of-the-repository).
The rest of the posture:

- **Least-privilege tokens.** The plan and drift jobs hold a **read-only**
  scoped token; only the human-approved apply job holds a read-write one. Nothing
  that runs unattended can modify Jira.
- **Least-privilege workflow permissions.** `contents: read` everywhere, plus
  `pull-requests: write` for the plan comment and `issues: write` for the drift
  issue. Nothing can write to repository contents.
- **Every action pinned to a commit SHA**, with the version tag in a trailing
  comment, so a re-pointed or compromised tag cannot change what CI runs.
- **Applies are never cancelled** (`cancel-in-progress: false`) and are
  serialised (`max-parallel: 1`). A half-applied change holding a released state
  lock is the worst available outcome.
- **State is remote and locked** — one HCP workspace per stack, so the apply job
  and the nightly drift job cannot race.
- **Dedicated service account.** `svc_jac_terraform`, not a personal admin
  token, so automation's access is separately revocable and separately
  attributable in the Jira audit log.
- **`prevent_destroy`** on both projects, because a Jira project cannot be
  deleted and recreated without losing every issue in it.
- **Scopes are immutable.** An Atlassian token's scopes cannot be edited after
  creation, so widening access requires creating a new token — which is a
  deliberate, visible act rather than a silent settings change.

### Out of scope

Neither provider covers **JSM** (request types, queues, SLAs, approvals) or
**Assets / Insight** (object schemas, object types). If either is in scope,
budget for the REST API. See gap **G6** in [`COMPARISON.md`](COMPARISON.md).
