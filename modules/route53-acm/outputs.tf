output "certificate_arn" {
  description = "ACM certificate ARN"
  value       = aws_acm_certificate_validation.main.certificate_arn
}

output "certificate_status" {
  description = "ACM certificate validation status"
  value       = aws_acm_certificate.main.status
}

output "hosted_zone_id" {
  description = "Route53 hosted zone ID"
  value       = var.hosted_zone_id
}

output "domain_name" {
  description = "Primary domain name"
  value       = var.domain_name
}
