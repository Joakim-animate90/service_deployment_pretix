#!/bin/bash

# Pretix AWS Deployment Script
# This script automates the deployment of Pretix on AWS using Terraform

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_debug() {
    if [[ "${DEBUG:-false}" == "true" ]]; then
        echo -e "${PURPLE}[DEBUG]${NC} $1"
    fi
}

# Deployment tracking
DEPLOYMENT_LOG="/tmp/pretix-deployment-$(date +%Y%m%d-%H%M%S).log"
DEPLOYMENT_START_TIME=$(date +%s)

# Trap for cleanup on exit
cleanup() {
    local exit_code=$?
    local end_time=$(date +%s)
    local duration=$((end_time - DEPLOYMENT_START_TIME))
    
    if [[ $exit_code -eq 0 ]]; then
        log_success "Deployment completed successfully in ${duration} seconds"
    else
        log_error "Deployment failed after ${duration} seconds"
        log_error "Check deployment log: $DEPLOYMENT_LOG"
    fi
    
    # Cleanup temporary files
    rm -f /tmp/tmp.* 2>/dev/null || true
}

trap cleanup EXIT

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    # Check if terraform is installed
    if ! command -v terraform &> /dev/null; then
        print_error "Terraform is not installed. Please install Terraform >= 1.4"
        exit 1
    fi
    
    # Check terraform version
    TERRAFORM_VERSION=$(terraform version -json | jq -r '.terraform_version')
    print_status "Found Terraform version: $TERRAFORM_VERSION"
    
    # Check if AWS CLI is installed
    if ! command -v aws &> /dev/null; then
        print_error "AWS CLI is not installed. Please install AWS CLI"
        exit 1
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials not configured. Please run 'aws configure'"
        exit 1
    fi
    
    print_status "Prerequisites check passed!"
}

# Validate terraform.tfvars
validate_config() {
    print_status "Validating configuration..."
    
    if [ ! -f "terraform.tfvars" ]; then
        print_error "terraform.tfvars not found. Please copy terraform.tfvars.example and customize it."
        exit 1
    fi
    
    # Check required variables
    REQUIRED_VARS=("domain_name" "hosted_zone_id")
    for var in "${REQUIRED_VARS[@]}"; do
        if ! grep -q "^${var}" terraform.tfvars; then
            print_error "Required variable '${var}' not found in terraform.tfvars"
            exit 1
        fi
    done
    
    print_status "Configuration validation passed!"
}

# Initialize Terraform
init_terraform() {
    print_status "Initializing Terraform..."
    terraform init
    print_status "Terraform initialized successfully!"
}

# Plan deployment
plan_deployment() {
    print_status "Planning deployment..."
    terraform plan -out=tfplan
    
    print_warning "Please review the plan above carefully."
    read -p "Do you want to continue with the deployment? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_status "Deployment cancelled."
        exit 0
    fi
}

# Apply deployment
apply_deployment() {
    print_status "Applying deployment..."
    terraform apply tfplan
    print_status "Infrastructure deployment completed!"
}

# Set up secrets
setup_secrets() {
    print_status "Setting up secrets in SSM Parameter Store..."
    
    # Get AWS region from terraform output
    AWS_REGION=$(terraform output -raw aws_region || echo "us-east-1")
    
    # Generate admin password if not set
    if ! aws ssm get-parameter --name "/pretix/admin/password" --region "$AWS_REGION" &> /dev/null; then
        ADMIN_PASSWORD=$(openssl rand -base64 16)
        aws ssm put-parameter \
            --name "/pretix/admin/password" \
            --value "$ADMIN_PASSWORD" \
            --type "SecureString" \
            --region "$AWS_REGION"
        print_status "Generated admin password and stored in SSM"
        print_warning "Admin password: $ADMIN_PASSWORD (save this securely!)"
    fi
    
    # Check SMTP password
    if ! aws ssm get-parameter --name "/pretix/smtp/password" --region "$AWS_REGION" &> /dev/null; then
        print_warning "SMTP password not set. You may need to configure this manually if using external SMTP."
        print_status "To set SMTP password: aws ssm put-parameter --name '/pretix/smtp/password' --value 'your-password' --type 'SecureString'"
    fi
    
    print_status "Secrets setup completed!"
}

