# General Configuration
variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-west-2"
}

variable "environment" {
  description = "Environment name (e.g., prod, staging, dev)"
  type        = string
  default     = "prod"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "pretix"
}

# Domain Configuration
variable "domain_name" {
  description = "Primary domain name (e.g., antinvestor.tech)"
  type        = string
  default     = "antinvestor.tech"
}

variable "hosted_zone_id" {
  description = "Route53 hosted zone ID for the domain"
  type        = string
}

# VPC Configuration
variable "create_vpc" {
  description = "Whether to create a new VPC or use existing one"
  type        = bool
  default     = true
}

variable "vpc_id" {
  description = "Existing VPC ID (if create_vpc is false)"
  type        = string
  default     = ""
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of availability zones"
  type        = list(string)
  default     = ["us-west-2a", "us-west-2b", "us-west-2c"]
}

# Database Configuration
variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "db_allocated_storage" {
  description = "RDS allocated storage in GB"
  type        = number
  default     = 20
}

variable "db_multi_az" {
  description = "Enable Multi-AZ deployment for RDS"
  type        = bool
  default     = false
}

variable "db_backup_retention_period" {
  description = "RDS backup retention period in days"
  type        = number
  default     = 7
}

variable "db_username" {
  description = "Database username"
  type        = string
  default     = "pretix"
}

variable "db_name" {
  description = "Database name"
  type        = string
  default     = "pretix"
}

# Redis Configuration
variable "redis_node_type" {
  description = "ElastiCache Redis node type"
  type        = string
  default     = "cache.t3.micro"
}

variable "redis_num_cache_nodes" {
  description = "Number of cache nodes"
  type        = number
  default     = 1
}

# Elastic Beanstalk Configuration
variable "eb_instance_type" {
  description = "Elastic Beanstalk EC2 instance type"
  type        = string
  default     = "t3.small"
}

variable "eb_min_size" {
  description = "Minimum number of instances"
  type        = number
  default     = 1
}

variable "eb_max_size" {
  description = "Maximum number of instances"
  type        = number
  default     = 1
}

variable "eb_health_check_url" {
  description = "Health check URL path"
  type        = string
  default     = "/healthcheck/"
}

# Application Configuration
variable "pretix_instance_name" {
  description = "Pretix instance name"
  type        = string
  default     = "My Pretix Installation"
}

variable "pretix_currency" {
  description = "Default currency for pretix"
  type        = string
  default     = "EUR"
}

variable "pretix_admin_email" {
  description = "Admin email for initial setup"
  type        = string
  default     = "admin@antinvestor.tech"
}

# SMTP Configuration
variable "smtp_host" {
  description = "SMTP server hostname"
  type        = string
  default     = ""
}

variable "smtp_port" {
  description = "SMTP server port"
  type        = number
  default     = 587
}

variable "smtp_username" {
  description = "SMTP username"
  type        = string
  default     = ""
}

variable "smtp_from_email" {
  description = "From email address"
  type        = string
  default     = "tickets@antinvestor.tech"
}

# Secrets
variable "db_password_ssm_parameter" {
  description = "SSM parameter name for database password"
  type        = string
  default     = "/pretix/database/password"
}

variable "smtp_password_ssm_parameter" {
  description = "SSM parameter name for SMTP password"
  type        = string
  default     = "/pretix/smtp/password"
}

variable "pretix_admin_password_ssm_parameter" {
  description = "SSM parameter name for pretix admin password"
  type        = string
  default     = "/pretix/admin/password"
}

variable "pretix_secret_key_ssm_parameter" {
  description = "SSM parameter name for pretix secret key"
  type        = string
  default     = "/pretix/secret_key"
}

# ECR Configuration
variable "ecr_repository_name" {
  description = "ECR repository name"
  type        = string
  default     = "pretix"
}

variable "docker_image_tag" {
  description = "Docker image tag to deploy"
  type        = string
  default     = "latest"
}

# Monitoring
variable "enable_cloudwatch_alarms" {
  description = "Enable CloudWatch alarms"
  type        = bool
  default     = true
}

# Backup Configuration
variable "enable_automated_backups" {
  description = "Enable automated backups for RDS and EFS"
  type        = bool
  default     = true
}
