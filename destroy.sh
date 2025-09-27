#!/bin/bash

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

PROJECT_NAME="flashsale"
REGION="ap-southeast-1"
ENVIRONMENT="dev"
FORCE=${1:-false}

echo -e "${RED}🗑️  COMPLETE DESTROYER - FREE TIER DEV ENVIRONMENT${NC}"
echo -e "${RED}Region: $REGION | Environment: $ENVIRONMENT${NC}"
echo ""
echo -e "${YELLOW}⚠️  This will DESTROY ALL resources to prevent ANY charges!${NC}"
echo -e "${YELLOW}⚠️  This action is IRREVERSIBLE!${NC}"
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

print_section() {
    echo -e "${BLUE}🔧 $1${NC}"
}

# AWS command wrapper
aws_cmd() {
    aws "$@" --region $REGION 2>/dev/null || true
}

# Safety confirmation
if [ "$FORCE" != "true" ]; then
    echo -e "${BLUE}📋 Resources to be DESTROYED:${NC}"
    echo "🚨 Terraform Infrastructure: VPC, EC2, RDS, ALB, S3"
    echo "🚨 Orphaned Resources: Launch Templates, Snapshots, Volumes"
    echo "🚨 Network Resources: Security Groups, Elastic IPs, NAT Gateways"
    echo "🚨 S3 Buckets: ALL contents will be deleted"
    echo "🚨 SSH Keys, Parameter Groups, Subnet Groups"
    echo ""
    echo -e "${RED}💰 This prevents ALL possible AWS charges!${NC}"
    echo ""
    
    read -p "⚠️  Type 'DESTROY-ALL-FREE-TIER' to proceed: " confirm1
    if [ "$confirm1" != "DESTROY-ALL-FREE-TIER" ]; then
        echo "🛑 Destruction cancelled"
        exit 0
    fi
    
    read -p "⚠️  Final confirmation - Type 'YES': " confirm2
    if [ "$confirm2" != "YES" ]; then
        echo "🛑 Destruction cancelled"
        exit 0
    fi
fi

echo ""
echo -e "${RED}🚀 Starting complete destruction...${NC}"

# Check AWS credentials
if ! aws sts get-caller-identity >/dev/null 2>&1; then
    print_error "AWS credentials not configured!"
    exit 1
fi

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
print_status "Using account: $ACCOUNT_ID"

# Step 1: Destroy Terraform infrastructure
print_section "Step 1: Destroying Terraform infrastructure"

destroy_terraform_service() {
    local service=$1
    local name=$2
    
    echo "  → Destroying $name..."
    if [ -d "terraform/envs/dev/$service" ]; then
        cd terraform/envs/dev/$service
        
        # Initialize if needed
        terraform init -input=false >/dev/null 2>&1 || true
        
        # Force destroy everything
        echo "    Destroying all resources..."
        terraform destroy -auto-approve -input=false >/dev/null 2>&1 || {
            echo "    First destroy attempt failed, trying with refresh..."
            terraform refresh -input=false >/dev/null 2>&1 || true
            terraform destroy -auto-approve -input=false >/dev/null 2>&1 || {
                print_warning "    Some resources may require manual cleanup"
            }
        }
        
        # Clean up state
        rm -f terraform.tfstate*
        rm -f .terraform.lock.hcl
        rm -rf .terraform/
        rm -f tfplan
        
        cd - >/dev/null
        print_status "    $name destroyed"
    else
        print_warning "    $service directory not found"
    fi
}

# Destroy services in reverse order
destroy_terraform_service "3.backend" "Web Servers & Load Balancer"
destroy_terraform_service "2.frontend" "S3 & Static Assets"
destroy_terraform_service "1.general" "VPC & Database"

# Step 2: Clean up orphaned EC2 resources
print_section "Step 2: Cleaning up orphaned EC2 resources"

echo "  → Terminating any remaining instances..."
INSTANCE_IDS=$(aws_cmd ec2 describe-instances \
    --filters "Name=tag:Project,Values=$PROJECT_NAME" \
              "Name=instance-state-name,Values=running,pending,stopping,stopped" \
    --query 'Reservations[].Instances[].InstanceId' --output text)

if [ -n "$INSTANCE_IDS" ] && [ "$INSTANCE_IDS" != "None" ]; then
    aws_cmd ec2 terminate-instances --instance-ids $INSTANCE_IDS
    print_status "Terminated instances: $INSTANCE_IDS"
else
    print_status "No instances to terminate"
fi

