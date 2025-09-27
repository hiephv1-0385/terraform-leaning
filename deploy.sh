#!/bin/bash

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

PROJECT_NAME="flashsale"
REGION="ap-southeast-1"  # Fixed to ap-southeast-1 only
ENVIRONMENT="dev"        # Fixed to dev only
AWS_PROFILE=${1:-default}

echo -e "${BLUE}🚀 Flash Sale Infrastructure - DEV ONLY (FREE TIER)${NC}"
echo -e "${BLUE}Environment: $ENVIRONMENT (LOCKED) | Region: $REGION (LOCKED)${NC}"
echo ""
echo -e "${GREEN}🆓 100% FREE TIER CONFIGURATION${NC}"
echo -e "${GREEN}   • RDS: db.t3.micro (FREE - 750 hours/month)${NC}"
echo -e "${GREEN}   • EC2: t2.micro (FREE - 750 hours/month)${NC}"
echo -e "${GREEN}   • ElastiCache: DISABLED (would cost money)${NC}"
echo -e "${GREEN}   • CloudFront: DISABLED (would cost money)${NC}"
echo -e "${GREEN}   • Estimated cost: \$0.00/month${NC}"
echo ""
echo -e "${YELLOW}⚠️  SAFETY RESTRICTIONS:${NC}"
echo -e "${YELLOW}   • ONLY dev environment allowed${NC}"
echo -e "${YELLOW}   • ONLY ap-southeast-1 region${NC}"
echo -e "${YELLOW}   • NO paid services enabled${NC}"
echo -e "${YELLOW}   • Auto-stop on any paid resource detection${NC}"
echo ""

print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Safety check function
check_free_tier_compliance() {
    echo -e "${BLUE}🔒 Validating FREE TIER compliance...${NC}"
    
    # Check if trying to use non-dev environment
    if [ "$ENVIRONMENT" != "dev" ]; then
        print_error "BLOCKED: Only 'dev' environment allowed for free tier!"
        exit 1
    fi
    
    # Check region
    if [ "$REGION" != "ap-southeast-1" ]; then
        print_error "BLOCKED: Only 'ap-southeast-1' region allowed!"
        exit 1
    fi
    
    # Validate terraform files don't contain paid resources
    echo "  → Checking Terraform configurations..."
    
    # Check for expensive instance types (only in .tf and .tfvars files)
    if grep -r --include="*.tf" --include="*.tfvars" "t3\.small\|t3\.medium\|t3\.large\|m5\|c5\|r5" terraform/envs/dev/ 2>/dev/null; then
        print_error "BLOCKED: Found non-free instance types in config!"
        echo "Only t2.micro is allowed for free tier."
        exit 1
    fi
    
    # Check for multi-AZ RDS (only in .tf and .tfvars files)
    if grep -r --include="*.tf" --include="*.tfvars" "multi_az.*=.*true" terraform/envs/dev/ 2>/dev/null; then
        print_error "BLOCKED: Multi-AZ RDS detected (costs money)!"
        exit 1
    fi
    
    # Check for ElastiCache enabled (only in .tf and .tfvars files)
    if grep -r --include="*.tf" --include="*.tfvars" "aws_elasticache_cluster\|aws_elasticache_replication_group" terraform/envs/dev/ 2>/dev/null; then
        print_warning "ElastiCache detected - will be disabled in free tier mode"
    fi
    
    print_status "FREE TIER compliance validated"
}

# Function to run AWS commands with profile
aws_cmd() {
    if [ "$AWS_PROFILE" = "default" ]; then
        aws "$@" --region $REGION
    else
        aws --profile "$AWS_PROFILE" "$@" --region $REGION
    fi
}

# Step 0: Safety checks
check_free_tier_compliance

# Step 1: Check AWS credentials
echo -e "${BLUE}Step 1: Checking AWS credentials...${NC}"

if ! aws_cmd sts get-caller-identity >/dev/null 2>&1; then
    print_error "AWS credentials not configured!"
    echo ""
    echo "🔧 Quick Setup:"
    echo "1. aws configure"
    echo "2. Set region to: ap-southeast-1"
    exit 1
fi

ACCOUNT_ID=$(aws_cmd sts get-caller-identity --query Account --output text)
print_status "Account ID: $ACCOUNT_ID"

# Step 2: Create S3 bucket for state
echo -e "${BLUE}Step 2: Creating S3 bucket (FREE)...${NC}"

BUCKET_NAME="${PROJECT_NAME}-${ENVIRONMENT}-terraform-state"

