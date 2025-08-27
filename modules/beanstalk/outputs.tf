output "application_name" {
  description = "Elastic Beanstalk application name"
  value       = aws_elastic_beanstalk_application.main.name
}

output "environment_name" {
  description = "Elastic Beanstalk environment name"
  value       = aws_elastic_beanstalk_environment.main.name
}

output "environment_url" {
  description = "Elastic Beanstalk environment URL"
  value       = aws_elastic_beanstalk_environment.main.endpoint_url
}

output "load_balancer_dns_name" {
  description = "Load balancer DNS name"
  value       = aws_elastic_beanstalk_environment.main.cname
}

output "load_balancer_zone_id" {
  description = "Load balancer zone ID"
  value       = data.aws_elastic_beanstalk_hosted_zone.current.id
}

output "cname" {
  description = "Elastic Beanstalk environment CNAME"
  value       = aws_elastic_beanstalk_environment.main.cname
}

output "deployment_bucket" {
  description = "S3 bucket for deployments"
  value       = aws_s3_bucket.eb_deployments.bucket
}

output "instance_security_group_id" {
  description = "Security group ID for instances"
  value       = aws_security_group.eb_instance.id
}

output "alb_security_group_id" {
  description = "Security group ID for ALB"
  value       = aws_security_group.alb.id
}
