output "sns_topic_arn" {
  description = "SNS topic ARN for alerts"
  value       = aws_sns_topic.alerts.arn
}

output "cloudwatch_log_groups" {
  description = "CloudWatch log group names"
  value = {
    application = aws_cloudwatch_log_group.application.name
    nginx       = aws_cloudwatch_log_group.nginx.name
  }
}

output "alarm_names" {
  description = "CloudWatch alarm names"
  value = {
    high_cpu           = aws_cloudwatch_metric_alarm.high_cpu.alarm_name
    application_health = aws_cloudwatch_metric_alarm.application_health.alarm_name
    rds_cpu           = aws_cloudwatch_metric_alarm.rds_cpu.alarm_name
    rds_connections   = aws_cloudwatch_metric_alarm.rds_connections.alarm_name
  }
}
