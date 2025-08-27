# CI/CD Pipeline Runbook - Pretix Deployment

## Overview

This document describes the comprehensive CI/CD pipeline for the Pretix application deployment on AWS. The pipeline includes automated testing, security scanning, deployment, monitoring, and rollback capabilities.

## Pipeline Architecture

### 1. Main Deployment Pipeline (`.github/workflows/deploy.yml`)

**Triggers:**
- Push to `main` or `production` branches
- Pull requests to `main`
- Manual workflow dispatch

**Pipeline Stages:**

#### Stage 1: Security & Quality Checks
- **Trivy vulnerability scanning** - Scans filesystem for security vulnerabilities
- **Hadolint Dockerfile linting** - Validates Dockerfile best practices
- **Terraform security scanning** - Uses tfsec to check infrastructure security

#### Stage 2: Infrastructure Validation
- **Terraform format checking** - Ensures consistent code formatting
- **Terraform validation** - Validates configuration syntax and logic
- **Infrastructure security scan** - Additional security checks for Terraform

#### Stage 3: Build & Test
- **Docker image build** - Builds and pushes to ECR with caching
- **Container security scan** - Scans built image for vulnerabilities
- **Container startup test** - Validates container can start successfully
- **SBOM generation** - Creates Software Bill of Materials

#### Stage 4: Pre-deployment Checks
- **Environment health check** - Validates current Elastic Beanstalk health
- **RDS connectivity check** - Ensures database is available
- **Infrastructure readiness** - Confirms all dependencies are healthy

#### Stage 5: Deployment
- **Blue-green deployment** - Uses Elastic Beanstalk versioning
- **Health monitoring** - Monitors deployment progress
- **Smoke tests** - Validates application endpoints post-deployment

#### Stage 6: Rollback (if needed)
- **Automatic rollback** - Triggers on deployment failure
- **Previous version restoration** - Reverts to last known good version
- **Health verification** - Confirms rollback success

### 2. Test Suite Pipeline (`.github/workflows/test.yml`)

**Purpose:** Comprehensive testing for pull requests and development

**Test Categories:**
- **Infrastructure Tests** - Terraform validation and planning
- **Docker Tests** - Container build and startup validation
- **Script Tests** - Deployment script syntax and validation
- **Security Tests** - Code security scanning and secret detection

### 3. Health Monitoring Pipeline (`.github/workflows/monitoring.yml`)

**Schedule:** Every 15 minutes
**Purpose:** Continuous application health monitoring

**Monitoring Checks:**
- **Elastic Beanstalk health** - Environment status and health
- **Application endpoints** - Main app and admin interface availability
- **Database connectivity** - RDS instance status
- **Redis connectivity** - Cache cluster status
- **Performance metrics** - Response time monitoring
- **SSL certificate** - Certificate expiry monitoring

## Deployment Commands

### Local Deployment
```bash
# Full deployment (infrastructure + application)
./scripts/deploy.sh

# Build and push Docker image only
./scripts/deploy.sh build

# Deploy to Elastic Beanstalk only
./scripts/deploy.sh deploy

# Enable debug logging
DEBUG=true ./scripts/deploy.sh
```

### GitHub Actions Deployment
```bash
# Trigger manual deployment
gh workflow run deploy.yml

# Deploy to specific environment
gh workflow run deploy.yml -f environment=prod

# Emergency deployment (skip tests)
gh workflow run deploy.yml -f skip_tests=true
```

## Required Secrets

Configure these secrets in GitHub repository settings:

| Secret Name | Description | Example |
|-------------|-------------|---------|
| `AWS_ROLE_ARN` | IAM role for GitHub Actions | `arn:aws:iam::123456789012:role/GitHubActionsRole` |
| `EB_DEPLOYMENT_BUCKET` | S3 bucket for deployments | `elasticbeanstalk-us-west-2-123456789012` |

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `AWS_REGION` | AWS deployment region | `us-west-2` |
| `ECR_REPOSITORY` | ECR repository name | `pretix` |
| `EB_APPLICATION_NAME` | Elastic Beanstalk app name | `pretix-prod` |
| `EB_ENVIRONMENT_NAME` | Elastic Beanstalk env name | `pretix-prod` |
| `TERRAFORM_VERSION` | Terraform version | `1.12.2` |

## Troubleshooting Guide