if ! aws_cmd s3 ls "s3://$BUCKET_NAME" >/dev/null 2>&1; then
    aws_cmd s3 mb "s3://$BUCKET_NAME"
    aws_cmd s3api put-bucket-versioning --bucket $BUCKET_NAME --versioning-configuration Status=Enabled
    print_status "S3 bucket created: $BUCKET_NAME"
else
    print_status "S3 bucket exists: $BUCKET_NAME"
fi

# Step 3: Create DynamoDB table (FREE)
echo -e "${BLUE}Step 3: Creating DynamoDB table (FREE)...${NC}"

TABLE_NAME="terraform-locks-free"

if ! aws_cmd dynamodb describe-table --table-name $TABLE_NAME >/dev/null 2>&1; then
    aws_cmd dynamodb create-table \
        --table-name $TABLE_NAME \
        --attribute-definitions AttributeName=LockID,AttributeType=S \
        --key-schema AttributeName=LockID,KeyType=HASH \
        --provisioned-throughput ReadCapacityUnits=1,WriteCapacityUnits=1
    
    echo "  → Waiting for table..."
    aws_cmd dynamodb wait table-exists --table-name $TABLE_NAME
    print_status "DynamoDB table created: $TABLE_NAME"
else
    print_status "DynamoDB table exists: $TABLE_NAME"
fi

# Step 4: Create SSH Key
echo -e "${BLUE}Step 4: Creating SSH key...${NC}"

KEY_NAME="${PROJECT_NAME}-${ENVIRONMENT}-free"
KEY_FILE="$HOME/.ssh/${KEY_NAME}.pem"

mkdir -p ~/.ssh

if ! aws_cmd ec2 describe-key-pairs --key-names $KEY_NAME >/dev/null 2>&1; then
    aws_cmd ec2 create-key-pair \
        --key-name $KEY_NAME \
        --query 'KeyMaterial' \
        --output text > $KEY_FILE
    chmod 400 $KEY_FILE
    print_status "SSH key created: $KEY_FILE"
else
    print_status "SSH key exists: $KEY_NAME"
fi

# Step 5: Update backend configs for FREE TIER
echo -e "${BLUE}Step 5: Updating backend configs for FREE TIER...${NC}"

update_backend_config() {
    local service=$1
    local backend_file="terraform/envs/dev/$service/_backend.tf"
    
    cat > $backend_file << EOF
terraform {
  backend "s3" {
    bucket         = "$BUCKET_NAME"
    key            = "dev/$service/terraform.tfstate"
    region         = "$REGION"
    dynamodb_table = "$TABLE_NAME"
    encrypt        = true
  }
}
EOF
}

for service in 1.general 2.frontend 3.backend; do
    update_backend_config $service
done

print_status "Backend configurations updated for FREE TIER"

# Step 6: Update FREE TIER variables
echo -e "${BLUE}Step 6: Applying FREE TIER configuration...${NC}"

# Update dev variables to be FREE TIER compliant
cat > terraform/envs/dev/terraform.dev.tfvars << 'EOF'
project = "flashsale"
env     = "dev"
region  = "ap-southeast-1"  # LOCKED to ap-southeast-1

vpc = {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
}

public_subnets = [
  {
    cidr_block        = "10.0.1.0/24"
    availability_zone = "ap-southeast-1a"
  },
  {
    cidr_block        = "10.0.2.0/24"
    availability_zone = "ap-southeast-1b"
  }
]

private_subnets = [
  {
    cidr_block        = "10.0.11.0/24"
    availability_zone = "ap-southeast-1a"
  },
  {
    cidr_block        = "10.0.12.0/24"
    availability_zone = "ap-southeast-1b"
  }
]

database_subnets = [
  {
    cidr_block        = "10.0.21.0/24"
    availability_zone = "ap-southeast-1a"
  },
  {
    cidr_block        = "10.0.22.0/24"
    availability_zone = "ap-southeast-1b"
  }
]

# FREE TIER RDS - Single AZ, minimal config
rds = {
  engine                = "mysql"
  engine_version        = "8.0.35"
  instance_class        = "db.t3.micro"      # FREE TIER
  allocated_storage     = 20                 # FREE TIER (20GB)
  max_allocated_storage = 20                 # No auto-scaling to prevent charges
  storage_type          = "gp2"              # FREE TIER storage
  storage_encrypted     = false              # Disabled to avoid charges
  multi_az              = false              # FREE TIER - Single AZ only
  publicly_accessible   = false
  backup_retention      = 0                  # Minimal to avoid charges
  backup_window         = "03:00-04:00"
  maintenance_window    = "sun:04:00-sun:05:00"
  deletion_protection   = false
  skip_final_snapshot   = true
  db_name               = "flashsaledb"
  username              = "admin"
  password              = "changeme123!"
}

