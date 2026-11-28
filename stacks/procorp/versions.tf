terraform {
  # >= 1.7 is required for `import` blocks (see imports.tf). CI pins the exact
  # patch version in .github/workflows/*.yml.
  required_version = ">= 1.7.0"

  required_providers {
    jira = {
      source = "procorp-solutions/jira"

      # Pinned with `=`, not `~>`, on purpose:
      #   * 0.0.4 is the latest release (2026-02-20); 0.0.3 is the only other one.
      #   * The provider README advertises `~> 0.1`, which matches NO published
      #     release and fails to resolve. Do not copy that constraint.
      #   * Pre-1.0 providers make breaking changes in patch releases, so an
      #     exact pin is the only safe constraint here.
      version = "= 0.0.4"
    }
  }
}