### Common Issues

#### 1. Deployment Timeout
**Symptoms:** Deployment hangs or times out after 20 minutes
**Solutions:**
- Check Elastic Beanstalk logs in AWS console
- Verify container health checks are passing
- Check database connectivity
- Review resource limits

#### 2. Security Scan Failures
**Symptoms:** Pipeline fails at security scanning stage
**Solutions:**
- Review Trivy scan results for vulnerabilities
- Update base Docker image
- Fix Dockerfile issues identified by Hadolint
- Address Terraform security issues from tfsec

#### 3. Container Startup Failures
**Symptoms:** Container fails to start during testing
**Solutions:**
- Check Docker build logs
- Verify environment variables are set correctly
- Test container locally: `docker run -it pretix:latest /bin/bash`
- Check entrypoint script for errors

#### 4. Rollback Failures
**Symptoms:** Automatic rollback doesn't work
**Solutions:**
- Manually rollback via AWS console
- Check if previous version exists
- Verify IAM permissions for rollback operations

### Emergency Procedures

#### Manual Rollback
```bash
# Get previous version
aws elasticbeanstalk describe-application-versions \
  --application-name pretix-prod \
  --query 'ApplicationVersions[?Status==`PROCESSED`].[VersionLabel,DateCreated]' \
  --output table

# Rollback to specific version
aws elasticbeanstalk update-environment \
  --application-name pretix-prod \
  --environment-name pretix-prod \
  --version-label <VERSION_LABEL>
```

#### Emergency Deployment
```bash
# Skip all tests and deploy immediately
gh workflow run deploy.yml -f skip_tests=true -f environment=prod
```

#### Health Check Commands
```bash
# Check application health
curl -f https://antinvestor.tech/healthcheck/

# Check admin interface
curl -f https://antinvestor.tech/control/

# Check Elastic Beanstalk health
aws elasticbeanstalk describe-environments \
  --application-name pretix-prod \
  --environment-names pretix-prod \
  --query 'Environments[0].Health'
```

## Monitoring and Alerting

### Health Checks
- **Application endpoint:** `https://antinvestor.tech/healthcheck/`
- **Admin interface:** `https://antinvestor.tech/control/`
- **Response time threshold:** 5 seconds
- **SSL certificate expiry:** 30 days warning

### Alert Conditions
- Environment health status: Red
- Application endpoint: Unavailable
- Response time: >5 seconds
- SSL certificate: <30 days to expiry
- Database: Unavailable
- Redis: Unavailable

### Log Locations
- **Deployment logs:** `/tmp/pretix-deployment-YYYYMMDD-HHMMSS.log`
- **Application logs:** Elastic Beanstalk logs in AWS console
- **GitHub Actions logs:** Repository Actions tab

## Security Considerations

### Image Security
- Base images are scanned for vulnerabilities
- Container images are scanned before deployment
- SBOM (Software Bill of Materials) is generated
- Images are signed and verified

### Infrastructure Security
- Terraform configurations are scanned with tfsec
- IAM roles follow least privilege principle
- Secrets are stored in AWS SSM Parameter Store
- Network access is restricted via security groups

### Code Security
- Source code is scanned for vulnerabilities
- Secrets detection prevents credential leaks
- Dockerfile follows security best practices
- Dependencies are regularly updated

## Performance Optimization

### Build Optimization
- Docker layer caching reduces build times
- Multi-stage builds minimize image size
- Parallel job execution where possible
- Artifact caching for dependencies

### Deployment Optimization
- Blue-green deployments minimize downtime
- Health checks ensure service availability
- Rollback mechanisms provide quick recovery
- Pre-deployment checks prevent failed deployments

## Maintenance

### Regular Tasks
- **Weekly:** Review security scan results
- **Monthly:** Update base Docker images
- **Quarterly:** Review and update dependencies
- **Annually:** Rotate secrets and certificates

### Updates
- Monitor for new versions of GitHub Actions
- Update Terraform version as needed
- Keep AWS CLI and tools updated
- Review and update monitoring thresholds

## Contact Information

For issues with the CI/CD pipeline:
1. Check GitHub Actions logs
2. Review this runbook
3. Check AWS console for infrastructure issues
4. Contact DevOps team for critical issues

---

**Last Updated:** $(date)
**Version:** 1.0
**Maintainer:** DevOps Team
