variable "region" {
  type    = string
  default = "us-east-1"
}

variable "alert_email" {
  description = "Where AWS Budgets sends cost alerts"
  type        = string
}

variable "github_repo" {
  description = "owner/name of the GitHub repo allowed to deploy, e.g. pradhumn/portfolio"
  type        = string
}

variable "create_github_oidc_provider" {
  description = "Set false if this AWS account already has the GitHub OIDC provider"
  type        = bool
  default     = true
}
