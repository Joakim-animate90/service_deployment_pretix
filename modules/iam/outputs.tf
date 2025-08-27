output "instance_profile_name" {
  description = "EC2 instance profile name"
  value       = aws_iam_instance_profile.ec2_instance_profile.name
}

output "instance_profile_arn" {
  description = "EC2 instance profile ARN"
  value       = aws_iam_instance_profile.ec2_instance_profile.arn
}

output "instance_role_arn" {
  description = "EC2 instance role ARN"
  value       = aws_iam_role.ec2_instance_role.arn
}

output "service_role_arn" {
  description = "Elastic Beanstalk service role ARN"
  value       = aws_iam_role.service_role.arn
}

output "service_role_name" {
  description = "Elastic Beanstalk service role name"
  value       = aws_iam_role.service_role.name
}
