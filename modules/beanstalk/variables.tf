variable "vpc_id" {
  description = "VPC ID where Elastic Beanstalk will be deployed"
  type        = string
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs for load balancer"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for instances"
  type        = list(string)
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.small"
}

variable "min_size" {
  description = "Minimum number of instances"
  type        = number
  default     = 1
}

variable "max_size" {
  description = "Maximum number of instances"
  type        = number
  default     = 1
}

variable "health_check_url" {
  description = "Health check URL path"
  type        = string
  default     = "/healthcheck/"
}

variable "instance_profile_name" {
  description = "IAM instance profile name"
  type        = string
}

variable "service_role_arn" {
  description = "Elastic Beanstalk service role ARN"
  type        = string
}

variable "ssl_certificate_arn" {
  description = "SSL certificate ARN"
  type        = string
}

variable "db_endpoint" {
  description = "RDS endpoint"
  type        = string
}

variable "db_port" {
  description = "RDS port"
  type        = number
}

variable "db_password" {
  description = "Database password"
  type        = string
  sensitive   = true
}

variable "redis_endpoint" {
  description = "Redis endpoint"
  type        = string
}

variable "redis_port" {
  description = "Redis port"
  type        = number
}

variable "efs_id" {
  description = "EFS file system ID"
  type        = string
}

variable "ecr_repository_url" {
  description = "ECR repository URL"
  type        = string
}

variable "docker_image_tag" {
  description = "Docker image tag"
  type        = string
  default     = "latest"
}

variable "domain_name" {
  description = "Domain name"
  type        = string
}

variable "pretix_instance_name" {
  description = "Pretix instance name"
  type        = string
}

variable "pretix_currency" {
  description = "Pretix currency"
  type        = string
}

variable "pretix_admin_email" {
  description = "Pretix admin email"
  type        = string
}

variable "smtp_host" {
  description = "SMTP host"
  type        = string
}

variable "smtp_port" {
  description = "SMTP port"
  type        = number
}

variable "smtp_username" {
  description = "SMTP username"
  type        = string
}

variable "smtp_from_email" {
  description = "SMTP from email"
  type        = string
}

variable "db_password_ssm_parameter" {
  description = "SSM parameter for database password"
  type        = string
}

variable "smtp_password_ssm_parameter" {
  description = "SSM parameter for SMTP password"
  type        = string
}

variable "pretix_admin_password_ssm_parameter" {
  description = "SSM parameter for Pretix admin password"
  type        = string
}

variable "pretix_secret_key_ssm_parameter" {
  description = "SSM parameter for Pretix secret key"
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

# Security Group IDs from other modules
variable "rds_client_sg_id" {
  description = "RDS client security group ID"
  type        = string
  default     = ""
}

variable "redis_client_sg_id" {
  description = "Redis client security group ID"
  type        = string
  default     = ""
}

variable "efs_client_sg_id" {
  description = "EFS client security group ID"
  type        = string
  default     = ""
}
