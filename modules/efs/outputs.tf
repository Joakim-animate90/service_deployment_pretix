output "efs_id" {
  description = "EFS file system ID"
  value       = aws_efs_file_system.main.id
}

output "arn" {
  description = "EFS file system ARN"
  value       = aws_efs_file_system.main.arn
}

output "dns_name" {
  description = "EFS DNS name"
  value       = aws_efs_file_system.main.dns_name
}

output "security_group_id" {
  description = "Security group ID for EFS"
  value       = aws_security_group.efs.id
}

output "client_security_group_id" {
  description = "Security group ID for EFS clients"
  value       = aws_security_group.efs_client.id
}

output "data_access_point_id" {
  description = "EFS access point ID for data directory"
  value       = aws_efs_access_point.data.id
}

output "config_access_point_id" {
  description = "EFS access point ID for config directory"
  value       = aws_efs_access_point.config.id
}

output "mount_target_ids" {
  description = "EFS mount target IDs"
  value       = aws_efs_mount_target.main[*].id
}
