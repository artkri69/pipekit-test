variable "k3d_cluster_name" {
  description = "Name of the local k3d cluster"
  type        = string
  default     = "infra-takehome"
}

variable "k3s_version" {
  description = "k3s image version used by k3d"
  type        = string
  default     = "v1.30.6-k3s1"
}

variable "postgres_port" {
  description = "Local PostgreSQL port"
  type        = number
  default     = 5432
}

variable "postgres_password" {
  description = "Password for the postgres superuser"
  type        = string
  default     = "postgres"
  sensitive   = true
}

variable "postgrest_db_user" {
  description = "Database superuser used by PostgREST"
  type        = string
  default     = "postgrest_app"
}

variable "postgrest_db_password" {
  description = "Password for the PostgREST database user"
  type        = string
  default     = "postgrest_app_password"
  sensitive   = true
}
