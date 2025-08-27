# Data sources
data "aws_elastic_beanstalk_solution_stack" "docker" {
  most_recent = true
  name_regex  = "^64bit Amazon Linux 2 (.*) running Docker$"
}

data "aws_elastic_beanstalk_hosted_zone" "current" {}

# Security Group for Elastic Beanstalk instances
resource "aws_security_group" "eb_instance" {
  name_prefix = "${var.project_name}-${var.environment}-eb-instance-"
  vpc_id      = var.vpc_id

  # HTTP access from ALB
  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
    description     = "HTTP from ALB"
  }

  # SSH access (optional, for debugging)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.main.cidr_block]
    description = "SSH from VPC"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound traffic"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-eb-instance-sg"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Security Group for Application Load Balancer
resource "aws_security_group" "alb" {
  name_prefix = "${var.project_name}-${var.environment}-alb-"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTP from internet"
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTPS from internet"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound traffic"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-alb-sg"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Data source for VPC
data "aws_vpc" "main" {
  id = var.vpc_id
}

# Elastic Beanstalk Application
resource "aws_elastic_beanstalk_application" "main" {
  name        = "${var.project_name}-${var.environment}"
  description = "Pretix ticket management system"

  appversion_lifecycle {
    service_role          = var.service_role_arn
    max_count             = 10
    delete_source_from_s3 = true
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-app"
  }
}

# Elastic Beanstalk Environment
resource "aws_elastic_beanstalk_environment" "main" {
  name                = "${var.project_name}-${var.environment}"
  application         = aws_elastic_beanstalk_application.main.name
  solution_stack_name = data.aws_elastic_beanstalk_solution_stack.docker.name
  tier                = "WebServer"

  # VPC Configuration
  setting {
    namespace = "aws:ec2:vpc"
    name      = "VPCId"
    value     = var.vpc_id
  }

  setting {
    namespace = "aws:ec2:vpc"
    name      = "Subnets"
    value     = join(",", var.private_subnet_ids)
  }

  setting {
    namespace = "aws:ec2:vpc"
    name      = "ELBSubnets"
    value     = join(",", var.public_subnet_ids)
  }

  setting {
    namespace = "aws:ec2:vpc"
    name      = "ELBScheme"
    value     = "internet-facing"
  }

  # Instance Configuration
  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "InstanceType"
    value     = var.instance_type
  }

  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "IamInstanceProfile"
    value     = var.instance_profile_name
  }

  setting {
    namespace = "aws:autoscaling:launchconfiguration"
    name      = "SecurityGroups"
    value     = join(",", [aws_security_group.eb_instance.id, var.rds_client_sg_id, var.redis_client_sg_id, var.efs_client_sg_id])
  }

  # Auto Scaling Configuration
  setting {
    namespace = "aws:autoscaling:asg"
    name      = "MinSize"
    value     = var.min_size
  }

  setting {
    namespace = "aws:autoscaling:asg"
    name      = "MaxSize"
    value     = var.max_size
  }

  # Load Balancer Configuration
  setting {
    namespace = "aws:elasticbeanstalk:environment"
    name      = "LoadBalancerType"
    value     = "application"
  }

  setting {
    namespace = "aws:elbv2:loadbalancer"
    name      = "SecurityGroups"
    value     = aws_security_group.alb.id
  }

  setting {
    namespace = "aws:elbv2:loadbalancer"
    name      = "ManagedSecurityGroup"
    value     = aws_security_group.alb.id
  }

  # HTTPS Listener
  setting {
    namespace = "aws:elbv2:listener:443"
    name      = "Protocol"
    value     = "HTTPS"
  }

  setting {
    namespace = "aws:elbv2:listener:443"
    name      = "SSLCertificateArns"
    value     = var.ssl_certificate_arn
  }

  # HTTP to HTTPS Redirect
  setting {
    namespace = "aws:elbv2:listener:80"
    name      = "Protocol"
    value     = "HTTP"
  }

  setting {
    namespace = "aws:elbv2:listener:80"
    name      = "DefaultProcess"
    value     = "default"
  }

  # Health Check Configuration
  setting {
    namespace = "aws:elasticbeanstalk:healthreporting:system"
    name      = "SystemType"
    value     = "enhanced"
  }

  setting {
    namespace = "aws:elasticbeanstalk:application"
    name      = "Application Healthcheck URL"
    value     = var.health_check_url
  }

  # Service Role
  setting {
    namespace = "aws:elasticbeanstalk:environment"
    name      = "ServiceRole"
    value     = var.service_role_arn
  }

  # Platform Configuration
  setting {
    namespace = "aws:elasticbeanstalk:environment:process:default"
    name      = "HealthCheckPath"
    value     = var.health_check_url
  }

  setting {
    namespace = "aws:elasticbeanstalk:environment:process:default"
    name      = "Port"
    value     = "80"
  }

  setting {
    namespace = "aws:elasticbeanstalk:environment:process:default"
    name      = "Protocol"
    value     = "HTTP"
  }

  # Environment Variables for Pretix Configuration
  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "PRETIX_INSTANCE_NAME"
    value     = var.pretix_instance_name
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "PRETIX_URL"
    value     = "https://${var.domain_name}"
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "PRETIX_CURRENCY"
    value     = var.pretix_currency
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "PRETIX_ADMIN_EMAIL"
    value     = var.pretix_admin_email
  }

  # Database Configuration
  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "DB_HOST"
    value     = var.db_endpoint
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "DB_PORT"
    value     = var.db_port
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "DB_NAME"
    value     = "pretix"
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "DB_USER"
    value     = "pretix"
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "DB_PASSWORD"
    value     = var.db_password
  }

  # Redis Configuration
  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "REDIS_HOST"
    value     = var.redis_endpoint
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "REDIS_PORT"
    value     = var.redis_port
  }

  # EFS Configuration
  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "EFS_ID"
    value     = var.efs_id
  }

  # SMTP Configuration
  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "SMTP_HOST"
    value     = var.smtp_host
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "SMTP_PORT"
    value     = var.smtp_port
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "SMTP_USERNAME"
    value     = var.smtp_username
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "SMTP_FROM_EMAIL"
    value     = var.smtp_from_email
  }

  # SSM Parameter Names for Secrets
  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "DB_PASSWORD_SSM_PARAM"
    value     = var.db_password_ssm_parameter
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "SMTP_PASSWORD_SSM_PARAM"
    value     = var.smtp_password_ssm_parameter
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "PRETIX_ADMIN_PASSWORD_SSM_PARAM"
    value     = var.pretix_admin_password_ssm_parameter
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "PRETIX_SECRET_KEY_SSM_PARAM"
    value     = var.pretix_secret_key_ssm_parameter
  }

  # ECR Configuration
  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "ECR_REPOSITORY_URL"
    value     = var.ecr_repository_url
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "DOCKER_IMAGE_TAG"
    value     = var.docker_image_tag
  }

  # CloudWatch Logs
  setting {
    namespace = "aws:elasticbeanstalk:cloudwatch:logs"
    name      = "StreamLogs"
    value     = "true"
  }

  setting {
    namespace = "aws:elasticbeanstalk:cloudwatch:logs"
    name      = "DeleteOnTerminate"
    value     = "false"
  }

  setting {
    namespace = "aws:elasticbeanstalk:cloudwatch:logs"
    name      = "RetentionInDays"
    value     = "7"
  }

  # Rolling Updates
  setting {
    namespace = "aws:autoscaling:updatepolicy:rollingupdate"
    name      = "RollingUpdateEnabled"
    value     = "true"
  }

  setting {
    namespace = "aws:autoscaling:updatepolicy:rollingupdate"
    name      = "MaxBatchSize"
    value     = "1"
  }

  setting {
    namespace = "aws:autoscaling:updatepolicy:rollingupdate"
    name      = "MinInstancesInService"
    value     = "0"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-env"
  }

  depends_on = [aws_elastic_beanstalk_application.main]
}

