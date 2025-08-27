# EFS File System
resource "aws_efs_file_system" "main" {
  creation_token = "${var.project_name}-${var.environment}-efs"
  
  # Performance and throughput
  performance_mode = "generalPurpose"
  throughput_mode  = "provisioned"
  provisioned_throughput_in_mibps = 10

  # Encryption
  encrypted = true

  # Lifecycle management
  lifecycle_policy {
    transition_to_ia = "AFTER_30_DAYS"
  }

  lifecycle_policy {
    transition_to_primary_storage_class = "AFTER_1_ACCESS"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-efs"
  }
}

# Security Group for EFS
resource "aws_security_group" "efs" {
  name_prefix = "${var.project_name}-${var.environment}-efs-"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = 2049
    to_port         = 2049
    protocol        = "tcp"
    security_groups = [aws_security_group.efs_client.id]
    description     = "NFS access from EFS clients"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound traffic"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-efs-sg"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Security Group for EFS clients (to be attached to EC2 instances)
resource "aws_security_group" "efs_client" {
  name_prefix = "${var.project_name}-${var.environment}-efs-client-"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-${var.environment}-efs-client-sg"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# EFS Mount Targets (one per private subnet)
resource "aws_efs_mount_target" "main" {
  count = length(var.private_subnet_ids)

  file_system_id  = aws_efs_file_system.main.id
  subnet_id       = var.private_subnet_ids[count.index]
  security_groups = [aws_security_group.efs.id]
}

# EFS Access Points for pretix directories
resource "aws_efs_access_point" "data" {
  file_system_id = aws_efs_file_system.main.id

  posix_user {
    gid = 15371
    uid = 15371
  }

  root_directory {
    path = "/data"
    creation_info {
      owner_gid   = 15371
      owner_uid   = 15371
      permissions = "0755"
    }
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-efs-data-access-point"
  }
}

resource "aws_efs_access_point" "config" {
  file_system_id = aws_efs_file_system.main.id

  posix_user {
    gid = 15371
    uid = 15371
  }

  root_directory {
    path = "/config"
    creation_info {
      owner_gid   = 15371
      owner_uid   = 15371
      permissions = "0755"
    }
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-efs-config-access-point"
  }
}

# EFS Backup Policy
resource "aws_efs_backup_policy" "main" {
  count = var.enable_backup ? 1 : 0

  file_system_id = aws_efs_file_system.main.id

  backup_policy {
    status = "ENABLED"
  }
}

# CloudWatch Log Group for EFS performance monitoring
resource "aws_cloudwatch_log_group" "efs_performance" {
  name              = "/aws/efs/${var.project_name}-${var.environment}/performance"
  retention_in_days = 7

  tags = {
    Name = "${var.project_name}-${var.environment}-efs-performance-logs"
  }
}
