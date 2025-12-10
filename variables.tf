variable "github_token" {
  description = "GitHub Personal Access Token"
  type        = string
  sensitive   = true
}

variable "repo_secret_value" {
  description = "Value for GitHub Actions secret REPO_SECRET"
  type        = string
  sensitive   = true
}

# Use a literal filename only (no path.module here)
variable "config_file" {
  description = "YAML config filename (relative to module path)"
  type        = string
  default     = "github-config.yaml"
}