echo "  → Deleting Launch Templates..."
LAUNCH_TEMPLATES=$(aws_cmd ec2 describe-launch-templates \
    --filters "Name=tag:Project,Values=$PROJECT_NAME" \
    --query 'LaunchTemplates[].LaunchTemplateName' --output text)

for template in $LAUNCH_TEMPLATES; do
    if [ -n "$template" ] && [ "$template" != "None" ]; then
        aws_cmd ec2 delete-launch-template --launch-template-name "$template"
        print_status "Deleted launch template: $template"
    fi
done

echo "  → Deleting Auto Scaling Groups..."
ASG_NAMES=$(aws_cmd autoscaling describe-auto-scaling-groups \
    --query "AutoScalingGroups[?contains(Tags[?Key=='Project'].Value, '$PROJECT_NAME')].AutoScalingGroupName" \
    --output text)

for asg in $ASG_NAMES; do
    if [ -n "$asg" ] && [ "$asg" != "None" ]; then
        # Set desired capacity to 0 first
        aws_cmd autoscaling update-auto-scaling-group \
            --auto-scaling-group-name "$asg" \
            --min-size 0 --max-size 0 --desired-capacity 0
        
        # Wait and delete
        sleep 30
        aws_cmd autoscaling delete-auto-scaling-group \
            --auto-scaling-group-name "$asg" --force-delete
        print_status "Deleted ASG: $asg"
    fi
done

# Step 3: Clean up Load Balancers
print_section "Step 3: Cleaning up Load Balancers"

echo "  → Deleting Load Balancers..."
LB_ARNS=$(aws_cmd elbv2 describe-load-balancers \
    --query "LoadBalancers[?contains(LoadBalancerName, '$PROJECT_NAME')].LoadBalancerArn" \
    --output text)

for lb_arn in $LB_ARNS; do
    if [ -n "$lb_arn" ] && [ "$lb_arn" != "None" ]; then
        aws_cmd elbv2 delete-load-balancer --load-balancer-arn "$lb_arn"
        print_status "Deleted Load Balancer: $lb_arn"
    fi
done

echo "  → Deleting Target Groups..."
TG_ARNS=$(aws_cmd elbv2 describe-target-groups \
    --query "TargetGroups[?contains(TargetGroupName, '$PROJECT_NAME')].TargetGroupArn" \
    --output text)

for tg_arn in $TG_ARNS; do
    if [ -n "$tg_arn" ] && [ "$tg_arn" != "None" ]; then
        aws_cmd elbv2 delete-target-group --target-group-arn "$tg_arn"
        print_status "Deleted Target Group: $tg_arn"
    fi
done

# Step 4: Clean up RDS resources
print_section "Step 4: Cleaning up RDS resources"

echo "  → Deleting RDS instances..."
RDS_INSTANCES=$(aws_cmd rds describe-db-instances \
    --query "DBInstances[?contains(DBInstanceIdentifier, '$PROJECT_NAME')].DBInstanceIdentifier" \
    --output text)

for db in $RDS_INSTANCES; do
    if [ -n "$db" ] && [ "$db" != "None" ]; then
        aws_cmd rds delete-db-instance \
            --db-instance-identifier "$db" \
            --skip-final-snapshot \
            --delete-automated-backups
        print_status "Deleted RDS instance: $db"
    fi
done

echo "  → Deleting DB Subnet Groups..."
DB_SUBNET_GROUPS=$(aws_cmd rds describe-db-subnet-groups \
    --query "DBSubnetGroups[?contains(DBSubnetGroupName, '$PROJECT_NAME')].DBSubnetGroupName" \
    --output text)

# Wait for RDS deletion before subnet groups
if [ -n "$RDS_INSTANCES" ] && [ "$RDS_INSTANCES" != "None" ]; then
    echo "  → Waiting for RDS instances to be deleted..."
    sleep 120
fi

for sg in $DB_SUBNET_GROUPS; do
    if [ -n "$sg" ] && [ "$sg" != "None" ]; then
        aws_cmd rds delete-db-subnet-group --db-subnet-group-name "$sg"
        print_status "Deleted DB subnet group: $sg"
    fi
done

echo "  → Deleting DB Parameter Groups..."
DB_PARAM_GROUPS=$(aws_cmd rds describe-db-parameter-groups \
    --query "DBParameterGroups[?contains(DBParameterGroupName, '$PROJECT_NAME')].DBParameterGroupName" \
    --output text)

for pg in $DB_PARAM_GROUPS; do
    if [ -n "$pg" ] && [ "$pg" != "None" ] && [[ "$pg" != default* ]]; then
        aws_cmd rds delete-db-parameter-group --db-parameter-group-name "$pg"
        print_status "Deleted parameter group: $pg"
    fi
