terraform {
  # >= 1.7 is required for `import` blocks (see imports.tf). CI pins the exact
  # patch version in .github/workflows/*.yml.
  required_version = ">= 1.7.0"

  required_providers {
    atlassian = {
      source = "gothub97/atlassian"

      # Pinned with `=`, not `~>`:
      #   * 0.4.0 is the latest of six releases (0.1.0 -> 0.4.0, 2026-06-17).
      #   * The provider's own docs example still shows `~> 0.1`, which would
      #     resolve to 0.1.x and silently give you a much older schema.
      #   * Pre-1.0 providers make breaking changes in minor releases.
      version = "= 0.4.0"
    }
  }
}
