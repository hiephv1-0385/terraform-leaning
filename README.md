# 🚀 Flash Sale E-commerce Infrastructure - FREE TIER

AWS Infrastructure for flash sale e-commerce system with Terraform - **100% FREE TIER** optimized for learning.

## 🎯 Key Features (FREE TIER)

- **Auto-scaling** for sudden traffic spikes (limited to 2 instances for free tier)
- **Application Load Balancer** for intelligent traffic distribution  
- **MySQL Single-AZ** database (FREE: db.t3.micro)
- **S3 Storage** for static assets (FREE: 5GB)
- **VPC Security** with Security Groups
- **Cost-Optimized** - $0.00/month within free tier limits

## ⚡ Quick Start (2 Commands Only)

### Step 1: Setup AWS Credentials
```bash
aws configure
```
- **Access Key ID**: Get from AWS Console → Your Account → Security Credentials
- **Secret Access Key**: Get from AWS Console
- **Region**: **ap-southeast-1** (LOCKED for free tier)

### Step 2: Deploy Infrastructure (DEV Only)
```bash
./deploy.sh dev
```

### Step 3: Destroy Infrastructure (IMPORTANT!)
```bash
./destroy.sh dev
```

## 📋 Main Scripts

| Script | Description | Usage | Cost |
|--------|-------------|-------|------|
| `deploy.sh` | Deploy complete infrastructure | `./deploy.sh dev [validate\|apply\|plan] [module]` | **$0.00** |
| `destroy.sh` | Destroy ALL resources completely | `./destroy.sh dev` | **$0.00** |

### 🔧 **deploy.sh Usage**

```bash
# Deploy all modules
./deploy.sh dev apply

# Deploy specific module
./deploy.sh dev apply 1.general
./deploy.sh dev apply 2.frontend  
./deploy.sh dev apply 3.backend

# Validate configuration
./deploy.sh dev validate

# Plan changes (dry-run)
./deploy.sh dev plan

# Show outputs
./deploy.sh dev output
```

### 🗑️ **destroy.sh Usage**

```bash
# Destroy all resources (IMPORTANT for cleanup)
./destroy.sh dev

# The script will:
# 1. Destroy in reverse order (3.backend → 2.frontend → 1.general)
# 2. Clean up S3 state bucket
# 3. Remove local terraform files
# 4. Verify complete cleanup
```

## 🏗️ Architecture (FREE TIER)

```
Internet → ALB → ASG (1-2 × t2.micro) → RDS (db.t3.micro Single-AZ)
            ↓
        S3 Storage (5GB FREE)

❌ DISABLED FOR FREE TIER:
- ElastiCache Redis (costs money)
- CloudFront CDN (costs money) 
- Multi-AZ RDS (costs money)
- HTTPS/SSL (certs may cost money)
```

## 📁 Project Structure

```
terraform-learning/
├── 🚀 deploy.sh               # Main deployment script
├── 🗑️ destroy.sh              # Complete cleanup script
├── � validate-free-tier.sh   # FREE TIER compliance validator (optional)
├── terraform/envs/
│   ├── dev/ (FREE TIER ONLY)
│   │   ├── 1.general/          # VPC, RDS (Single-AZ), Security Groups  
│   │   ├── 2.frontend/         # S3 Storage (CloudFront DISABLED)
│   │   ├── 3.backend/          # ALB, ASG (t2.micro only), IAM
│   │   ├── _variables.tf       # Environment variables
│   │   └── terraform.dev.tfvars # FREE TIER configuration
│   ├── stg/ (Learning reference only)
│   └── prod/ (Learning reference only)
```

## 💰 FREE TIER Cost Breakdown

| Service | Configuration | Monthly Cost |
|---------|---------------|--------------|
| **EC2** | 1-2 × t2.micro instances | **$0.00** (750h free) |
| **RDS** | db.t3.micro Single-AZ | **$0.00** (750h free) |
| **ALB** | Application Load Balancer | **$0.00** (limited free) |
| **S3** | Storage + Requests | **$0.00** (5GB + 20k requests free) |
| **EBS** | 8-16GB gp2 volumes | **$0.00** (30GB free) |
| **VPC** | Subnets, IGW, Route Tables | **$0.00** (always free) |
| | **TOTAL ESTIMATED COST** | **$0.00/month** |

## 🚀 Detailed Usage

### ⚡ **Complete Deployment Workflow**

```bash
# 1. Configure AWS credentials (one time setup)
aws configure
# Region: ap-southeast-1 (REQUIRED for free tier)

# 2. Deploy complete infrastructure (all modules)
./deploy.sh dev apply

# 3. Or deploy individual modules for learning:
./deploy.sh dev apply 1.general   # Deploy VPC, RDS first
./deploy.sh dev apply 2.frontend  # Deploy S3 storage
./deploy.sh dev apply 3.backend   # Deploy ALB, EC2 instances

# 4. Test your deployment
curl http://YOUR_ALB_DNS_NAME/

# 5. Clean up when done learning (IMPORTANT!)
./destroy.sh dev
```