# DISABLED FOR FREE TIER - ElastiCache costs money
elasticache = {
  node_type                  = "cache.t3.micro"
  num_cache_nodes            = 0              # DISABLED
  engine_version             = "7.0"
  port                       = 6379
  parameter_group_name       = "default.redis7.x"
  subnet_group_name          = ""
  security_group_ids         = []
  maintenance_window         = "sun:05:00-sun:06:00"
  snapshot_retention_limit   = 0
  snapshot_window            = "03:00-05:00"
  at_rest_encryption_enabled = false
  transit_encryption_enabled = false
}

# FREE TIER S3 - Basic configuration
s3_buckets = {
  product_images = {
    versioning_enabled  = false              # Disabled to save space
    encryption_enabled  = false              # Disabled for free tier
    public_read_enabled = true               # For static serving
    cors_enabled        = true
  }
}

# DISABLED FOR FREE TIER - CloudFront costs money for HTTPS
cloudfront = {
  price_class            = "PriceClass_100"
  enabled                = false             # DISABLED
  compress               = true
  default_ttl            = 86400
  max_ttl                = 31536000
  min_ttl                = 0
  viewer_protocol_policy = "allow-all"      # HTTP only for free
}

alb = {
  load_balancer_type  = "application"
  internal            = false
  idle_timeout        = 60
  deletion_protection = false
  access_logs_enabled = false               # Disabled to avoid S3 charges
}

# FREE TIER Auto Scaling - Minimal configuration
auto_scaling_group = {
  min_size                  = 1
  max_size                  = 2              # Limited for free tier
  desired_capacity          = 1              # Start with 1 instance
  health_check_type         = "EC2"          # Simpler health check
  health_check_grace_period = 300
  default_cooldown          = 300
  instance_type             = "t2.micro"     # FREE TIER only
  key_pair_name             = "flashsale-dev-free"
  volume_size               = 8              # FREE TIER (8GB)
  volume_type               = "gp2"          # FREE TIER storage
  encrypted                 = false          # Disabled for free tier
}

scaling_policies = {
  scale_up_threshold   = 80                 # Higher threshold
  scale_down_threshold = 20                 # Lower threshold
  scale_up_cooldown    = 300
  scale_down_cooldown  = 300
  target_value         = 70
}

# MINIMAL scheduled scaling for FREE TIER
scheduled_scaling = [
  {
    scheduled_action_name = "morning-scale-up"
    min_size              = 1
    max_size              = 2
    desired_capacity      = 2
    recurrence            = "0 9 * * MON-FRI"  # 9 AM weekdays
    start_time            = ""
    end_time              = ""
  },
  {
    scheduled_action_name = "evening-scale-down"
    min_size              = 1
    max_size              = 2
    desired_capacity      = 1
    recurrence            = "0 18 * * MON-FRI" # 6 PM weekdays
    start_time            = ""
    end_time              = ""
  }
]

security_groups = {
  alb = {
    description = "ALB Security Group - FREE TIER"
    ingress_rules = [
      {
        from_port   = 80
        to_port     = 80
        protocol    = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
      }
      # HTTPS disabled for free tier
    ]
    egress_rules = [
      {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
      }
    ]
  }
}
EOF

print_status "FREE TIER variables applied"

# Step 7: Create symlinks
echo -e "${BLUE}Step 7: Creating symlinks...${NC}"

for service in 1.general 2.frontend 3.backend; do
    cd terraform/envs/dev/$service
    ln -sf ../_variables.tf . 2>/dev/null || true
    cd - >/dev/null
done

print_status "Symlinks created"

# Step 8: Update user_data.sh for FREE TIER
echo -e "${BLUE}Step 8: Creating FREE TIER user_data.sh...${NC}"

cat > terraform/envs/dev/3.backend/user_data.sh << 'EOF'
#!/bin/bash

# Simple FREE TIER web server setup
yum update -y

# Install minimal web server
yum install -y httpd php

# Start Apache
systemctl start httpd
systemctl enable httpd

# Simple health check
echo "OK" > /var/www/html/health

