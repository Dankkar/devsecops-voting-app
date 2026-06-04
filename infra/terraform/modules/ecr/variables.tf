variable "project_name" {
  description = "Project name used for resource naming."
  type        = string
}

variable "environment" {
  description = "Environment name such as staging or prod."
  type        = string
}

variable "repositories" {
  description = "Application repository names to create."
  type        = list(string)
  default     = ["vote", "result", "worker"]
}

variable "keep_image_count" {
  description = "Number of recent images to retain per repository."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Common tags to apply to resources."
  type        = map(string)
}