# Display deployment information
show_deployment_info() {
    print_status "Deployment completed successfully!"
    echo
    echo "=== Deployment Information ==="
    
    # Get outputs
    DOMAIN=$(terraform output -raw domain_name || echo "N/A")
    APP_URL=$(terraform output -raw application_url || echo "N/A")
    ADMIN_URL=$(terraform output -raw admin_url || echo "N/A")
    ECR_REPO=$(terraform output -raw ecr_repository_url || echo "N/A")
    
    echo "Domain: $DOMAIN"
    echo "Application URL: $APP_URL"
    echo "Admin Panel: $ADMIN_URL"
    echo "ECR Repository: $ECR_REPO"
    echo
    
    echo "=== Next Steps ==="
    echo "1. Wait for SSL certificate validation (may take 5-10 minutes)"
    echo "2. Build and push your Docker image to ECR"
    echo "3. Deploy the application using GitHub Actions or manual deployment"
    echo "4. Access the admin panel and complete setup"
    echo
    echo "=== Useful Commands ==="
    echo "Check certificate status:"
    echo "  aws acm describe-certificate --certificate-arn \$(terraform output -raw ssl_certificate_arn)"
    echo
    echo "View application logs:"
    echo "  aws logs tail /aws/elasticbeanstalk/\$(terraform output -raw beanstalk_environment_name) --follow"
    echo
    echo "Build and push Docker image:"
    echo "  aws ecr get-login-password --region \$(terraform output -raw aws_region) | docker login --username AWS --password-stdin $ECR_REPO"
    echo "  docker build -f docker/Dockerfile -t pretix ."
    echo "  docker tag pretix:latest $ECR_REPO:latest"
    echo "  docker push $ECR_REPO:latest"
}

# Cleanup function
cleanup() {
    if [ -f "tfplan" ]; then
        rm tfplan
    fi
}

build_and_push_image() {
    print_status "Building and pushing Docker image..."
    
    # Get ECR repository URL from terraform output
    local ecr_repo_url
    ecr_repo_url=$(terraform output -raw ecr_repository_url)
    local aws_region="us-west-2"  # Use hardcoded region since terraform output doesn't have it
    
    if [ -z "$ecr_repo_url" ]; then
        print_error "Failed to get ECR repository URL from Terraform outputs."
        exit 1
    fi
    
    # Login to ECR
    aws ecr get-login-password --region "$aws_region" | docker login --username AWS --password-stdin "$ecr_repo_url"
    if [ $? -ne 0 ]; then
        print_error "ECR login failed."
        exit 1
    fi
    
    # Build and tag the image
    local image_tag
    image_tag="${ecr_repo_url}:latest"
    docker build -t "$image_tag" -f docker/Dockerfile docker/
    if [ $? -ne 0 ]; then
        print_error "Docker build failed."
        exit 1
    fi
    
    # Push the image to ECR
    docker push "$image_tag"
    if [ $? -ne 0 ]; then
        print_error "Docker push failed."
        exit 1
    fi
    
    print_status "Docker image pushed successfully to $image_tag"
}

deploy_to_beanstalk() {
    print_status "Deploying to Elastic Beanstalk..."
    
    # Create a new application version with timestamp
    local version_label="v$(date +%Y%m%d-%H%M%S)"
    local app_name="pretix-prod"
    local env_name="pretix-prod"
    
    # Create deployment package
    local temp_dir=$(mktemp -d)
    cp "deployment/initial/Dockerrun.aws.json" "$temp_dir/"
    cp -r "deployment/initial/.ebextensions" "$temp_dir/" 2>/dev/null || true
    cp -r "deployment/initial/.platform" "$temp_dir/" 2>/dev/null || true
    
    # Create zip file
    local zip_file="$temp_dir/deployment.zip"
    (cd "$temp_dir" && zip -r deployment.zip . -x "deployment.zip")
    
    # Upload to S3 and create application version
    local s3_bucket="elasticbeanstalk-us-west-2-578314019412"
    local s3_key="deployments/$version_label.zip"
    
    aws s3 cp "$zip_file" "s3://$s3_bucket/$s3_key"
    
    aws elasticbeanstalk create-application-version \
        --application-name "$app_name" \
        --version-label "$version_label" \
        --description "Automated deployment $(date)" \
        --source-bundle S3Bucket="$s3_bucket",S3Key="$s3_key"
    
    # Deploy the new version
    aws elasticbeanstalk update-environment \
        --environment-name "$env_name" \
        --version-label "$version_label"
    
    print_status "Deployment initiated. Version: $version_label"
    print_status "Waiting for deployment to complete..."
    
    # Wait for deployment to complete
    aws elasticbeanstalk wait environment-updated --environment-names "$env_name"
    
    # Cleanup
    rm -rf "$temp_dir"
    
    print_status "Deployment completed successfully!"
}

# Main execution
main() {
    print_status "Starting Pretix AWS deployment..."
    
    # Set trap for cleanup
    trap cleanup EXIT
    
    check_prerequisites
    validate_config

    if [ "$#" -eq 0 ]; then
        # Full deployment
        init_terraform
        plan_deployment
        apply_deployment
        setup_secrets
        build_and_push_image
        deploy_to_beanstalk
        show_deployment_info
    elif [ "$1" == "build" ]; then
        # Only build and push image
        init_terraform # Needed for outputs
        build_and_push_image
    elif [ "$1" == "deploy" ]; then
        # Build, push and deploy
        init_terraform # Needed for outputs
        build_and_push_image
        deploy_to_beanstalk
    else
        print_error "Invalid argument. Usage: $0 [build|deploy]"
        exit 1
    fi
    
    print_status "Deployment script completed successfully!"
}

# Run main function
main "$@"
