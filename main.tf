# Data sources
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# Retrieve database password from SSM Parameter Store
data "aws_ssm_parameter" "db_password" {
  name            = "/pretix/database/password"
  with_decryption = true
}

# Generate random password for database if not provided
resource "random_password" "db_password" {
  length  = 32
  special = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# Store database password in SSM Parameter Store
resource "aws_ssm_parameter" "db_password" {
  name      = "/pretix/database/password"
  type      = "SecureString"
  value     = random_password.db_password.result
  overwrite = true

  tags = {
    Name        = "${var.project_name}-${var.environment}-db-password"
    Environment = var.environment
    Project     = var.project_name
  }
}

resource "random_password" "pretix_secret_key" {
  length  = 50
  special = true
}

resource "aws_ssm_parameter" "pretix_secret_key" {
  name      = var.pretix_secret_key_ssm_parameter
  type      = "SecureString"
  value     = random_password.pretix_secret_key.result
  overwrite = true

  tags = {
    Name        = "${var.project_name}-${var.environment}-pretix-secret-key"
    Environment = var.environment
    Project     = var.project_name
  }
}

# VPC Module
module "vpc" {
  source = "./modules/vpc"

  create_vpc         = var.create_vpc
  vpc_id            = var.vpc_id
  vpc_cidr          = var.vpc_cidr
  availability_zones = var.availability_zones
  project_name      = var.project_name
  environment       = var.environment
}

# IAM Module
module "iam" {
  source = "./modules/iam"

  project_name = var.project_name
  environment  = var.environment
}

# ECR Module
module "ecr" {
  source = "./modules/ecr"

  repository_name = var.ecr_repository_name
  project_name    = var.project_name
  environment     = var.environment
}

# EFS Module
module "efs" {
  source = "./modules/efs"

  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  project_name       = var.project_name
  environment        = var.environment
}

# RDS Module
module "rds" {
  source = "./modules/rds"

  vpc_id                    = module.vpc.vpc_id
  private_subnet_ids        = module.vpc.private_subnet_ids
  instance_class            = var.db_instance_class
  allocated_storage         = var.db_allocated_storage
  multi_az                  = var.db_multi_az
  backup_retention_period   = var.db_backup_retention_period
  username                  = var.db_username
  database_name             = var.db_name
  password_ssm_parameter    = var.db_password_ssm_parameter
  project_name              = var.project_name
  environment               = var.environment
  enable_automated_backups  = var.enable_automated_backups
}

# Redis Module
module "redis" {
  source = "./modules/redis"

  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  node_type          = var.redis_node_type
  num_cache_nodes    = var.redis_num_cache_nodes
  project_name       = var.project_name
  environment        = var.environment
}

# Route53 and ACM Module
module "route53_acm" {
  source = "./modules/route53-acm"

  domain_name     = var.domain_name
  hosted_zone_id  = var.hosted_zone_id
  project_name    = var.project_name
  environment     = var.environment
}

# Elastic Beanstalk Module
module "beanstalk" {
  source = "./modules/beanstalk"

  vpc_id                    = module.vpc.vpc_id
  public_subnet_ids         = module.vpc.public_subnet_ids
  private_subnet_ids        = module.vpc.private_subnet_ids
  instance_type             = var.eb_instance_type
  min_size                  = var.eb_min_size
  max_size                  = var.eb_max_size
  health_check_url          = var.eb_health_check_url
  
  # IAM roles
  instance_profile_name     = module.iam.instance_profile_name
  service_role_arn          = module.iam.service_role_arn
  
  # SSL Certificate
  ssl_certificate_arn       = module.route53_acm.certificate_arn
  
  # Database and Redis
  db_endpoint               = split(":", module.rds.endpoint)[0]
  db_port                   = module.rds.port
  db_password               = data.aws_ssm_parameter.db_password.value
  redis_endpoint            = module.redis.endpoint
  redis_port                = module.redis.port
  
  # EFS
  efs_id                    = module.efs.efs_id
  
  # Security Groups
  rds_client_sg_id          = module.rds.client_security_group_id
  redis_client_sg_id        = module.redis.client_security_group_id
  efs_client_sg_id          = module.efs.client_security_group_id
  
  # ECR
  ecr_repository_url        = module.ecr.repository_url
  docker_image_tag          = var.docker_image_tag
  
  # Application configuration
  domain_name               = var.domain_name
  pretix_instance_name      = var.pretix_instance_name
  pretix_currency           = var.pretix_currency
  pretix_admin_email        = var.pretix_admin_email
  smtp_host                 = var.smtp_host
  smtp_port                 = var.smtp_port
  smtp_username             = var.smtp_username
  smtp_from_email           = var.smtp_from_email
  
  # SSM Parameters
  db_password_ssm_parameter           = var.db_password_ssm_parameter
  smtp_password_ssm_parameter         = var.smtp_password_ssm_parameter
  pretix_admin_password_ssm_parameter = var.pretix_admin_password_ssm_parameter
  pretix_secret_key_ssm_parameter     = var.pretix_secret_key_ssm_parameter
  
  project_name              = var.project_name
  environment               = var.environment
  
  depends_on = [
    module.rds,
    module.redis,
    module.efs,
    module.route53_acm
  ]
}

# Route53 Records
resource "aws_route53_record" "main" {
  zone_id = var.hosted_zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = module.beanstalk.load_balancer_dns_name
    zone_id                = module.beanstalk.load_balancer_zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "www" {
  zone_id = var.hosted_zone_id
  name    = "www.${var.domain_name}"
  type    = "A"

  alias {
    name                   = module.beanstalk.load_balancer_dns_name
    zone_id                = module.beanstalk.load_balancer_zone_id
    evaluate_target_health = true
  }
}

# CloudWatch Alarms (optional)
module "monitoring" {
  count  = var.enable_cloudwatch_alarms ? 1 : 0
  source = "./modules/monitoring"

  beanstalk_environment_name = module.beanstalk.environment_name
  rds_instance_id           = module.rds.instance_id
  project_name              = var.project_name
  environment               = var.environment
}
