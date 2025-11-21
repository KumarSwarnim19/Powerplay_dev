#!/bin/bash

echo "Starting Web Service Deployment..."

# Install Nginx
echo "Installing Nginx..."
sudo apt update -q
sudo apt install nginx -y

# Fetch Data (Using IMDSv2 for Security)
echo "Fetching Instance Metadata..."
TOKEN=$(curl -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

INSTANCE_ID=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" -s http://169.254.169.254/latest/meta-data/instance-id)

UPTIME=$(uptime -p)

# Generating the HTML Page
echo "Generating HTML content..."
sudo bash -c "cat > /var/www/html/index.html" <<EOF
<!DOCTYPE html>
<html>
<head><title>DevOps Intern Task</title></head>
<body>
    <h1>Part 2: Web Service Setup</h1>
    <p><strong>Name:</strong> Kumar Swarnim</p>
    <p><strong>Instance ID:</strong> $INSTANCE_ID</p>
    <p><strong>Server Uptime:</strong> $UPTIME</p>
</body>
</html>
EOF