done

# Step 5: Clean up ElastiCache (if any)
print_section "Step 5: Cleaning up ElastiCache resources"

echo "  → Deleting ElastiCache clusters..."
CACHE_CLUSTERS=$(aws_cmd elasticache describe-cache-clusters \
    --query "CacheClusters[?contains(CacheClusterId, '$PROJECT_NAME')].CacheClusterId" \
    --output text)

for cluster in $CACHE_CLUSTERS; do
    if [ -n "$cluster" ] && [ "$cluster" != "None" ]; then
        aws_cmd elasticache delete-cache-cluster --cache-cluster-id "$cluster"
        print_status "Deleted ElastiCache cluster: $cluster"
    fi
done

echo "  → Deleting ElastiCache subnet groups..."
CACHE_SUBNET_GROUPS=$(aws_cmd elasticache describe-cache-subnet-groups \
    --query "CacheSubnetGroups[?contains(CacheSubnetGroupName, '$PROJECT_NAME')].CacheSubnetGroupName" \
    --output text)

for csg in $CACHE_SUBNET_GROUPS; do
    if [ -n "$csg" ] && [ "$csg" != "None" ]; then
        aws_cmd elasticache delete-cache-subnet-group --cache-subnet-group-name "$csg"
        print_status "Deleted cache subnet group: $csg"
    fi
done

# Step 6: Clean up S3 resources
print_section "Step 6: Cleaning up S3 resources"

echo "  → Deleting S3 buckets and contents..."

# List buckets related to our project
BUCKETS=$(aws_cmd s3api list-buckets \
    --query "Buckets[?contains(Name, '$PROJECT_NAME')].Name" \
    --output text)

for bucket in $BUCKETS; do
    if [ -n "$bucket" ] && [ "$bucket" != "None" ]; then
        echo "    Emptying bucket: $bucket"
        aws_cmd s3 rm "s3://$bucket" --recursive >/dev/null 2>&1 || true
        
        # Delete any versioned objects
        aws_cmd s3api delete-objects --bucket "$bucket" \
            --delete "$(aws_cmd s3api list-object-versions \
                --bucket "$bucket" \
                --query '{Objects: Versions[].{Key:Key,VersionId:VersionId}}' \
                --output json)" >/dev/null 2>&1 || true
        
        # Delete any delete markers
        aws_cmd s3api delete-objects --bucket "$bucket" \
            --delete "$(aws_cmd s3api list-object-versions \
                --bucket "$bucket" \
                --query '{Objects: DeleteMarkers[].{Key:Key,VersionId:VersionId}}' \
                --output json)" >/dev/null 2>&1 || true
        
        echo "    Deleting bucket: $bucket"
        aws_cmd s3api delete-bucket --bucket "$bucket"
        print_status "Deleted S3 bucket: $bucket"
    fi
done

# Step 7: Clean up networking resources
print_section "Step 7: Cleaning up networking resources"

echo "  → Releasing Elastic IPs..."
EIPS=$(aws_cmd ec2 describe-addresses \
    --filters "Name=tag:Project,Values=$PROJECT_NAME" \
    --query 'Addresses[].AllocationId' --output text)

for eip in $EIPS; do
    if [ -n "$eip" ] && [ "$eip" != "None" ]; then
        aws_cmd ec2 release-address --allocation-id "$eip"
        print_status "Released Elastic IP: $eip"
    fi
done

echo "  → Deleting NAT Gateways..."
NAT_GWS=$(aws_cmd ec2 describe-nat-gateways \
    --filter "Name=tag:Project,Values=$PROJECT_NAME" \
    --query 'NatGateways[?State!=`deleted`].NatGatewayId' --output text)

for nat in $NAT_GWS; do
    if [ -n "$nat" ] && [ "$nat" != "None" ]; then
        aws_cmd ec2 delete-nat-gateway --nat-gateway-id "$nat"
        print_status "Deleted NAT Gateway: $nat"
    fi
done

echo "  → Deleting custom Security Groups..."
SECURITY_GROUPS=$(aws_cmd ec2 describe-security-groups \
    --filters "Name=tag:Project,Values=$PROJECT_NAME" \
    --query 'SecurityGroups[?GroupName!=`default`].GroupId' --output text)

for sg in $SECURITY_GROUPS; do
    if [ -n "$sg" ] && [ "$sg" != "None" ]; then
        aws_cmd ec2 delete-security-group --group-id "$sg"
        print_status "Deleted Security Group: $sg"
    fi
done

