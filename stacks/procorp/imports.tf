# ---------------------------------------------------------------------------
# Import blocks -- adopting objects that already exist in Jira
# ---------------------------------------------------------------------------
# Config-driven import (Terraform >= 1.7). Uncomment a block, fill in the `id`,
# then:
#
#   terraform plan -generate-config-out=generated.tf   # inspect first
#   terraform plan                                     # expect "1 to import"
#   terraform apply                                    # on merge, via CI
#
# Delete the block once the import has applied and been merged. Leaving it in
# place is harmless but noisy: Terraform re-checks the object on every plan.
#
# This is the half of the lab that proves a provider can adopt an existing
# estate rather than only greenfield it. The per-resource ID formats below are
# taken from the provider docs. None of them has been round-tripped against a
# real object yet -- COMPARISON.md section 3 holds import support at 3/5 until
# an import is shown to produce an empty plan afterwards.

# --- Project ----------------------------------------------------------------
# ID format: the project KEY.
#
# import {
#   to = jira_project.sandbox
#   id = "TFPRO"
# }

# --- Group ------------------------------------------------------------------
# ID format: the group NAME. (gothub97 imports groups by UUID instead.)
#
# import {
#   to = jira_group.approvers
#   id = "tf-lab-approvers-tfpro"
# }

# --- Group membership -------------------------------------------------------
# ID format: "<group_name>/<account_id>".
# Note the for_each key is the accountId, so it appears twice.
#
# import {
#   to = jira_group_membership.approvers["712020:066fe7da-4d33-4074-9529-3dff7a2d0ba9"]
#   id = "tf-lab-approvers-tfpro/712020:066fe7da-4d33-4074-9529-3dff7a2d0ba9"
# }

# --- Issue types ------------------------------------------------------------
# ID format: the numeric issue type ID. Find them with:
#   curl -u "$JIRA_EMAIL:$JIRA_API_TOKEN" "$JIRA_URL/rest/api/3/issuetype"
#
# import {
#   to = jira_issue_type.baseline["access_request"]
#   id = "10100"
# }
#
# import {
#   to = jira_issue_type.baseline["access_review"]
#   id = "10101"
# }

# --- Issue type scheme ------------------------------------------------------
# ID format: the numeric scheme ID.
#
# import {
#   to = jira_issue_type_scheme.baseline
#   id = "10200"
# }

# --- Custom field -----------------------------------------------------------
# ID format: the full field ID including the prefix, e.g. "customfield_10050".
#
# import {
#   to = jira_custom_field.data_classification
#   id = "customfield_10050"
# }

# --- Permission scheme ------------------------------------------------------
# ID format: the numeric scheme ID.
#   curl -u "$JIRA_EMAIL:$JIRA_API_TOKEN" "$JIRA_URL/rest/api/3/permissionscheme"
#
# import {
#   to = jira_permission_scheme.baseline
#   id = "10300"
# }

# --- Workflow scheme --------------------------------------------------------
# ID format: the numeric scheme ID.
#
# import {
#   to = jira_workflow_scheme.baseline
#   id = "10400"
# }
