#!/bin/bash

# Check if the script is run as root
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root"
  exit 1
fi

# Function to update system and install necessary tools
prepare_system() {
  echo "Updating system and installing necessary tools..."
  apt update
  apt upgrade -y
  apt install -y rkhunter chkrootkit lynis clamav clamav-daemon
  freshclam
}

# Function to check for rootkits using rkhunter
check_rootkit_rkhunter() {
  echo "Checking for rootkits using rkhunter..."
  rkhunter --check
  if [ $? -ne 0 ]; then
    echo "Warning: Possible rootkit detected by rkhunter"
  fi
}

# Function to check for rootkits using chkrootkit
check_rootkit_chkrootkit() {
  echo "Checking for rootkits using chkrootkit..."
  chkrootkit
  if [ $? -ne 0 ]; then
    echo "Warning: Possible rootkit detected by chkrootkit"
  fi
}

# Function to check for suspicious processes
check_suspicious_processes() {
  echo "Checking for suspicious processes..."
  local suspicious_processes=$(ps aux --sort=-%cpu,%mem | awk '$3 > 80 || $4 > 80 {print $0}')

  if [ -n "$suspicious_processes" ]; then
    echo "Warning: Suspicious processes detected:"
    echo "$suspicious_processes"
  fi
}

# Function to check for hidden files
check_hidden_files() {
  echo "Checking for hidden files..."
  local hidden_files=$(find / -type f -name ".*" -print)

  if [ -n "$hidden_files" ]; then
    echo "Warning: Hidden files found:"
    echo "$hidden_files"
  fi
}

# Function to check for backdoor ports
check_backdoor_ports() {
  echo "Checking for backdoor ports..."
  local backdoor_ports=$(netstat -tulpn | awk '$4 ~ /:22|:23|:4444/ {print $0}')

  if [ -n "$backdoor_ports" ]; then
    echo "Warning: Potential backdoor ports detected:"
    echo "$backdoor_ports"
  fi
}

# Function to check for suspicious cron jobs
check_suspicious_cron_jobs() {
  echo "Checking for suspicious cron jobs..."
  local suspicious_cron_jobs=$(grep -v '^#' /etc/crontab /etc/cron.d/* /var/spool/cron/crontabs/* 2>/dev/null)

  if [ -n "$suspicious_cron_jobs" ]; then
    echo "Warning: Suspicious cron jobs detected:"
    echo "$suspicious_cron_jobs"
  fi
}

# Function to perform a system audit using Lynis
perform_system_audit() {
  echo "Performing system audit using Lynis..."
  lynis audit system
}

# Function to scan for malware using ClamAV
scan_for_malware() {
  echo "Scanning for malware using ClamAV..."
  clamscan -r --bell -i /
}

# Main script execution
prepare_system
check_rootkit_rkhunter
check_rootkit_chkrootkit
check_suspicious_processes
check_hidden_files
check_backdoor_ports
check_suspicious_cron_jobs
perform_system_audit
scan_for_malware

echo "Scan complete"