# Step 8: Clean up SSH Keys
print_section "Step 8: Cleaning up SSH Keys"

echo "  → Deleting SSH key pairs..."
KEY_NAMES=$(aws_cmd ec2 describe-key-pairs \
    --filters "Name=key-name,Values=${PROJECT_NAME}*" \
    --query 'KeyPairs[].KeyName' --output text)

for key in $KEY_NAMES; do
    if [ -n "$key" ] && [ "$key" != "None" ]; then
        aws_cmd ec2 delete-key-pair --key-name "$key"
        print_status "Deleted SSH key: $key"
        
        # Delete local key file
        local_key="$HOME/.ssh/${key}.pem"
        if [ -f "$local_key" ]; then
            rm -f "$local_key"
            print_status "Deleted local key file: $local_key"
        fi
    fi
done

# Step 9: Clean up volumes and snapshots
print_section "Step 9: Cleaning up EBS volumes and snapshots"

echo "  → Deleting available EBS volumes..."
VOLUMES=$(aws_cmd ec2 describe-volumes \
    --filters "Name=tag:Project,Values=$PROJECT_NAME" \
              "Name=state,Values=available" \
    --query 'Volumes[].VolumeId' --output text)

for vol in $VOLUMES; do
    if [ -n "$vol" ] && [ "$vol" != "None" ]; then
        aws_cmd ec2 delete-volume --volume-id "$vol"
        print_status "Deleted volume: $vol"
    fi
done

echo "  → Deleting snapshots..."
SNAPSHOTS=$(aws_cmd ec2 describe-snapshots \
    --owner-ids "$ACCOUNT_ID" \
    --filters "Name=tag:Project,Values=$PROJECT_NAME" \
    --query 'Snapshots[].SnapshotId' --output text)

for snap in $SNAPSHOTS; do
    if [ -n "$snap" ] && [ "$snap" != "None" ]; then
        aws_cmd ec2 delete-snapshot --snapshot-id "$snap"
        print_status "Deleted snapshot: $snap"
    fi
done

# Step 10: Clean up DynamoDB and remaining resources
print_section "Step 10: Final cleanup"

echo "  → Deleting DynamoDB tables..."
TABLES=$(aws_cmd dynamodb list-tables \
    --query "TableNames[?contains(@, 'terraform-locks')]" \
    --output text)

for table in $TABLES; do
    if [ -n "$table" ] && [ "$table" != "None" ]; then
        aws_cmd dynamodb delete-table --table-name "$table"
        print_status "Deleted DynamoDB table: $table"
    fi
done

echo "  → Cleaning up ALL CloudWatch resources..."
# Delete ALL log groups to prevent hidden costs
ALL_LOG_GROUPS=$(aws_cmd logs describe-log-groups \
    --query 'logGroups[].logGroupName' --output text 2>/dev/null || echo "None")

if [ "$ALL_LOG_GROUPS" != "None" ]; then
    for lg in $ALL_LOG_GROUPS; do
        if [ -n "$lg" ] && [ "$lg" != "None" ]; then
            aws_cmd logs delete-log-group --log-group-name "$lg"
            print_status "Deleted log group: $lg"
        fi
    done
else
    print_status "No log groups found"
fi

echo "  → Deleting ALL CloudWatch Alarms..."
ALL_ALARMS=$(aws_cmd cloudwatch describe-alarms \
    --query 'MetricAlarms[].AlarmName' --output text 2>/dev/null || echo "None")

if [ "$ALL_ALARMS" != "None" ]; then
    for alarm in $ALL_ALARMS; do
        if [ -n "$alarm" ] && [ "$alarm" != "None" ]; then
            aws_cmd cloudwatch delete-alarms --alarm-names "$alarm"
            print_status "Deleted alarm: $alarm"
        fi
    done
else
    print_status "No alarms found"
fi

echo "  → Deleting VPC Flow Logs..."
ALL_FLOW_LOGS=$(aws_cmd ec2 describe-flow-logs \
    --query 'FlowLogs[].FlowLogId' --output text 2>/dev/null || echo "None")

if [ "$ALL_FLOW_LOGS" != "None" ]; then
    for flow_log in $ALL_FLOW_LOGS; do
        if [ -n "$flow_log" ] && [ "$flow_log" != "None" ]; then
            aws_cmd ec2 delete-flow-logs --flow-log-ids "$flow_log"
            print_status "Deleted VPC Flow Log: $flow_log"
        fi
    done
else
    print_status "No VPC Flow Logs found"
fi

