#!/bin/bash

# Pretix AWS Infrastructure Destruction Script
# This script safely destroys the Pretix infrastructure created by Terraform

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Warning about data loss
show_warning() {
    echo
    print_error "⚠️  DANGER: This will PERMANENTLY DESTROY all infrastructure and data!"
    echo
    echo "This includes:"
    echo "- RDS database and all data"
    echo "- EFS file system and all files"
    echo "- ECR repository and Docker images"
    echo "- All application logs"
    echo "- SSL certificates"
    echo "- All other AWS resources"
    echo
    print_warning "Make sure you have:"
    echo "1. Backed up your database"
    echo "2. Exported your pretix data"
    echo "3. Saved any important files from EFS"
    echo "4. Confirmed this is what you want to do"
    echo
}

# Backup reminder
backup_reminder() {
    print_status "Backup commands (run these BEFORE destruction if needed):"
    echo
    echo "# Export pretix data:"
    echo "docker exec \$(docker ps -q --filter 'ancestor=*pretix*') pretix export_data /tmp/backup.json"
    echo "docker cp \$(docker ps -q --filter 'ancestor=*pretix*'):/tmp/backup.json ./pretix-backup.json"
    echo
    echo "# Create RDS snapshot:"
    echo "aws rds create-db-snapshot --db-instance-identifier \$(terraform output -raw rds_instance_id) --db-snapshot-identifier pretix-final-backup-\$(date +%Y%m%d-%H%M%S)"
    echo
}

# Confirm destruction
confirm_destruction() {
    echo
    read -p "Type 'DESTROY' to confirm you want to destroy all infrastructure: " -r
    if [[ $REPLY != "DESTROY" ]]; then
        print_status "Destruction cancelled."
        exit 0
    fi
    
    echo
    read -p "Are you absolutely sure? This cannot be undone! (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_status "Destruction cancelled."
        exit 0
    fi
}

# Disable deletion protection
disable_protections() {
    print_status "Disabling deletion protection..."
    
    # Get RDS instance ID
    RDS_INSTANCE=$(terraform output -raw rds_instance_id 2>/dev/null || echo "")
    
    if [ -n "$RDS_INSTANCE" ]; then
        print_status "Disabling RDS deletion protection..."
        aws rds modify-db-instance \
            --db-instance-identifier "$RDS_INSTANCE" \
            --no-deletion-protection \
            --apply-immediately || true
        
        # Wait a moment for the change to take effect
        sleep 10
    fi
}

# Destroy infrastructure
destroy_infrastructure() {
    print_status "Destroying infrastructure with Terraform..."
    
    # First try to destroy normally
    if ! terraform destroy -auto-approve; then
        print_warning "Normal destruction failed, trying targeted destruction..."
        
        # Try to destroy problematic resources first
        terraform destroy -target=aws_elastic_beanstalk_environment.main -auto-approve || true
        terraform destroy -target=aws_db_instance.main -auto-approve || true
        terraform destroy -target=aws_elasticache_replication_group.main -auto-approve || true
        
        # Then try full destruction again
        terraform destroy -auto-approve
    fi
    
    print_status "Infrastructure destruction completed!"
}

# Clean up local files
cleanup_local() {
    print_status "Cleaning up local files..."
    
    # Remove terraform state files (if using local state)
    rm -f terraform.tfstate*
    rm -f tfplan
    rm -rf .terraform/
    
    # Remove deployment artifacts
    rm -f deployment.zip
    rm -rf deployment-package/
    
    print_status "Local cleanup completed!"
}

# Main execution
main() {
    print_status "Starting Pretix infrastructure destruction..."
    
    # Check if terraform is initialized
    if [ ! -d ".terraform" ]; then
        print_error "Terraform not initialized. Run 'terraform init' first."
        exit 1
    fi
    
    show_warning
    backup_reminder
    confirm_destruction
    disable_protections
    destroy_infrastructure
    cleanup_local
    
    print_status "Destruction completed successfully!"
    echo
    print_warning "Remember to:"
    echo "1. Check AWS Console to ensure all resources are deleted"
    echo "2. Remove any manual backups you no longer need"
    echo "3. Delete the S3 bucket used for Terraform state (if applicable)"
    echo "4. Remove any Route53 records if they weren't managed by Terraform"
}

# Run main function
main "$@"
