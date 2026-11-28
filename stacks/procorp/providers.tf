# The provider block is intentionally empty.
#
# All three settings (url, email, api_token) are read from the environment:
#
#   JIRA_URL        https://washedbutclean.atlassian.net
#   JIRA_EMAIL      service account email  (svc_jac_terraform)
#   JIRA_API_TOKEN  service account API token
#
# Keeping them out of Terraform means the token never enters a .tf file, a
# .tfvars file, the state file or a plan artifact. CI supplies them from GitHub
# Actions environment secrets; locally direnv supplies them from .envrc.
#
# See .envrc.example at the repo root.
provider "jira" {}