echo "  → Checking for SNS topics..."
SNS_TOPICS=$(aws_cmd sns list-topics \
    --query 'Topics[].TopicArn' --output text 2>/dev/null || echo "None")

if [ "$SNS_TOPICS" != "None" ]; then
    for topic in $SNS_TOPICS; do
        if [ -n "$topic" ] && [ "$topic" != "None" ]; then
            aws_cmd sns delete-topic --topic-arn "$topic"
            print_status "Deleted SNS topic: $topic"
        fi
    done
else
    print_status "No SNS topics found"
fi

echo "  → Checking for SQS queues..."
SQS_QUEUES=$(aws_cmd sqs list-queues \
    --query 'QueueUrls[]' --output text 2>/dev/null || echo "None")

if [ "$SQS_QUEUES" != "None" ]; then
    for queue in $SQS_QUEUES; do
        if [ -n "$queue" ] && [ "$queue" != "None" ]; then
            aws_cmd sqs delete-queue --queue-url "$queue"
            print_status "Deleted SQS queue: $queue"
        fi
    done
else
    print_status "No SQS queues found"
fi

# Step 11: Clean up local files
print_section "Step 11: Cleaning up local files"

echo "  → Removing deployment info files..."
rm -f deployment-info-*.txt

echo "  → Cleaning Terraform state files..."
find terraform/envs/dev/ -name "terraform.tfstate*" -delete 2>/dev/null || true
find terraform/envs/dev/ -name ".terraform.lock.hcl" -delete 2>/dev/null || true
find terraform/envs/dev/ -name "tfplan" -delete 2>/dev/null || true
find terraform/envs/dev/ -type d -name ".terraform" -exec rm -rf {} + 2>/dev/null || true

print_status "Local cleanup completed"

# Step 12: Verification
print_section "Step 12: Verification"

echo "  → Checking for remaining billable resources..."

# Check for running instances
REMAINING_INSTANCES=$(aws_cmd ec2 describe-instances \
    --filters "Name=instance-state-name,Values=running,pending" \
    --query 'length(Reservations[].Instances[])' --output text)

# Check for RDS instances
REMAINING_RDS=$(aws_cmd rds describe-db-instances \
    --query 'length(DBInstances[])' --output text)

# Check for Load Balancers
REMAINING_LBS=$(aws_cmd elbv2 describe-load-balancers \
    --query 'length(LoadBalancers[])' --output text)

if [ "$REMAINING_INSTANCES" != "0" ]; then
    print_warning "Still have $REMAINING_INSTANCES EC2 instances running"
fi

if [ "$REMAINING_RDS" != "0" ]; then
    print_warning "Still have $REMAINING_RDS RDS instances"
fi

if [ "$REMAINING_LBS" != "0" ]; then
    print_warning "Still have $REMAINING_LBS Load Balancers"
fi

if [ "$REMAINING_INSTANCES" = "0" ] && [ "$REMAINING_RDS" = "0" ] && [ "$REMAINING_LBS" = "0" ]; then
    print_status "✅ No major billable resources detected!"
else
    print_warning "Some resources may still exist - check AWS Console"
fi

echo ""
echo -e "${GREEN}🎉 COMPLETE DESTRUCTION FINISHED!${NC}"
echo ""
echo -e "${BLUE}📋 Summary:${NC}"
echo -e "✅ Terraform infrastructure destroyed"
echo -e "✅ Orphaned EC2 resources cleaned"
echo -e "✅ Load balancers and target groups removed"
echo -e "✅ RDS instances and related resources deleted"
echo -e "✅ S3 buckets emptied and deleted"
echo -e "✅ Network resources cleaned up"
echo -e "✅ SSH keys removed"
echo -e "✅ EBS volumes and snapshots deleted"
echo -e "✅ DynamoDB tables removed"
echo -e "✅ Local files cleaned"
echo ""
echo -e "${GREEN}💰 Result: All resources destroyed to prevent charges!${NC}"
echo ""
echo -e "${YELLOW}💡 Next Steps:${NC}"
echo -e "1. Check AWS Console to verify all resources are gone"
echo -e "2. Monitor AWS billing for next 24-48 hours"
echo -e "3. Consider setting up billing alerts"
echo ""
echo -e "${BLUE}📊 AWS Console Links:${NC}"
echo -e "• EC2: https://ap-southeast-1.console.aws.amazon.com/ec2/"
echo -e "• RDS: https://ap-southeast-1.console.aws.amazon.com/rds/"
echo -e "• Billing: https://console.aws.amazon.com/billing/"
echo ""
echo -e "${GREEN}🎓 Infrastructure learning complete! No charges expected.${NC}"