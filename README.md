# Pretix AWS Deployment with Terraform

This repository contains a complete, production-ready Terraform configuration for deploying [pretix](https://pretix.eu/) (an open-source ticketing system) on AWS using Elastic Beanstalk, with supporting infrastructure including RDS PostgreSQL, ElastiCache Redis, EFS for persistent storage, and automated CI/CD via GitHub Actions.

## Architecture Overview

- **Compute**: AWS Elastic Beanstalk (Single Container Docker)
- **Database**: RDS PostgreSQL 14 with automated backups
- **Cache**: ElastiCache Redis for sessions and caching
- **Storage**: EFS for persistent file storage (media, static files, config)
- **Networking**: VPC with public/private subnets across 3 AZs
- **Security**: SSL/TLS via ACM, security groups with least privilege
- **DNS**: Route53 with automatic certificate validation
- **CI/CD**: GitHub Actions for automated builds and deployments
- **Monitoring**: CloudWatch logs and optional alarms

## Prerequisites

1. **AWS Account** with appropriate permissions
2. **Domain** registered and hosted zone in Route53
3. **Terraform** >= 1.4 installed
4. **AWS CLI** configured with appropriate credentials
5. **GitHub repository** for CI/CD (optional)

## Quick Start

### 1. Clone and Configure

```bash
git clone <this-repository>
cd service_deployment_pretix
cp terraform.tfvars.example terraform.tfvars
```

### 2. Configure Variables

Edit `terraform.tfvars` with your specific values:

```hcl
# Required variables
domain_name     = "antinvestor.tech"
hosted_zone_id  = "Z1234567890ABC"  # Your Route53 hosted zone ID
aws_region      = "us-east-1"

# Optional: Customize instance sizes for cost optimization
db_instance_class = "db.t3.micro"
eb_instance_type  = "t3.small"
redis_node_type   = "cache.t3.micro"
```

### 3. Set Up Remote State (Recommended)

Create an S3 bucket for Terraform state:

```bash
aws s3 mb s3://your-terraform-state-bucket
```

Create `backend.tf`:

```hcl
terraform {
  backend "s3" {
    bucket = "your-terraform-state-bucket"
    key    = "pretix/terraform.tfstate"
    region = "us-east-1"
  }
}
```

### 4. Deploy Infrastructure

```bash
# Initialize Terraform
terraform init

# Plan deployment
terraform plan

# Apply configuration
terraform apply
```

### 5. Configure Secrets

After deployment, set required secrets in SSM Parameter Store:

```bash
# Set database password (auto-generated, but you can update it)
aws ssm put-parameter --name "/pretix/database/password" --value "your-secure-db-password" --type "SecureString" --overwrite

# Set SMTP password (if using external SMTP)
aws ssm put-parameter --name "/pretix/smtp/password" --value "your-smtp-password" --type "SecureString"

# Set admin password
aws ssm put-parameter --name "/pretix/admin/password" --value "your-admin-password" --type "SecureString"
```

### 6. Deploy Application

#### Option A: Manual Deployment

1. Build and push Docker image to ECR:

```bash
# Get ECR login
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com

# Build and push
docker build -f docker/Dockerfile -t pretix .
docker tag pretix:latest <account-id>.dkr.ecr.us-east-1.amazonaws.com/pretix:latest
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/pretix:latest
```

2. Deploy to Elastic Beanstalk via AWS Console or CLI

#### Option B: GitHub Actions (Recommended)

1. Set up GitHub repository secrets:
   - `AWS_ROLE_ARN`: IAM role ARN for GitHub OIDC
   - `EB_DEPLOYMENT_BUCKET`: S3 bucket for deployments

2. Push code to trigger deployment:

```bash
git add .
git commit -m "Initial deployment"
git push origin main
```

## Configuration Reference

### Required Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `domain_name` | Your domain name | `"antinvestor.tech"` |
| `hosted_zone_id` | Route53 hosted zone ID | `"Z1234567890ABC"` |

### Optional Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `aws_region` | AWS region | `"us-east-1"` |
| `environment` | Environment name | `"prod"` |
| `db_instance_class` | RDS instance type | `"db.t3.micro"` |
| `eb_instance_type` | EC2 instance type | `"t3.small"` |
| `redis_node_type` | Redis node type | `"cache.t3.micro"` |
| `smtp_host` | SMTP server hostname | `""` |
| `smtp_username` | SMTP username | `""` |

### SMTP Configuration

For email functionality, configure SMTP settings. Example with Amazon SES:

```hcl
smtp_host     = "email-smtp.us-east-1.amazonaws.com"
smtp_port     = 587
smtp_username = "your-ses-smtp-username"
smtp_from_email = "tickets@antinvestor.tech"
```

**Note**: Verify your sending domain in SES and set the SMTP password in SSM Parameter Store.

## Post-Deployment Checklist

### 1. Verify Infrastructure

```bash
# Check Terraform outputs
terraform output

# Verify SSL certificate
curl -I https://antinvestor.tech

# Check application health
curl https://antinvestor.tech/healthcheck/
```

### 2. Access Admin Panel

1. Navigate to `https://antinvestor.tech/control/`
2. Login with admin credentials set in SSM
3. Create your first organizer and event

### 3. Configure Pretix

- Set up your organization details
- Configure payment providers
- Customize email templates
- Set up event categories and products

### 4. Monitor Deployment

- Check CloudWatch logs: `/aws/elasticbeanstalk/pretix-prod/`
- Monitor RDS performance in AWS Console
- Review EFS metrics for storage usage

## Operational Procedures

### Database Password Rotation

```bash
# Generate new password
NEW_PASSWORD=$(openssl rand -base64 32)

# Update SSM parameter
aws ssm put-parameter --name "/pretix/database/password" --value "$NEW_PASSWORD" --type "SecureString" --overwrite

# Update RDS password
aws rds modify-db-instance --db-instance-identifier pretix-prod-postgres --master-user-password "$NEW_PASSWORD" --apply-immediately

# Restart Elastic Beanstalk environment
aws elasticbeanstalk restart-app-server --environment-name pretix-prod
```

### Application Updates

#### Via GitHub Actions (Recommended)

```bash
git pull origin main
# Make your changes
git add .
git commit -m "Update pretix configuration"
git push origin main
```

#### Manual Update

```bash
# Build new image
docker build -f docker/Dockerfile -t pretix:v2.0.0 .
docker tag pretix:v2.0.0 <account-id>.dkr.ecr.us-east-1.amazonaws.com/pretix:v2.0.0
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/pretix:v2.0.0

# Update Terraform variable
echo 'docker_image_tag = "v2.0.0"' >> terraform.tfvars

# Apply changes
terraform apply
```

### Scaling

#### Vertical Scaling

Update instance types in `terraform.tfvars`:

```hcl
eb_instance_type  = "t3.medium"
db_instance_class = "db.t3.small"
redis_node_type   = "cache.t3.small"
```

#### Horizontal Scaling

Enable auto-scaling:

```hcl
eb_min_size = 2
eb_max_size = 5
```

### Backup and Recovery

#### Database Backups

- **Automated**: RDS automatically creates daily backups (7-day retention)
- **Manual**: Create snapshots via AWS Console or CLI
- **AWS Backup**: Enabled by default for additional protection

#### EFS Backups

- **AWS Backup**: Automatically enabled with daily backups
- **Manual**: Use EFS backup service for point-in-time recovery

#### Application Data

```bash
# Export pretix data
docker exec <container-id> pretix export_data /tmp/backup.json

# Download from container
docker cp <container-id>:/tmp/backup.json ./backup.json
```

### Monitoring and Alerting

#### CloudWatch Alarms (Optional)

Enable comprehensive monitoring:

```hcl
enable_cloudwatch_alarms = true
```

This creates alarms for:
- High CPU usage
- Database connections
- Application health checks
- EFS performance

#### Log Analysis

```bash
# View application logs
aws logs tail /aws/elasticbeanstalk/pretix-prod/var/log/eb-docker/containers/eb-current-app --follow

# View web server logs
aws logs tail /aws/elasticbeanstalk/pretix-prod/var/log/nginx/access.log --follow
```

## Troubleshooting

### Common Issues

#### 1. SSL Certificate Validation Fails

```bash
# Check certificate status
aws acm describe-certificate --certificate-arn <cert-arn>

# Verify DNS records
dig TXT _acme-challenge.antinvestor.tech
```

#### 2. Database Connection Issues

```bash
# Check security groups
aws ec2 describe-security-groups --group-ids <rds-sg-id>

# Test connection from EC2
psql -h <rds-endpoint> -U pretix -d pretix
```

#### 3. EFS Mount Issues

```bash
# Check mount targets
aws efs describe-mount-targets --file-system-id <efs-id>

# Verify from EC2 instance
sudo mount -t efs <efs-id>:/ /mnt/test
```

#### 4. Application Won't Start

```bash
# Check container logs
docker logs <container-id>

# Check environment variables
docker exec <container-id> env | grep PRETIX
```

### Performance Optimization

#### Database

- Enable connection pooling
- Optimize PostgreSQL parameters
- Consider read replicas for high traffic

#### Application

- Use CloudFront CDN for static assets
- Enable Redis for session storage
- Implement proper caching strategies

#### Infrastructure

- Use placement groups for low latency
- Consider dedicated tenancy for compliance
- Implement auto-scaling policies

## Security Best Practices

### Network Security

- All databases in private subnets
- Security groups with minimal required access
- VPC endpoints for AWS services

### Data Protection

- Encryption at rest for RDS, EFS, and S3
- SSL/TLS for all communications
- Secrets stored in SSM Parameter Store

### Access Control

- IAM roles with least privilege
- No hardcoded credentials
- Regular credential rotation

## Cost Optimization

### Development/Staging

```hcl
# Minimal configuration for testing
db_instance_class = "db.t3.micro"
eb_instance_type  = "t3.micro"
redis_node_type   = "cache.t3.micro"
db_multi_az       = false
```

### Production

```hcl
# Balanced configuration
db_instance_class = "db.t3.small"
eb_instance_type  = "t3.small"
redis_node_type   = "cache.t3.small"
db_multi_az       = true
```

### Cost Monitoring

- Set up billing alerts
- Use AWS Cost Explorer
- Review unused resources monthly

## Support and Contributing

### Getting Help

1. Check AWS CloudWatch logs
2. Review Terraform plan output
3. Consult pretix documentation
4. Open GitHub issues for infrastructure problems

### Contributing

1. Fork the repository
2. Create feature branch
3. Test changes thoroughly
4. Submit pull request with detailed description

## License

This infrastructure code is provided under the MIT License. Pretix itself is licensed under the Apache License 2.0.

---

**Note**: This deployment creates AWS resources that incur costs. Review pricing for RDS, ElastiCache, EFS, and Elastic Beanstalk before deployment. For production use, consider implementing additional security measures and compliance requirements specific to your organization.
