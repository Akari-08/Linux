#!/bin/bash

# filesystem_hardening.sh - CIS Benchmark 1.1 - Filesystem Configuration
# Purpose: Configure filesystem mount options for security
# CIS Benchmarks: 1.1.2 through 1.1.23

source "$SCRIPT_DIR/common.sh"

# Ensure the script is run as root
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        FILESYSTEM HARDENING - CIS BENCHMARK 1.1${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""
# Logging setup
LOG_FILE="${SCRIPT_DIR}/logging/filesystem_hardening_$(date +%Y%m%d_%H%M%S).log"
mkdir -p "${SCRIPT_DIR}/logging"

log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log_message "Starting filesystem hardening process..."

# ------------------------------- #
#           FUNCTIONS             #
# ------------------------------- #

backup_fstab() {
    log_message "Backing up /etc/fstab..."
    backup_file "/etc/fstab" "Before filesystem hardening"
}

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

harden_tmp_options() {
    log_message "Hardening /tmp mount options..."
    if grep -q '\s/tmp\s' /etc/fstab; then
        sed -i '/\s\/tmp\s/ s/defaults/defaults,nosuid,nodev,noexec/' /etc/fstab
        log_message "${GREEN}/tmp mount options hardened${RESET}"
    fi
}

configure_dev_shm() {
    log_message "Configuring /dev/shm filesystem..."

    if ! grep -q '\s/dev/shm\s' /etc/fstab; then
        log_message "${YELLOW}Creating /dev/shm mount entry...${RESET}"
        echo "tmpfs /dev/shm tmpfs defaults,nodev,nosuid,noexec 0 0" >> /etc/fstab
        log_message "${GREEN}/dev/shm mount entry added to /etc/fstab${RESET}"
    else
        sed -i '/\s\/dev\/shm\s/ s/defaults/defaults,nodev,nosuid,noexec/' /etc/fstab
        log_message "${GREEN}/dev/shm mount options hardened${RESET}"
    fi
}

check_var_partition() {
    log_message "Checking /var partition..."
    if findmnt -n /var &>/dev/null; then
        log_message "${GREEN}/var has a separate partition${RESET}"
    else
        log_message "${YELLOW}/var does not have a separate partition (CIS recommendation)${RESET}"
    fi
}

check_var_tmp_partition() {
    log_message "Checking /var/tmp partition..."

    if findmnt -n /var/tmp &>/dev/null; then
        log_message "${GREEN}/var/tmp has a separate partition${RESET}"
    else
        log_message "${YELLOW}/var/tmp missing, creating bind mount...${RESET}"
        if ! grep -q '\s/var/tmp\s' /etc/fstab; then
            echo "/tmp /var/tmp none bind 0 0" >> /etc/fstab
            log_message "${GREEN}/var/tmp bind mount added${RESET}"
        fi
    fi
}

harden_var_tmp() {
    log_message "Hardening /var/tmp mount options..."
    if grep -q '\s/var/tmp\s' /etc/fstab; then
        sed -i '/\s\/var\/tmp\s/ s/defaults/defaults,nodev,nosuid,noexec/' /etc/fstab
        log_message "${GREEN}/var/tmp options hardened${RESET}"
    fi
}

check_var_log_partition() {
    log_message "Checking /var/log partition..."
    if findmnt -n /var/log &>/dev/null; then
        log_message "${GREEN}/var/log has a separate partition${RESET}"
    else
        log_message "${YELLOW}/var/log is not separate (CIS recommendation)${RESET}"
    fi
}

check_var_log_audit_partition() {
    log_message "Checking /var/log/audit partition..."
    if findmnt -n /var/log/audit &>/dev/null; then
        log_message "${GREEN}/var/log/audit has a separate partition${RESET}"
    else
        log_message "${YELLOW}/var/log/audit missing separate partition (CIS recommendation)${RESET}"
    fi
}

check_home_partition() {
    log_message "Checking /home partition..."
    if findmnt -n /home &>/dev/null; then
        log_message "${GREEN}/home has a separate partition${RESET}"
    else
        log_message "${YELLOW}/home missing separate partition (CIS recommendation)${RESET}"
    fi
}

harden_home() {
    log_message "Hardening /home mount options..."
    if grep -q '\s/home\s' /etc/fstab; then
        if ! grep '\s/home\s' /etc/fstab | grep -q 'nodev'; then
            sed -i '/\s\/home\s/ s/defaults/defaults,nodev/' /etc/fstab
            log_message "${GREEN}/home hardened with nodev${RESET}"
        else
            log_message "${GREEN}/home already has nodev${RESET}"
        fi
    fi
}

set_sticky_bit() {
    log_message "Setting sticky bit on world-writable directories..."
    df --local -P | awk 'NR>1 {print $6}' |
    xargs -I '{}' find '{}' -xdev -type d \( -perm -0002 -a ! -perm -1000 \) 2>/dev/null |
    while read -r dir; do
        log_message "Setting sticky bit: $dir"
        chmod a+t "$dir"
    done
    log_message "${GREEN}Sticky bit set on all applicable directories${RESET}"
}

disable_automounting() {
    log_message "Disabling automounting..."
    if systemctl is-enabled autofs 2>/dev/null | grep -q enabled; then
        systemctl --now disable autofs
        log_message "${GREEN}Automounting disabled${RESET}"
    else
        log_message "${GREEN}Automounting already disabled${RESET}"
    fi
}

disable_usb_storage() {
    log_message "Disabling USB storage..."
    USB_CONF="/etc/modprobe.d/usb-storage.conf"

    if [ ! -f "$USB_CONF" ]; then
        echo "install usb-storage /bin/true" > "$USB_CONF"
        log_message "${GREEN}USB storage disabled${RESET}"
    else
        log_message "${GREEN}USB storage already disabled${RESET}"
    fi

    if lsmod | grep -q usb_storage; then
        rmmod usb_storage
        log_message "USB storage module unloaded"
    fi
}

display_mount_status() {
    log_message ""
    log_message "Current filesystem mount status:"
    log_message "================================"

    for mp in /tmp /dev/shm /var/tmp /var /var/log /var/log/audit /home; do
        if findmnt -n "$mp" &>/dev/null; then
            opts=$(findmnt -n -o OPTIONS "$mp")
            log_message "✓ $mp: $opts"
        else
            log_message "✗ $mp: not mounted separately"
        fi
    done

    log_message "================================"
}

remount_filesystems() {
    log_message ""
    if YN_prompt "Remount filesystems with new options now?" y; then
        log_message "Remounting..."
        for mp in /tmp /dev/shm /var/tmp; do
            if findmnt -n "$mp" &>/dev/null; then
                mount -o remount "$mp" 2>&1 | tee -a "$LOG_FILE"
                log_message "Remounted: $mp"
            fi
        done
        log_message "${GREEN}Filesystem remount complete.${RESET}"
    fi
}

# ------------------------------- #
#           EXECUTION             #
# ------------------------------- #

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

log_message "Filesystem hardening complete."
status_success 21

exit 0
