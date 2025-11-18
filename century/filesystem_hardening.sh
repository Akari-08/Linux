#!/bin/bash

# filesystem_hardening.sh - CIS Benchmark 1.1 - Filesystem Configuration
# Purpose: Configure filesystem mount options for security
# CIS Benchmarks: 1.1.2 through 1.1.23

source common.sh

# Check if running as root
require_root

print_header "FILESYSTEM HARDENING - CIS BENCHMARK 1.1"

# Logging setup
LOG_FILE="${SCRIPT_DIR}/logging/filesystem_hardening_$(date +%Y%m%d_%H%M%S).log"
mkdir -p "${SCRIPT_DIR}/logging"

log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log_message "Starting filesystem hardening process..."

# Backup fstab
backup_fstab() {
    log_message "Backing up /etc/fstab..."
    backup_file "/etc/fstab" "Before filesystem hardening"
}

# CIS 1.1.2 - Ensure /tmp is configured
configure_tmp() {
    log_message "Configuring /tmp filesystem..."
    
    if ! grep -q '\s/tmp\s' /etc/fstab; then
        log_message "${YELLOW}Creating /tmp mount entry...${RESET}"
        echo "tmpfs /tmp tmpfs defaults,rw,nosuid,nodev,noexec,relatime,size=2G 0 0" >> /etc/fstab
        log_message "${GREEN}/tmp mount entry added to /etc/fstab${RESET}"
    else
        log_message "${GREEN}/tmp already configured in /etc/fstab${RESET}"
    fi
}

# CIS 1.1.3 - Ensure nodev option set on /tmp partition
# CIS 1.1.4 - Ensure nosuid option set on /tmp partition
# CIS 1.1.5 - Ensure noexec option set on /tmp partition
harden_tmp_options() {
    log_message "Hardening /tmp mount options..."
    
    if grep -q '\s/tmp\s' /etc/fstab; then
        # Update existing /tmp entry to include security options
        sed -i '/\s\/tmp\s/ s/defaults/defaults,nosuid,nodev,noexec/' /etc/fstab
        log_message "${GREEN}/tmp mount options hardened${RESET}"
    fi
}

# CIS 1.1.6 - Ensure /dev/shm is configured
# CIS 1.1.7 - Ensure nodev option set on /dev/shm partition
# CIS 1.1.8 - Ensure nosuid option set on /dev/shm partition
# CIS 1.1.9 - Ensure noexec option set on /dev/shm partition
configure_dev_shm() {
    log_message "Configuring /dev/shm filesystem..."
    
    if ! grep -q '\s/dev/shm\s' /etc/fstab; then
        log_message "${YELLOW}Creating /dev/shm mount entry...${RESET}"
        echo "tmpfs /dev/shm tmpfs defaults,nodev,nosuid,noexec 0 0" >> /etc/fstab
        log_message "${GREEN}/dev/shm mount entry added to /etc/fstab${RESET}"
    else
        # Update existing /dev/shm entry
        sed -i '/\s\/dev\/shm\s/ s/defaults/defaults,nodev,nosuid,noexec/' /etc/fstab
        log_message "${GREEN}/dev/shm mount options hardened${RESET}"
    fi
}

# CIS 1.1.10 - Ensure separate partition exists for /var
check_var_partition() {
    log_message "Checking /var partition..."
    
    if findmnt -n /var &>/dev/null; then
        log_message "${GREEN}/var has a separate partition${RESET}"
    else
        log_message "${YELLOW}Warning: /var does not have a separate partition (CIS recommendation)${RESET}"
        log_message "${YELLOW}This should be configured during installation${RESET}"
    fi
}

# CIS 1.1.11 - Ensure separate partition exists for /var/tmp
check_var_tmp_partition() {
    log_message "Checking /var/tmp partition..."
    
    if findmnt -n /var/tmp &>/dev/null; then
        log_message "${GREEN}/var/tmp has a separate partition${RESET}"
    else
        log_message "${YELLOW}Warning: /var/tmp does not have a separate partition (CIS recommendation)${RESET}"
        log_message "${YELLOW}Creating bind mount for /var/tmp...${RESET}"
        
        # Create bind mount if not exists
        if ! grep -q '\s/var/tmp\s' /etc/fstab; then
            echo "/tmp /var/tmp none bind 0 0" >> /etc/fstab
            log_message "${GREEN}/var/tmp bind mount added to /etc/fstab${RESET}"
        fi
    fi
}

# CIS 1.1.12 - Ensure /var/tmp partition includes the nodev option
# CIS 1.1.13 - Ensure /var/tmp partition includes the nosuid option
# CIS 1.1.14 - Ensure /var/tmp partition includes the noexec option
harden_var_tmp() {
    log_message "Hardening /var/tmp mount options..."
    
    if grep -q '\s/var/tmp\s' /etc/fstab; then
        sed -i '/\s\/var\/tmp\s/ s/defaults/defaults,nodev,nosuid,noexec/' /etc/fstab
        log_message "${GREEN}/var/tmp mount options hardened${RESET}"
    fi
}

# CIS 1.1.15 - Ensure separate partition exists for /var/log
check_var_log_partition() {
    log_message "Checking /var/log partition..."
    
    if findmnt -n /var/log &>/dev/null; then
        log_message "${GREEN}/var/log has a separate partition${RESET}"
    else
        log_message "${YELLOW}Warning: /var/log does not have a separate partition (CIS recommendation)${RESET}"
    fi
}

