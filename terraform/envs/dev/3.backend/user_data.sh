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