### 🔧 **Advanced Commands**

```bash
# Validate configuration before deployment
./deploy.sh dev validate

# Plan changes without applying
./deploy.sh dev plan

# Check FREE TIER compliance (optional)
./validate-free-tier.sh

# Deploy specific module only
./deploy.sh dev apply 1.general

# Get deployment outputs
./deploy.sh dev output
```

## 🔒 FREE TIER Safety Features

### ✅ **Built-in Protections**

1. **Environment Lock**: Only DEV environment allowed
2. **Region Lock**: Only `ap-southeast-1` permitted  
3. **Instance Type Lock**: Only `t2.micro` allowed
4. **Service Disable**: ElastiCache & CloudFront disabled
5. **Auto Validation**: Pre-deployment compliance check
6. **Complete Cleanup**: Thorough resource destruction

### ⚠️ **Important Safety Rules**

- **NEVER** deploy staging or production environments
- **ALWAYS** run `./destroy.sh dev` when done learning
- **MONITOR** AWS Billing Dashboard daily
- **VERIFY** all resources are deleted after destroy

## 🎓 Learning Objectives

After completing this project, you will understand:

1. **Terraform Fundamentals**: State management, modules, variables, outputs
2. **AWS VPC**: Subnets, route tables, internet gateways
3. **AWS RDS**: MySQL configuration, security groups, single-AZ setup
4. **AWS EC2**: Auto Scaling Groups, Launch Templates, instance types
5. **AWS ALB**: Target groups, health checks, listeners
6. **AWS S3**: Bucket configuration, static website hosting
7. **Infrastructure as Code**: Reproducible, version-controlled deployments
8. **Cost Optimization**: FREE TIER best practices and limitations

## 🛠️ Manual Learning Steps (Optional)

### Prerequisites

1. **Install Terraform** (>= 1.5.0)
   ```bash
   # macOS
   brew install terraform
   
   # Ubuntu/Debian  
   sudo apt-get update && sudo apt-get install terraform
   ```

2. **Configure AWS CLI** (FREE TIER)
   ```bash
   aws configure
   # Access Key: Your AWS access key
   # Secret Key: Your AWS secret key  
   # Region: ap-southeast-1 (REQUIRED)
   # Output: json
   ```

### Step-by-Step Learning

1. **Understand the Configuration**
   ```bash
   # Review FREE TIER settings
   cat terraform/envs/dev/terraform.dev.tfvars
   
   # Check validation rules (optional)
   ./validate-free-tier.sh
   ```

2. **Deploy Individual Services** (Learning Path)
   ```bash
   # Deploy VPC and Database layer first
   ./deploy.sh dev apply 1.general
   
   # Deploy Storage layer  
   ./deploy.sh dev apply 2.frontend
   
   # Deploy Application layer
   ./deploy.sh dev apply 3.backend
   ```

3. **Test and Monitor**
   ```bash
   # Get ALB DNS name from outputs
   ./deploy.sh dev output
   
   # Test application health
   curl http://YOUR_ALB_DNS/health
   curl http://YOUR_ALB_DNS/
   
   # Monitor resources in AWS Console
   # - EC2 Dashboard: https://ap-southeast-1.console.aws.amazon.com/ec2/
   # - RDS Dashboard: https://ap-southeast-1.console.aws.amazon.com/rds/
   # - S3 Dashboard: https://console.aws.amazon.com/s3/
   ```

4. **Clean Up (CRITICAL)**
   ```bash
   # Always destroy resources when done learning
   ./destroy.sh dev
   ```

## 🌐 Testing Your Deployment

### Get Application URL
```bash
# Get ALB DNS name from terraform outputs
./deploy.sh dev output | grep alb_dns_name

# Or check AWS Console → EC2 → Load Balancers
```

### Test Flash Sale Application
```bash
# Test health endpoint
curl http://YOUR_ALB_DNS/health

# Test main application
curl http://YOUR_ALB_DNS/
# You should see: "Flash Sale Demo - FREE TIER"

# Test in browser
# Open: http://YOUR_ALB_DNS/
```

### Monitor Resources
- **EC2 Instances**: Check Auto Scaling Group created instances
- **RDS Database**: MySQL instance running (single-AZ)
- **Load Balancer**: ALB distributing traffic to EC2s
- **S3 Buckets**: Static assets storage

### Expected Architecture
```
Internet → ALB (YOUR_ALB_DNS) → 1-2 EC2 t2.micro → RDS MySQL
                               ↓
                           S3 Static Assets
```

## 📊 Monitoring & Troubleshooting

