#!/bin/bash
yum update -y

# Install required packages
yum install -y amazon-cloudwatch-agent
yum install -y docker
yum install -y git

# Start Docker
systemctl start docker
systemctl enable docker
usermod -a -G docker ec2-user

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Install Node.js (for a Node.js application)
curl -fsSL https://rpm.nodesource.com/setup_18.x | bash -
yum install -y nodejs

# Create application directory
mkdir -p /opt/flashsale-app
cd /opt/flashsale-app

# Create environment file with infrastructure endpoints
cat << EOF > /opt/flashsale-app/.env
PROJECT=${project}
ENVIRONMENT=${env}
DB_HOST=${rds_endpoint}
DB_NAME=${rds_db_name}
DB_USER=admin
DB_PASSWORD=changeme123!
REDIS_HOST=${redis_endpoint}
REDIS_PORT=6379
S3_PRODUCT_IMAGES_BUCKET=${product_images_bucket}
S3_STATIC_ASSETS_BUCKET=${static_assets_bucket}
CDN_DOMAIN=${cdn_domain}
AWS_REGION=ap-northeast-1
NODE_ENV=production
PORT=80
EOF

# Create a simple health check endpoint
cat << 'EOF' > /opt/flashsale-app/health.js
const http = require('http');

const server = http.createServer((req, res) => {
  if (req.url === '/health') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ 
      status: 'healthy', 
      timestamp: new Date().toISOString(),
      environment: process.env.ENVIRONMENT || 'unknown'
    }));
  } else {
    res.writeHead(200, { 'Content-Type': 'text/html' });
    res.end(`
      <html>
        <head><title>Flash Sale E-commerce</title></head>
        <body>
          <h1>Flash Sale E-commerce Platform</h1>
          <p>Environment: ${process.env.ENVIRONMENT || 'unknown'}</p>
          <p>Server is running successfully!</p>
          <p>Database: ${process.env.DB_HOST || 'not configured'}</p>
          <p>Redis: ${process.env.REDIS_HOST || 'not configured'}</p>
          <p>CDN: ${process.env.CDN_DOMAIN || 'not configured'}</p>
        </body>
      </html>
    `);
  }
});

const port = process.env.PORT || 80;
server.listen(port, () => {
  console.log(`Flash Sale server running on port ${port}`);
});
EOF

# Create package.json
cat << 'EOF' > /opt/flashsale-app/package.json
{
  "name": "flashsale-ecommerce",
  "version": "1.0.0",
  "description": "Flash Sale E-commerce Platform",
  "main": "health.js",
  "scripts": {
    "start": "node health.js"
  },
  "dependencies": {}
}
EOF

# Create systemd service
cat << 'EOF' > /etc/systemd/system/flashsale-app.service
[Unit]
Description=Flash Sale E-commerce Application
After=network.target

[Service]
Type=simple
User=ec2-user
WorkingDirectory=/opt/flashsale-app
ExecStart=/usr/bin/node health.js
Restart=always
RestartSec=3
Environment=NODE_ENV=production

[Install]
WantedBy=multi-user.target
EOF

# Set permissions
chown -R ec2-user:ec2-user /opt/flashsale-app

# Start the application
systemctl daemon-reload
systemctl enable flashsale-app
systemctl start flashsale-app

# Configure CloudWatch agent
cat << EOF > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
{
  "agent": {
    "metrics_collection_interval": 60,
    "run_as_user": "cwagent"
  },
  "metrics": {
    "namespace": "FlashSale/${env}",
    "metrics_collected": {
      "cpu": {
        "measurement": ["cpu_usage_idle", "cpu_usage_iowait", "cpu_usage_user", "cpu_usage_system"],
        "metrics_collection_interval": 60
      },
      "disk": {
        "measurement": ["used_percent"],
        "metrics_collection_interval": 60,
        "resources": ["*"]
      },
      "mem": {
        "measurement": ["mem_used_percent"],
        "metrics_collection_interval": 60
      }
    }
  },
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/messages",
            "log_group_name": "/aws/ec2/${project}-${env}",
            "log_stream_name": "{instance_id}/system",
            "timezone": "UTC"
          }
        ]
      }
    }
  }
}
EOF

# Start CloudWatch agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \
  -s

echo "Flash Sale application setup completed successfully!"