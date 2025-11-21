# Powerplay

## Project Overview
This repository documents the end-to-end setup, automation, and monitoring of a Linux-based infrastructure on AWS. It serves as a comprehensive demonstration of core DevOps competencies, including system administration, Bash scripting, task scheduling with Cron, and cloud-native observability integration via AWS CloudWatch.

## Prerequisites
* **AWS Account:** Free Tier eligible.
* **IAM User:** Created with programmatic access keys (Access ID & Secret Key).
* **IAM Permissions:** User policy must include `CloudWatchLogsFullAccess`.
* **Instance Type:** t2.micro (Ubuntu 24.04 LTS).
* **Tools:** AWS CLI installed on the instance.

> **Note:** Please execute the commands in each section **sequentially (one by one)**. Some commands, such as switching users (`sudo su`), change the shell context and may interrupt execution if pasted as a block. 

**Additionally, complex configurations are documented as manual steps with comments to ensure the logic is transparent and easy to understand for anyone reproducing the environment.**




---

## Part 1: Environment Setup

### 1. Instance & User Configuration
* **Launched:** Ubuntu t2.micro instance.
* **User Created:** `devops_intern` with home directory `/home/devops_intern`.
* **Privileges:** Granted `sudo` access via `sudo visudo` to allow administrative commands without a password.
* **Hostname:** Configured as `kumar-devops`.

### 2. Commands to Reproduce
```bash
# Create user
sudo adduser devops_intern 

# Run this command to open the configuration file (Manual step):
sudo visudo 
devops_intern ALL=(ALL) NOPASSWD:ALL #add this exact line at the bottom of the configuration file

(Save and Exit: Ctrl+X, then Y, then Enter) #To exit the configuration file.

#To switch user from default to devops_intern
sudo su - devops_intern

# Change Hostname,to check whether it is changed or not type hostname after exec.
sudo hostnamectl set-hostname kumar-devops

```


---

## Part 2: Web Service Setup

### 1. Setup Steps (Explanation)
* **Web Server:** Installed Nginx to serve the application.
* **Dynamic Page:** Created a script to generate `/var/www/html/index.html`.
* **AWS Metadata:** Used **IMDSv2** (Instance Metadata Service Version 2) to securely fetch the Instance ID using a session token.

### 2. Commands to Reproduce
```bash
# 1. Install Nginx
sudo apt update
sudo apt install nginx -y

# 2. Generate the HTML page with dynamic data

# A. Fetch IMDSv2 Session Token (Required for secure metadata access)
TOKEN=$(curl -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

# B. Use the Token to fetch the Instance ID
INSTANCE_ID=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" -s http://169.254.169.254/latest/meta-data/instance-id)

# C. Get System Uptime in a human-readable format (e.g., "up 2 hours")
UPTIME=$(uptime -p)

# D. Create the HTML file 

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

```


---

## Part 3: Monitoring Script

### 1. Setup Steps (Explanation)
* **Script Logic:** Wrote a Bash script (`system_report.sh`) that calculates CPU usage, Memory percentages, and captures the top 3 processes.

* **Automation Strategy:**
    * Used `cat <<EOF` to create the script programmatically. This ensures the file is created with the exact correct code on any server without needing to open a text editor manually.
    * Configured a Cron job to execute this script every 5 minutes.

* **Logging:** Output is appended to `/var/log/system_report.log` with timestamps.


### 2. Commands to Reproduce
```bash
# 1. Install 'bc' (Required for floating-point math calculations in the script)

sudo apt install bc -y


# 2. Create the monitoring script
# (Using Here-Doc to write the file automatically)

sudo bash -c "cat > /usr/local/bin/system_report.sh" <<'EOF'
#!/bin/bash
LOG_FILE="/var/log/system_report.log"
CURRENT_DATE=$(date "+%Y-%m-%d %H:%M:%S")
UPTIME_INFO=$(uptime -p)

# CPU Usage Calculation
CPU_IDLE=$(top -bn1 | grep "Cpu(s)" | awk -F',' '{print $4}' | awk '{print $1}')
CPU_USAGE=$(echo "100 - $CPU_IDLE" | bc)

# Memory Usage Calculation
MEM_TOTAL=$(free -m | grep Mem | awk '{print $2}')
MEM_USED=$(free -m | grep Mem | awk '{print $3}')
MEM_PERCENT=$(awk "BEGIN {printf \"%.2f\", ($MEM_USED/$MEM_TOTAL)*100}")

# Disk and Process Monitoring
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}')
TOP_PROCESSES=$(ps -eo pid,comm,%cpu --sort=-%cpu | head -n 4 | tail -n 3 | awk '{print $2 " (" $3 "%)"}' | tr '\n' ', ')

# Write Header if file is new
if [ ! -f "$LOG_FILE" ]; then
    echo "Date | Uptime | CPU% | Mem% | Disk% | Top Processes" >> $LOG_FILE
fi

# Append Data
echo "$CURRENT_DATE | $UPTIME_INFO | $CPU_USAGE% | $MEM_PERCENT% | $DISK_USAGE | $TOP_PROCESSES" >> $LOG_FILE
EOF


# 3. Make the script executable
sudo chmod +x /usr/local/bin/system_report.sh # +x is a special flag adds the eXecutable permissions

# 4. Set up Cron Job (Manual Step)
sudo crontab -e

# --- INSIDE THE FILE: Scroll to the bottom and add this exact line:
#*/5 * * * * /usr/local/bin/system_report.sh

# (Save and Exit: Ctrl+X, then Y, then Enter)

```
---

## Part 4: AWS Integration

### 1. Setup Steps (Explanation)
* **CloudWatch Resources:** Created a Log Group (`/devops/intern-metrics`) and Log Stream (`system_report_stream`).

* **Payload Formatting:** Implemented a Python one-liner to convert the multi-line log file into a valid JSON object, preventing AWS CLI parsing errors.

* **Log Push:** Uploaded the formatted JSON payload securely using `aws logs put-log-events`.

### 2. Commands to Reproduce
```bash
# 1. Install AWS CLI (Official v2 Installation)
# Note: The standard 'apt' package is often outdated, so I used the official installer.

sudo apt install unzip -y

curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"

unzip awscliv2.zip

sudo ./aws/install


# 2. Configure AWS CLI (Requires IAM Access Key ID & Secret Key)
aws configure

# 3. Create CloudWatch Log Group and Stream
aws logs create-log-group --log-group-name /devops/intern-metrics #log-group

aws logs create-log-stream --log-group-name /devops/intern-metrics --log-stream-name system_report_stream #log-stream


# 4. Format Log Data to JSON

# (Converts log content to JSON to handle newlines and special characters correctly)
python3 -c 'import json, time; content=open("/var/log/system_report.log").read(); payload=[{"timestamp": int(time.time()*1000), "message": content}]; print(json.dumps(payload))' > payload.json


# 5. Push to CloudWatch
aws logs put-log-events --log-group-name /devops/intern-metrics --log-stream-name system_report_stream --log-events file://payload.json

```