#!/bin/bash

LOG_FILE="/var/log/system_report.log"

# Get Date and Time
CURRENT_DATE=$(date "+%Y-%m-%d %H:%M:%S")

# Get Uptime
UPTIME_INFO=$(uptime -p)

# Get CPU Usage
CPU_IDLE=$(top -bn1 | grep "Cpu(s)" | awk -F',' '{print $4}' | awk '{print $1}')
CPU_USAGE=$(echo "100 - $CPU_IDLE" | bc)

# Get Memory Usage 
MEM_TOTAL=$(free -m | grep Mem | awk '{print $2}')
MEM_USED=$(free -m | grep Mem | awk '{print $3}')
MEM_PERCENT=$(awk "BEGIN {printf \"%.2f\", ($MEM_USED/$MEM_TOTAL)*100}")

# Get Disk Usage 
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}')

# Get Top 3 Processes
TOP_PROCESSES=$(ps -eo pid,comm,%cpu --sort=-%cpu | head -n 4 | tail -n 3 | awk '{print $2 " (" $3 "%)"}' | tr '\n' ', ')

if [ ! -f "$LOG_FILE" ]; then
    echo "Date | Uptime | CPU% | Mem% | Disk% | Top Processes" >> $LOG_FILE
fi

echo "$CURRENT_DATE | $UPTIME_INFO | $CPU_USAGE% | $MEM_PERCENT% | $DISK_USAGE | $TOP_PROCESSES" >> $LOG_FILE