# CIS 1.1.16 - Ensure separate partition exists for /var/log/audit
check_var_log_audit_partition() {
    log_message "Checking /var/log/audit partition..."
    
    if findmnt -n /var/log/audit &>/dev/null; then
        log_message "${GREEN}/var/log/audit has a separate partition${RESET}"
    else
        log_message "${YELLOW}Warning: /var/log/audit does not have a separate partition (CIS recommendation)${RESET}"
    fi
}

# CIS 1.1.17 - Ensure separate partition exists for /home
check_home_partition() {
    log_message "Checking /home partition..."
    
    if findmnt -n /home &>/dev/null; then
        log_message "${GREEN}/home has a separate partition${RESET}"
    else
        log_message "${YELLOW}Warning: /home does not have a separate partition (CIS recommendation)${RESET}"
    fi
}

# CIS 1.1.18 - Ensure /home partition includes the nodev option
harden_home() {
    log_message "Hardening /home mount options..."
    
    if grep -q '\s/home\s' /etc/fstab; then
        if ! grep '\s/home\s' /etc/fstab | grep -q 'nodev'; then
            sed -i '/\s\/home\s/ s/defaults/defaults,nodev/' /etc/fstab
            log_message "${GREEN}/home mount options hardened with nodev${RESET}"
        else
            log_message "${GREEN}/home already has nodev option${RESET}"
        fi
    fi
}

# CIS 1.1.21 - Ensure sticky bit is set on all world-writable directories
set_sticky_bit() {
    log_message "Setting sticky bit on world-writable directories..."
    
    # Find world-writable directories without sticky bit
    df --local -P | awk '{if (NR!=1) print $6}' | xargs -I '{}' find '{}' -xdev -type d \( -perm -0002 -a ! -perm -1000 \) 2>/dev/null | while read -r dir; do
        log_message "Setting sticky bit on: $dir"
        chmod a+t "$dir"
    done
    
    log_message "${GREEN}Sticky bit set on world-writable directories${RESET}"
}

# CIS 1.1.22 - Disable Automounting
disable_automounting() {
    log_message "Disabling automounting..."
    
    if systemctl is-enabled autofs 2>/dev/null | grep -q 'enabled'; then
        systemctl --now disable autofs
        log_message "${GREEN}Automounting disabled${RESET}"
    else
        log_message "${GREEN}Automounting already disabled or not installed${RESET}"
    fi
}

# CIS 1.1.23 - Disable USB Storage
disable_usb_storage() {
    log_message "Disabling USB storage..."
    
    USB_CONF="/etc/modprobe.d/usb-storage.conf"
    
    if [ ! -f "$USB_CONF" ]; then
        echo "install usb-storage /bin/true" > "$USB_CONF"
        log_message "${GREEN}USB storage disabled${RESET}"
    else
        log_message "${GREEN}USB storage already disabled${RESET}"
    fi
    
    # Unload the module if currently loaded
    if lsmod | grep -q usb_storage; then
        rmmod usb_storage 2>/dev/null
        log_message "USB storage module unloaded"
    fi
}

# Display current mount options
display_mount_status() {
    log_message ""
    log_message "Current filesystem mount status:"
    log_message "================================"
    
    for mount_point in /tmp /dev/shm /var/tmp /var /var/log /var/log/audit /home; do
        if findmnt -n "$mount_point" &>/dev/null; then
            options=$(findmnt -n -o OPTIONS "$mount_point")
            log_message "✓ $mount_point: $options"
        else
            log_message "✗ $mount_point: not mounted separately"
        fi
    done
    
    log_message "================================"
}

# Remount filesystems with new options
remount_filesystems() {
    log_message ""
    if YN_prompt "Remount filesystems with new options now?" y; then
        log_message "Remounting filesystems..."
        
        for mount_point in /tmp /dev/shm /var/tmp; do
            if findmnt -n "$mount_point" &>/dev/null; then
                mount -o remount "$mount_point" 2>&1 | tee -a "$LOG_FILE"
                log_message "Remounted: $mount_point"
            fi
        done
        
        log_message "${GREEN}Filesystems remounted successfully${RESET}"
    else
        log_message "${YELLOW}Skipped remounting. Changes will take effect on next reboot.${RESET}"
    fi
}

# Display summary
display_summary() {
    log_message ""
    log_message "========================================"
    log_message "FILESYSTEM HARDENING SUMMARY"
    log_message "========================================"
    log_message "✓ /etc/fstab backed up"
    log_message "✓ /tmp configured with nodev, nosuid, noexec"
    log_message "✓ /dev/shm configured with nodev, nosuid, noexec"
    log_message "✓ /var/tmp hardened"
    log_message "✓ /home configured with nodev"
    log_message "✓ Sticky bit set on world-writable directories"
    log_message "✓ Automounting disabled"
    log_message "✓ USB storage disabled"
    log_message ""
    log_message "IMPORTANT:"
    log_message "- Review /etc/fstab for the changes"
    log_message "- Reboot system for all changes to take effect"
    log_message "- Verify mount options after reboot with: mount | grep -E '(tmp|home)'"
    log_message ""
    log_message "Log file: $LOG_FILE"
    log_message "========================================"
}

# Main execution
main() {
    backup_fstab
    configure_tmp
    harden_tmp_options
    configure_dev_shm
    check_var_partition
    check_var_tmp_partition
    harden_var_tmp
    check_var_log_partition
    check_var_log_audit_partition
    check_home_partition
    harden_home
    set_sticky_bit
    disable_automounting
    disable_usb_storage
    display_mount_status
    remount_filesystems
    display_summary
    
    log_message "${GREEN}Filesystem hardening completed successfully!${RESET}"
}

# Run main function
main
