# Data sources
data "aws_region" "current" {}

# Local values
locals {
  vpc_id = var.create_vpc ? aws_vpc.main[0].id : var.vpc_id
}
