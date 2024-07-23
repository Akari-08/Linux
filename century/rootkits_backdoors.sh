#!/bin/bash
source common.sh
# Check if the script is run as root
if [ "$EUID" -ne 0 ]; then
    echo "Please run as root"
    exit 1
fi

# Create directory for scan results
scan_results_dir="$SCRIPT_DIR/scan_results"
mkdir -p "$scan_results_dir"

# Function to update system and install necessary tools
prepare_system() {
    echo "Updating system and installing necessary tools..."
    apt update
    apt upgrade
    apt install -y rkhunter chkrootkit lynis clamav clamav-daemon
    freshclam
}

# Function to prompt for yes/no
prompt_yes_no() {
    # Use a default message if no argument is passed
    local prompt_message="${1:-Do you want to proceed? [Y/n]: }"
    read -p "$prompt_message" response
    if [[ "$response" =~ ^([nN][oO]|[nN])$ ]]; then
        return 1  # No
    else
        return 0  # Yes
    fi
}


# Function to check for rootkits using rkhunter
check_rootkit_rkhunter() {
    echo "Do you want to check for rootkits using rkhunter?"
    prompt_yes_no
    if [ $? -eq 0 ]; then
        echo "Checking for rootkits using rkhunter..."
        rkhunter --check > "$scan_results_dir/rkhunter_scan.txt"
        if [ $? -ne 0 ]; then
            echo "Warning: Possible rootkit detected by rkhunter"
        fi
    fi
}

# Function to check for rootkits using chkrootkit
check_rootkit_chkrootkit() {
    echo "Do you want to check for rootkits using chkrootkit?"
    prompt_yes_no
    if [ $? -eq 0 ]; then
        echo "Checking for rootkits using chkrootkit..."
        chkrootkit > "$scan_results_dir/chkrootkit_scan.txt"
        if [ $? -ne 0 ]; then
            echo "Warning: Possible rootkit detected by chkrootkit"
        fi
    fi
}

# Function to check for suspicious processes
check_suspicious_processes() {
    echo "Do you want to check for suspicious processes?"
    prompt_yes_no
    if [ $? -eq 0 ]; then
        echo "Checking for suspicious processes..."
        ps aux --sort=-%cpu,%mem | awk '$3 > 80 || $4 > 80 {print $0}' > "$scan_results_dir/suspicious_processes.txt"
    fi
}

# Function to check for hidden files
check_hidden_files() {
    echo "Do you want to check for hidden files?"
    prompt_yes_no
    if [ $? -eq 0 ]; then
        echo "Checking for hidden files..."
        find / -type f -name ".*" -print > "$scan_results_dir/hidden_files.txt"
    fi
}

# Function to check for backdoor ports
check_backdoor_ports() {
    echo "Do you want to check for backdoor ports?"
    prompt_yes_no
    if [ $? -eq 0 ]; then
        echo "Checking for backdoor ports..."
        netstat -tulpn | awk '$4 ~ /:22|:23|:4444/ {print $0}' > "$scan_results_dir/backdoor_ports.txt"
    fi
}

# Function to check for suspicious cron jobs
check_suspicious_cron_jobs() {
    echo "Do you want to check for suspicious cron jobs?"
    prompt_yes_no
    if [ $? -eq 0 ]; then
        echo "Checking for suspicious cron jobs..."
        grep -v '^#' /etc/crontab /etc/cron.d/* /var/spool/cron/crontabs/* 2>/dev/null > "$scan_results_dir/suspicious_cron_jobs.txt"
    fi
}

# Function to perform a system audit using Lynis
perform_system_audit() {
    echo "Do you want to perform a system audit using Lynis?"
    prompt_yes_no
    if [ $? -eq 0 ]; then
        echo "Performing system audit using Lynis..."
        lynis audit system > "$scan_results_dir/lynis_audit.txt"
    fi
}

# Function to scan for malware using ClamAV
scan_for_malware() {
    echo "Do you want to scan for malware using ClamAV?"
    prompt_yes_no
    if [ $? -eq 0 ]; then
        echo "Scanning for malware using ClamAV..."
        clamscan -r --bell -i / > "$scan_results_dir/clamav_scan.txt"
    fi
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

echo "Scan complete. Results saved in '$scan_results_dir' directory."