### AWS Console Links (ap-southeast-1)
- **EC2 Instances**: https://ap-southeast-1.console.aws.amazon.com/ec2/
- **RDS Databases**: https://ap-southeast-1.console.aws.amazon.com/rds/
- **Load Balancers**: https://ap-southeast-1.console.aws.amazon.com/ec2/home#LoadBalancers
- **S3 Buckets**: https://console.aws.amazon.com/s3/
- **Billing Dashboard**: https://console.aws.amazon.com/billing/

### Common Issues & Solutions

1. **"Bucket already exists"**
   ```bash
   # Bucket names are globally unique, script will auto-generate unique names
   ```

2. **"Instance type not supported"**  
   ```bash
   # Verify t2.micro is available in ap-southeast-1
   aws ec2 describe-instance-type-offerings --location-type availability-zone --filters Name=instance-type,Values=t2.micro --region ap-southeast-1
   ```

3. **"FREE TIER validation failed"**
   ```bash
   # Check configuration compliance
   ./validate-free-tier.sh
   # Or validate before deployment
   ./deploy.sh dev validate
   ```

4. **"Terraform state locked"**
   ```bash
   # Unlock state if necessary (use carefully)
   cd terraform/envs/dev/[service]
   terraform force-unlock LOCK_ID
   ```

## ⚠️ Important Safety Reminders

### 🚫 **NEVER DO THIS:**
- Deploy staging or production environments (costs money)
- Use instance types other than t2.micro
- Enable Multi-AZ RDS (costs money)
- Enable ElastiCache (costs money)  
- Forget to run destroy script when done

### ✅ **ALWAYS DO THIS:**
- Validate configuration before deploy: `./deploy.sh dev validate`
- Monitor AWS Billing Dashboard daily
- Run `./destroy.sh dev` when finished learning
- Check AWS Console to verify all resources are deleted
- Set up AWS billing alerts for safety

## 🎯 Success Checklist

### ✅ Before Deployment:
- [ ] AWS CLI configured with credentials
- [ ] Region set to `ap-southeast-1`
- [ ] Terraform installed (>= 1.5.0)
- [ ] Validation passed: `./deploy.sh dev validate`

### ✅ After Deployment:
- [ ] All modules deployed successfully
- [ ] EC2 instances running (check AWS Console)
- [ ] ALB DNS accessible: `curl http://YOUR_ALB_DNS/health`
- [ ] Application responds: "Flash Sale Demo" page loads
- [ ] RDS database created and accessible

### ✅ Before Leaving:
- [ ] Run cleanup: `./destroy.sh dev`
- [ ] Verify all resources deleted in AWS Console
- [ ] Check AWS Billing for $0.00 charges
- [ ] S3 state bucket removed

## 📚 What You'll Learn

### Infrastructure Concepts:
- AWS VPC networking and subnets
- Auto Scaling Groups for high availability  
- Application Load Balancer for traffic distribution
- RDS database configuration and security
- S3 storage for static assets
- Security Groups for network access control

### Terraform Skills:
- Infrastructure as Code (IaC) principles
- State management and remote backends
- Module structure and organization
- Variable management across environments
- Resource dependencies and ordering
- Output values and cross-module references

### AWS Cost Optimization:
- FREE TIER resource limits and constraints
- Cost-effective architecture patterns
- Resource cleanup and billing monitoring
- Single-AZ vs Multi-AZ trade-offs

---

## 💡 **Final Note**

This project is designed for **learning Terraform and AWS fundamentals** while staying within **100% FREE TIER limits**.

**🎓 Expected Learning Time**: 2-4 hours  
**💰 Expected Cost**: $0.00 (within free tier limits)  
**🔒 Safety Level**: Maximum (multiple protection layers)

### 📚 Additional Resources:
- **Terraform Documentation**: https://registry.terraform.io/providers/hashicorp/aws/latest/docs
- **AWS FREE TIER**: https://aws.amazon.com/free/
- **AWS Well-Architected**: https://aws.amazon.com/architecture/well-architected/

### 🔗 Quick Links:
- **AWS Billing Dashboard**: https://console.aws.amazon.com/billing/
- **FREE TIER Usage**: https://console.aws.amazon.com/billing/home#/freetier
- **EC2 Console (ap-southeast-1)**: https://ap-southeast-1.console.aws.amazon.com/ec2/

**Happy Learning! �**

## 🤝 Contributing

1. Follow Sun Asterisk Terraform coding conventions
2. Test changes in development environment first
3. Update documentation for any infrastructure changes
4. Use proper commit messages and pull requests

## 📞 Support

For infrastructure support and questions:
- Create an issue in this repository
- Contact the DevOps team
- Reference Sun Asterisk infrastructure documentation

---

**Built with ❤️ following Sun Asterisk standards**
Đề bài 6: Sàn Thương mại Điện tử chuyên về Flash Sale
