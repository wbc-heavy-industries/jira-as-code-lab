# The provider block is intentionally empty.
#
# All three settings (url, email, api_token) are read from the environment:
#
#   ATLASSIAN_URL        https://washedbutclean.atlassian.net
#   ATLASSIAN_EMAIL      service account email  (svc_jac_terraform)
#   ATLASSIAN_API_TOKEN  service account API token
#
# Note the variable names differ from the procorp stack (JIRA_* there,
# ATLASSIAN_* here) even though the credentials are identical. .envrc.example
# exports both sets from one value.
#
# Keeping them out of Terraform means the token never enters a .tf file, a
# .tfvars file, the state file or a plan artifact.
provider "atlassian" {}