# Initial Application Version (placeholder)
resource "aws_elastic_beanstalk_application_version" "initial" {
  name         = "${var.project_name}-${var.environment}-initial"
  application  = aws_elastic_beanstalk_application.main.name
  description  = "Initial version"
  bucket       = aws_s3_bucket.eb_deployments.bucket
  key          = aws_s3_object.initial_deployment.key

  tags = {
    Name = "${var.project_name}-${var.environment}-initial-version"
  }
}

# S3 Bucket for Elastic Beanstalk deployments
resource "aws_s3_bucket" "eb_deployments" {
  bucket        = "${var.project_name}-${var.environment}-eb-deployments-${random_string.bucket_suffix.result}"
  force_destroy = true

  tags = {
    Name = "${var.project_name}-${var.environment}-eb-deployments"
  }
}

resource "aws_s3_bucket_versioning" "eb_deployments" {
  bucket = aws_s3_bucket.eb_deployments.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "eb_deployments" {
  bucket = aws_s3_bucket.eb_deployments.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "eb_deployments" {
  bucket = aws_s3_bucket.eb_deployments.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "random_string" "bucket_suffix" {
  length  = 8
  special = false
  upper   = false
}

# Initial deployment package (Dockerrun.aws.json)
resource "aws_s3_object" "initial_deployment" {
  bucket = aws_s3_bucket.eb_deployments.bucket
  key    = "initial-deployment.zip"
  source = "${path.module}/../../deployment/initial-deployment.zip"
  etag   = filemd5("${path.module}/../../deployment/initial-deployment.zip")

  tags = {
    Name = "${var.project_name}-${var.environment}-initial-deployment"
  }

  depends_on = [data.archive_file.initial_deployment]
}

# Create initial deployment zip
data "archive_file" "initial_deployment" {
  type        = "zip"
  output_path = "${path.module}/../../deployment/initial-deployment.zip"
  source_dir  = "${path.module}/../../deployment/initial"
}
