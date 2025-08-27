# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

# Database Outputs
output "rds_endpoint" {
  description = "RDS instance endpoint"
  value       = module.rds.endpoint
}

output "rds_hostname" {
  description = "RDS instance hostname without port"
  value       = split(":", module.rds.endpoint)[0]
}

output "rds_port" {
  description = "RDS instance port"
  value       = module.rds.port
}

output "rds_instance_id" {
  description = "RDS instance ID"
  value       = module.rds.instance_id
}

# Redis Outputs
output "redis_endpoint" {
  description = "Redis cluster endpoint"
  value       = module.redis.endpoint
}

output "redis_port" {
  description = "Redis cluster port"
  value       = module.redis.port
}

# EFS Outputs
output "efs_id" {
  description = "EFS file system ID"
  value       = module.efs.efs_id
}

output "efs_dns_name" {
  description = "EFS DNS name"
  value       = module.efs.dns_name
}

# ECR Outputs
output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = module.ecr.repository_url
}

output "ecr_repository_arn" {
  description = "ECR repository ARN"
  value       = module.ecr.repository_arn
}

# Elastic Beanstalk Outputs
output "beanstalk_application_name" {
  description = "Elastic Beanstalk application name"
  value       = module.beanstalk.application_name
}

output "beanstalk_environment_name" {
  description = "Elastic Beanstalk environment name"
  value       = module.beanstalk.environment_name
}

output "beanstalk_environment_url" {
  description = "Elastic Beanstalk environment URL"
  value       = module.beanstalk.environment_url
}

output "load_balancer_dns_name" {
  description = "Load balancer DNS name"
  value       = module.beanstalk.load_balancer_dns_name
}

output "load_balancer_zone_id" {
  description = "Load balancer zone ID"
  value       = module.beanstalk.load_balancer_zone_id
}

# SSL Certificate Outputs
output "ssl_certificate_arn" {
  description = "SSL certificate ARN"
  value       = module.route53_acm.certificate_arn
}

output "ssl_certificate_status" {
  description = "SSL certificate validation status"
  value       = module.route53_acm.certificate_status
}

# Application URLs
output "application_url" {
  description = "Main application URL"
  value       = "https://${var.domain_name}"
}

output "admin_url" {
  description = "Admin panel URL"
  value       = "https://${var.domain_name}/control/"
}

# IAM Outputs
output "instance_profile_name" {
  description = "EC2 instance profile name"
  value       = module.iam.instance_profile_name
}

output "service_role_arn" {
  description = "Elastic Beanstalk service role ARN"
  value       = module.iam.service_role_arn
}

# Deployment Information
output "deployment_info" {
  description = "Key deployment information"
  value = {
    region                = data.aws_region.current.name
    account_id           = data.aws_caller_identity.current.account_id
    domain               = var.domain_name
    application_url      = "https://${var.domain_name}"
    admin_url           = "https://${var.domain_name}/control/"
    ecr_repository      = module.ecr.repository_url
    beanstalk_app       = module.beanstalk.application_name
    beanstalk_env       = module.beanstalk.environment_name
  }
}
