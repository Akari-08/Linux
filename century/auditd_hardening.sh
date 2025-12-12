#!/bin/bash

# auditd_hardening.sh - CIS Benchmark 4.1 - Configure System Accounting (auditd)
# Purpose: Configure auditd for comprehensive system auditing
# CIS Benchmarks: 4.1.1 through 4.1.17

source "$SCRIPT_DIR/common.sh"
YN_prompt() {
    local prompt_msg="$1"
    local default="$2"
    local answer

    while true; do
        if [ -n "$default" ]; then
            read -rp "$prompt_msg [Y/n]: " answer
            answer="${answer:-$default}"
        else
            read -rp "$prompt_msg [y/n]: " answer
        fi

        case "$answer" in
            [Yy]|[Yy][Ee][Ss])
                return 0  # yes
                ;;
            [Nn]|[Nn][Oo])
                return 1  # no
                ;;
            *)
                echo "Please enter y or n."
                ;;
        esac
    done
}

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

require_root() {
    if [ "$(id -u)" -ne 0 ]; then
        echo -e "[ERROR] This action requires root privileges. Please run with sudo."
        exit 1
    fi
}

# Check if running as root
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        AUDITD HARDENING - CIS BENCHMARK 4.1${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Logging setup
LOG_FILE="${SCRIPT_DIR}/logging/auditd_hardening_$(date +%Y%m%d_%H%M%S).log"
mkdir -p "${SCRIPT_DIR}/logging"

log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log_message "Starting auditd hardening process..."

# Function to check if auditd is installed
check_auditd_installed() {
    if ! command_exists auditd; then
        log_message "${YELLOW}auditd is not installed. Installing...${RESET}"
        apt update
        apt install -y auditd audispd-plugins
        log_message "${GREEN}auditd installed successfully.${RESET}"
    else
        log_message "${GREEN}auditd is already installed.${RESET}"
    fi
}

# Function to enable and start auditd
enable_auditd() {
    log_message "Enabling and starting auditd service..."
    systemctl --now enable auditd 2>&1 | tee -a "$LOG_FILE"
    systemctl start auditd 2>&1 | tee -a "$LOG_FILE"
    log_message "${GREEN}auditd service enabled and started.${RESET}"
}

# Function to backup audit rules
backup_audit_rules() {
    if [ -f /etc/audit/rules.d/audit.rules ]; then
        backup_file "/etc/audit/rules.d/audit.rules" "Before auditd hardening"
    fi
    if [ -f /etc/audit/auditd.conf ]; then
        backup_file "/etc/audit/auditd.conf" "Before auditd configuration"
    fi
}

# Function to configure auditd.conf - CIS 4.1.2
configure_auditd_conf() {
    log_message "Configuring auditd.conf..."
    
    AUDITD_CONF="/etc/audit/auditd.conf"
    
    # CIS 4.1.2.1 - Ensure audit log storage size is configured
    sed -i 's/^max_log_file =.*/max_log_file = 100/' "$AUDITD_CONF"
    
    # CIS 4.1.2.2 - Ensure audit logs are not automatically deleted
    sed -i 's/^max_log_file_action =.*/max_log_file_action = keep_logs/' "$AUDITD_CONF"
    
    # CIS 4.1.2.3 - Ensure system is disabled when audit logs are full
    sed -i 's/^space_left_action =.*/space_left_action = email/' "$AUDITD_CONF"
    sed -i 's/^action_mail_acct =.*/action_mail_acct = root/' "$AUDITD_CONF"
    sed -i 's/^admin_space_left_action =.*/admin_space_left_action = halt/' "$AUDITD_CONF"
    
    log_message "${GREEN}auditd.conf configured successfully.${RESET}"
}

# Function to add CIS benchmark audit rules
add_audit_rules() {
    log_message "Adding CIS benchmark audit rules..."
    
    RULES_FILE="/etc/audit/rules.d/cis-hardening.rules"
    
    cat > "$RULES_FILE" << 'EOF'
# CIS Ubuntu Linux 22.04 LTS Benchmark v1.0.0
# System Audit Rules

# Remove any existing rules
-D

# Buffer Size - increase to handle the load
-b 8192

# Failure Mode - 2 = panic (system becomes unusable if audit fails)
-f 2

# CIS 4.1.3 - Ensure changes to system administration scope (sudoers) is collected
-w /etc/sudoers -p wa -k scope
-w /etc/sudoers.d/ -p wa -k scope

# CIS 4.1.4 - Ensure login and logout events are collected
-w /var/log/faillog -p wa -k logins
-w /var/log/lastlog -p wa -k logins
-w /var/log/tallylog -p wa -k logins

# CIS 4.1.5 - Ensure session initiation information is collected
-w /var/run/utmp -p wa -k session
-w /var/log/wtmp -p wa -k session
-w /var/log/btmp -p wa -k session

# CIS 4.1.6 - Ensure events that modify date and time information are collected
-a always,exit -F arch=b64 -S adjtimex -S settimeofday -k time-change
-a always,exit -F arch=b32 -S adjtimex -S settimeofday -S stime -k time-change
-a always,exit -F arch=b64 -S clock_settime -k time-change
-a always,exit -F arch=b32 -S clock_settime -k time-change
-w /etc/localtime -p wa -k time-change

# CIS 4.1.7 - Ensure events that modify user/group information are collected
-w /etc/group -p wa -k identity
-w /etc/passwd -p wa -k identity
-w /etc/gshadow -p wa -k identity
-w /etc/shadow -p wa -k identity
-w /etc/security/opasswd -p wa -k identity

# CIS 4.1.8 - Ensure events that modify the system's network environment are collected
-a always,exit -F arch=b64 -S sethostname -S setdomainname -k system-locale
-a always,exit -F arch=b32 -S sethostname -S setdomainname -k system-locale
-w /etc/issue -p wa -k system-locale
-w /etc/issue.net -p wa -k system-locale
-w /etc/hosts -p wa -k system-locale
-w /etc/network -p wa -k system-locale
-w /etc/netplan/ -p wa -k system-locale

# CIS 4.1.9 - Ensure events that modify the system's Mandatory Access Controls are collected
-w /etc/apparmor/ -p wa -k MAC-policy
-w /etc/apparmor.d/ -p wa -k MAC-policy

# CIS 4.1.10 - Ensure discretionary access control permission modification events are collected
-a always,exit -F arch=b64 -S chmod -S fchmod -S fchmodat -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S chmod -S fchmod -S fchmodat -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b64 -S chown -S fchown -S fchownat -S lchown -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S chown -S fchown -S fchownat -S lchown -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b64 -S setxattr -S lsetxattr -S fsetxattr -S removexattr -S lremovexattr -S fremovexattr -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S setxattr -S lsetxattr -S fsetxattr -S removexattr -S lremovexattr -S fremovexattr -F auid>=1000 -F auid!=4294967295 -k perm_mod

# CIS 4.1.11 - Ensure unsuccessful unauthorized file access attempts are collected
-a always,exit -F arch=b64 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EACCES -F auid>=1000 -F auid!=4294967295 -k access
-a always,exit -F arch=b32 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EACCES -F auid>=1000 -F auid!=4294967295 -k access
-a always,exit -F arch=b64 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EPERM -F auid>=1000 -F auid!=4294967295 -k access
-a always,exit -F arch=b32 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EPERM -F auid>=1000 -F auid!=4294967295 -k access

# CIS 4.1.12 - Ensure use of privileged commands is collected
# This is dynamically generated - finding all SUID/SGID files
EOF

    # Find and add SUID/SGID binaries
    log_message "Adding SUID/SGID binaries to audit rules..."
    find / -xdev \( -perm -4000 -o -perm -2000 \) -type f 2>/dev/null | while read -r file; do
        echo "-a always,exit -F path=$file -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged" >> "$RULES_FILE"
    done

    cat >> "$RULES_FILE" << 'EOF'

# CIS 4.1.13 - Ensure successful file system mounts are collected
-a always,exit -F arch=b64 -S mount -F auid>=1000 -F auid!=4294967295 -k mounts
-a always,exit -F arch=b32 -S mount -F auid>=1000 -F auid!=4294967295 -k mounts

# CIS 4.1.14 - Ensure file deletion events by users are collected
-a always,exit -F arch=b64 -S unlink -S unlinkat -S rename -S renameat -F auid>=1000 -F auid!=4294967295 -k delete
-a always,exit -F arch=b32 -S unlink -S unlinkat -S rename -S renameat -F auid>=1000 -F auid!=4294967295 -k delete

# CIS 4.1.15 - Ensure kernel module loading and unloading is collected
-w /sbin/insmod -p x -k modules
-w /sbin/rmmod -p x -k modules
-w /sbin/modprobe -p x -k modules
-a always,exit -F arch=b64 -S init_module -S delete_module -k modules

# CIS 4.1.16 - Ensure system administrator actions (sudolog) are collected
-w /var/log/sudo.log -p wa -k actions

# CIS 4.1.17 - Make the audit configuration immutable
# This should be the last rule
-e 2
EOF

    log_message "${GREEN}Audit rules added successfully to $RULES_FILE${RESET}"
}

# Function to load audit rules
load_audit_rules() {
    log_message "Loading audit rules..."
    augenrules --load 2>&1 | tee -a "$LOG_FILE"
    
    if [ $? -eq 0 ]; then
        log_message "${GREEN}Audit rules loaded successfully.${RESET}"
    else
        log_message "${RED}Failed to load audit rules.${RESET}"
        return 1
    fi
}

# Function to verify audit rules
verify_audit_rules() {
    log_message "Verifying audit rules..."
    auditctl -l | tee -a "$LOG_FILE"
    
    log_message "${YELLOW}Note: The system will need to be rebooted for the immutable flag to take full effect.${RESET}"
}

# Function to display audit summary
display_summary() {
    log_message ""
    log_message "========================================"
    log_message "AUDITD HARDENING SUMMARY"
    log_message "========================================"
    log_message "✓ auditd installed and enabled"
    log_message "✓ auditd.conf configured (CIS 4.1.2)"
    log_message "✓ Audit rules added (CIS 4.1.3-4.1.17)"
    log_message "✓ Configuration backed up"
    log_message ""
    log_message "Configuration made immutable with -e 2 flag"
    log_message "To modify audit rules after reboot, you must:"
    log_message "  1. Remove -e 2 from rules file"
    log_message "  2. Reboot the system"
    log_message "  3. Make changes"
    log_message "  4. Re-add -e 2 flag"
    log_message ""
    log_message "Log file: $LOG_FILE"
    log_message "========================================"
}

# Main execution
main() {
    check_auditd_installed
    backup_audit_rules
    enable_auditd
    configure_auditd_conf
    add_audit_rules
    load_audit_rules
    verify_audit_rules
    display_summary
    
    log_message "${GREEN}Auditd hardening completed successfully!${RESET}"
    
    if YN_prompt "Restart auditd service now?" y; then
        systemctl restart auditd
        log_message "${GREEN}auditd service restarted.${RESET}"
    fi
}

# Run main function
main
