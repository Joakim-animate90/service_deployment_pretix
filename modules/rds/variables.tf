variable "vpc_id" {
  description = "VPC ID where RDS will be created"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for RDS"
  type        = list(string)
}

variable "instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Allocated storage in GB"
  type        = number
  default     = 20
}

variable "multi_az" {
  description = "Enable Multi-AZ deployment"
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Backup retention period in days"
  type        = number
  default     = 7
}

variable "username" {
  description = "Database username"
  type        = string
  default     = "pretix"
}

variable "database_name" {
  description = "Database name"
  type        = string
  default     = "pretix"
}

variable "password_ssm_parameter" {
  description = "SSM parameter name containing the database password"
  type        = string
}

variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "enable_automated_backups" {
  description = "Enable automated backups using AWS Backup"
  type        = bool
  default     = true
}