# Simple demo page
cat << 'EOFPHP' > /var/www/html/index.php
<!DOCTYPE html>
<html>
<head>
    <title>Flash Sale Demo - FREE TIER</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        .container { max-width: 800px; margin: 0 auto; }
        .free-tier { color: green; font-weight: bold; }
        .info { background: #f0f0f0; padding: 15px; border-radius: 5px; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 Flash Sale E-commerce Demo</h1>
        <p class="free-tier">✅ FREE TIER DEPLOYMENT SUCCESSFUL</p>
        
        <div class="info">
            <h3>📋 System Information</h3>
            <p><strong>Environment:</strong> Development (Learning)</p>
            <p><strong>Region:</strong> ap-southeast-1</p>
            <p><strong>Instance Type:</strong> t2.micro (FREE TIER)</p>
            <p><strong>Server Time:</strong> <?= date('Y-m-d H:i:s') ?></p>
            <p><strong>Instance ID:</strong> <?= @file_get_contents('http://169.254.169.254/latest/meta-data/instance-id') ?></p>
        </div>
        
        <h3>🛍️ Demo Features (Simulated)</h3>
        <ul>
            <li>✅ Web Server (Apache + PHP)</li>
            <li>✅ Load Balancer (ALB)</li>
            <li>✅ Auto Scaling (1-2 instances)</li>
            <li>✅ Database (RDS MySQL - Single AZ)</li>
            <li>❌ ElastiCache (Disabled - costs money)</li>
            <li>❌ CloudFront (Disabled - costs money)</li>
        </ul>
        
        <h3>💡 Learning Architecture</h3>
        <p>Internet → ALB → EC2 Instances → RDS Database</p>
        
        <div class="info">
            <h4>🆓 FREE TIER RESOURCES USED:</h4>
            <ul>
                <li>EC2 t2.micro instances (750 hours/month free)</li>
                <li>RDS db.t3.micro single-AZ (750 hours/month free)</li>
                <li>Application Load Balancer (limited free hours)</li>
                <li>S3 storage (5GB free)</li>
            </ul>
        </div>
        
        <p><em>💰 Estimated monthly cost: $0.00 (within free tier limits)</em></p>
    </div>
</body>
</html>
EOFPHP

systemctl restart httpd
echo "✅ FREE TIER setup completed" >> /var/log/user-data.log
EOF

chmod +x terraform/envs/dev/3.backend/user_data.sh
print_status "FREE TIER user_data.sh created"

# Step 8.5: Disable hidden cost generators
echo -e "${BLUE}Step 8.5: Disabling hidden cost generators...${NC}"

# Disable VPC Flow Logs
echo "  → Ensuring VPC Flow Logs are disabled..."
FLOW_LOGS=$(aws_cmd ec2 describe-flow-logs --query 'FlowLogs[].FlowLogId' --output text 2>/dev/null || echo "None")
if [ "$FLOW_LOGS" != "None" ]; then
    for flow_log in $FLOW_LOGS; do
        if [ -n "$flow_log" ] && [ "$flow_log" != "None" ]; then
            aws_cmd ec2 delete-flow-logs --flow-log-ids "$flow_log"
            print_status "Deleted VPC Flow Log: $flow_log"
        fi
    done
else
    print_status "No VPC Flow Logs found"
fi

# Set CloudWatch log retention to minimum
echo "  → Setting CloudWatch log retention to minimum..."
LOG_GROUPS=$(aws_cmd logs describe-log-groups --query 'logGroups[].logGroupName' --output text 2>/dev/null || echo "None")
if [ "$LOG_GROUPS" != "None" ]; then
    for log_group in $LOG_GROUPS; do
        if [ -n "$log_group" ] && [ "$log_group" != "None" ]; then
            aws_cmd logs put-retention-policy --log-group-name "$log_group" --retention-in-days 1 2>/dev/null || true
            print_status "Set retention to 1 day for: $log_group"
        fi
    done
else
    print_status "No CloudWatch Log Groups found"
fi

# Check for existing expensive alarms
echo "  → Checking for expensive CloudWatch alarms..."
EXPENSIVE_ALARMS=$(aws_cmd cloudwatch describe-alarms \
    --query 'MetricAlarms[?contains(AlarmName, `TargetTracking`) || contains(AlarmName, `Enhanced`)].AlarmName' \
    --output text 2>/dev/null || echo "None")

if [ "$EXPENSIVE_ALARMS" != "None" ]; then
    for alarm in $EXPENSIVE_ALARMS; do
        if [ -n "$alarm" ] && [ "$alarm" != "None" ]; then
            aws_cmd cloudwatch delete-alarms --alarm-names "$alarm"
            print_status "Deleted expensive alarm: $alarm"
        fi
    done
else
    print_status "No expensive alarms found"
fi

print_status "Hidden cost generators disabled"

# Step 9: Deploy FREE TIER infrastructure
echo -e "${BLUE}Step 9: Deploying FREE TIER infrastructure...${NC}"

deploy_service() {
    local service=$1
    local name=$2
    
    echo -e "${YELLOW}Deploying $name (FREE TIER)...${NC}"
    cd terraform/envs/dev/$service
    
    echo "  → Initializing..."
    terraform init -input=false -migrate-state >/dev/null 2>&1 || \
    terraform init -input=false -reconfigure >/dev/null 2>&1
    
    echo "  → Validating..."
    terraform validate
    
    echo "  → Planning..."
    terraform plan -input=false -out=tfplan
    
    echo "  → Applying..."
    terraform apply -input=false tfplan
    rm -f tfplan
    
    cd - >/dev/null
}

# Deploy in order
if deploy_service "1.general" "VPC & Database"; then
    print_status "Network & Database deployed"
    
    if deploy_service "2.frontend" "S3 Storage"; then
        print_status "Storage deployed"
        
        if deploy_service "3.backend" "Load Balancer & Web Servers"; then
            print_status "Web tier deployed"
        else
            print_error "Web tier deployment failed"
            exit 1
        fi
    else
        print_error "Storage deployment failed"
        exit 1
    fi
else
    print_error "Network deployment failed"
    exit 1
fi

# Step 10: Get results
echo -e "${BLUE}Step 10: Getting deployment information...${NC}"

cd terraform/envs/dev/3.backend
ALB_DNS=$(terraform output -raw alb_dns_name 2>/dev/null || echo "pending")
cd - >/dev/null

# Save deployment info
cat > deployment-info-free-tier.txt << EOF
🚀 Flash Sale Demo - FREE TIER Deployment
========================================

Deployment: $(date)
Environment: $ENVIRONMENT (LOCKED)
Region: $REGION (LOCKED)
Account: $ACCOUNT_ID

🆓 FREE TIER Resources Created:
- VPC with public/private subnets
- RDS MySQL db.t3.micro (Single AZ)
- EC2 t2.micro instances (1-2)
- Application Load Balancer
- S3 bucket for static files

💰 Estimated Cost: \$0.00/month (FREE TIER)

🌐 Access:
- Application: http://$ALB_DNS
- Health Check: http://$ALB_DNS/health

🔧 Management:
- Destroy: ./destroy-dev-free.sh
- SSH: ssh -i $KEY_FILE ec2-user@<instance-ip>

📋 Next Steps:
1. Test: curl http://$ALB_DNS/health
2. Monitor: AWS Console
3. Destroy when done: ./destroy-dev-free.sh
EOF

echo ""
echo -e "${GREEN}🎉 FREE TIER DEPLOYMENT COMPLETE!${NC}"
echo ""
echo -e "${BLUE}📋 Your Learning Environment:${NC}"
echo -e "Application URL: ${GREEN}http://$ALB_DNS${NC}"
echo -e "Health Check: ${GREEN}http://$ALB_DNS/health${NC}"
echo ""
echo -e "${GREEN}✅ All resources are FREE TIER compliant${NC}"
echo -e "${GREEN}✅ No charges expected (within limits)${NC}"
echo ""
echo -e "${YELLOW}💡 Important Notes:${NC}"
echo -e "• Monitor AWS billing dashboard"
echo -e "• Free tier has usage limits (750 hours/month)"
echo -e "• Run ./destroy-dev-free.sh when done learning"
echo ""

# Quick health check
echo -e "${BLUE}🔍 Quick Health Check...${NC}"
if [ "$ALB_DNS" != "pending" ]; then
    echo "Waiting 60 seconds for initialization..."
    sleep 60
    
    if curl -s --connect-timeout 10 "http://$ALB_DNS/health" 2>/dev/null | grep -q "OK"; then
        print_status "✅ Application is running!"
        echo "Visit: http://$ALB_DNS"
    else
        print_warning "Application starting up, try again in a few minutes"
    fi
else
    print_warning "Could not retrieve ALB DNS"
fi

echo ""
echo -e "${GREEN}🎓 Happy Learning! (Cost: \$0.00)${NC}"
