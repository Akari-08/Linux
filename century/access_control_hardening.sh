#!/bin/bash

# access_control_hardening.sh - CIS Benchmark 1.6 - Mandatory Access Control
# Purpose: Configure AppArmor for mandatory access control
# CIS Benchmarks: 1.6.1 through 1.6.4

source "$SCRIPT_DIR/common.sh"


# Check if running as root
require_root

print_header "ACCESS CONTROL HARDENING - CIS BENCHMARK 1.6"

# -----------------------------
# Logging setup
# -----------------------------
LOG_FILE="${SCRIPT_DIR}/logging/access_control_hardening_$(date +%Y%m%d_%H%M%S).log"
mkdir -p "${SCRIPT_DIR}/logging"

log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# -----------------------------
# Utility functions
# -----------------------------

color_echo() {
    local color="$1"
    local message="$2"
    case "$color" in
        red) echo -e "\e[31m$message\e[0m" ;;
        green) echo -e "\e[32m$message\e[0m" ;;
        yellow) echo -e "\e[33m$message\e[0m" ;;
        blue) echo -e "\e[34m$message\e[0m" ;;
        *) echo "$message" ;;
    esac
}

check_command() {
    command -v "$1" >/dev/null 2>&1
}

# -----------------------------
# CIS 1.6.1.1 - Ensure AppArmor is installed
# -----------------------------
install_apparmor() {
    log_message "Checking AppArmor installation..."
    
    if ! check_command apparmor_status; then
        color_echo yellow "AppArmor is not installed. Installing..."
        apt update
        apt install -y apparmor apparmor-utils
        color_echo green "AppArmor installed successfully."
        log_message "AppArmor installed successfully."
    else
        color_echo green "AppArmor is already installed."
        log_message "AppArmor is already installed."
    fi
}

# -----------------------------
# CIS 1.6.1.2 - Enable AppArmor in GRUB bootloader
# -----------------------------
enable_apparmor_grub() {
    log_message "Enabling AppArmor in GRUB bootloader..."
    
    local GRUB_DEFAULT="/etc/default/grub"
    backup_file "$GRUB_DEFAULT" "Before AppArmor GRUB configuration"
    
    if grep -q "apparmor=1" "$GRUB_DEFAULT" && grep -q "security=apparmor" "$GRUB_DEFAULT"; then
        color_echo green "AppArmor already enabled in GRUB"
        log_message "AppArmor already enabled in GRUB"
    else
        color_echo yellow "Adding AppArmor parameters to GRUB..."
        if grep -q "^GRUB_CMDLINE_LINUX=" "$GRUB_DEFAULT"; then
            if ! grep "^GRUB_CMDLINE_LINUX=" "$GRUB_DEFAULT" | grep -q "apparmor=1"; then
                sed -i '/^GRUB_CMDLINE_LINUX=/ s/"$/ apparmor=1 security=apparmor"/' "$GRUB_DEFAULT"
                color_echo green "AppArmor parameters added to GRUB_CMDLINE_LINUX"
                log_message "AppArmor parameters added to GRUB_CMDLINE_LINUX"
            fi
        else
            echo 'GRUB_CMDLINE_LINUX="apparmor=1 security=apparmor"' >> "$GRUB_DEFAULT"
            color_echo green "GRUB_CMDLINE_LINUX created with AppArmor parameters"
            log_message "GRUB_CMDLINE_LINUX created with AppArmor parameters"
        fi
        
        update-grub 2>&1 | tee -a "$LOG_FILE"
        color_echo green "GRUB configuration updated"
        log_message "GRUB configuration updated"
    fi
}

# -----------------------------
# CIS 1.6.1.3 - Check AppArmor profile status
# -----------------------------
check_apparmor_profiles() {
    log_message "Checking AppArmor profile status..."
    color_echo blue "Current AppArmor status:"
    apparmor_status | tee -a "$LOG_FILE"
    
    local ENFORCE_COUNT=$(aa-status --profiled 2>/dev/null | wc -l)
    local COMPLAIN_COUNT=$(aa-status --complaining 2>/dev/null | wc -l)
    local UNCONFINED_COUNT=$(aa-status --unconfined 2>/dev/null | wc -l)
    
    log_message ""
    log_message "Profile Summary:"
    log_message "  Enforced profiles: $ENFORCE_COUNT"
    log_message "  Complaining profiles: $COMPLAIN_COUNT"
    log_message "  Unconfined processes: $UNCONFINED_COUNT"
}

# -----------------------------
# CIS 1.6.1.4 - Enforce AppArmor profiles
# -----------------------------
enforce_apparmor_profiles() {
    log_message "Setting AppArmor profiles to enforce mode..."
    
    if YN_prompt "Set all AppArmor profiles to enforce mode?" y; then
        local COMPLAIN_PROFILES=$(aa-status --complaining 2>/dev/null | awk '{print $1}')
        
        if [ -n "$COMPLAIN_PROFILES" ]; then
            color_echo yellow "Enforcing profiles..."
            echo "$COMPLAIN_PROFILES" | while read -r profile; do
                if [ -n "$profile" ]; then
                    aa-enforce "$profile" 2>&1 | tee -a "$LOG_FILE"
                    log_message "Enforced: $profile"
                fi
            done
            color_echo green "All profiles set to enforce mode"
        else
            color_echo green "No profiles in complain mode"
            log_message "No profiles in complain mode"
        fi
    else
        color_echo yellow "Skipped enforcing AppArmor profiles"
        log_message "Skipped enforcing AppArmor profiles"
    fi
}

# -----------------------------
# Enable common profiles
# -----------------------------
configure_common_profiles() {
    log_message "Configuring common application profiles..."
    
    local COMMON_PROFILES=(
        "usr.sbin.apache2"
        "usr.sbin.mysqld"
        "usr.sbin.named"
        "usr.bin.firefox"
    )
    
    for profile in "${COMMON_PROFILES[@]}"; do
        local PROFILE_PATH="/etc/apparmor.d/$profile"
        if [ -f "$PROFILE_PATH" ]; then
            color_echo blue "Found profile: $profile"
            log_message "Found profile: $profile"
            aa-enforce "$PROFILE_PATH" 2>&1 | tee -a "$LOG_FILE"
        fi
    done
}

# -----------------------------
# Start AppArmor service
# -----------------------------
start_apparmor_service() {
    log_message "Starting AppArmor service..."
    
    systemctl enable apparmor 2>&1 | tee -a "$LOG_FILE"
    systemctl start apparmor 2>&1 | tee -a "$LOG_FILE"
    
    if systemctl is-active --quiet apparmor; then
        color_echo green "AppArmor service is active"
        log_message "AppArmor service is active"
    else
        color_echo red "AppArmor service failed to start"
        log_message "AppArmor service failed to start"
    fi
}

# -----------------------------
# Verify AppArmor configuration
# -----------------------------
verify_apparmor() {
    log_message ""
    color_echo blue "Verifying AppArmor configuration..."
    log_message "==================================="
    
    if aa-enabled 2>/dev/null; then
        color_echo green "✓ AppArmor: ENABLED"
    else
        color_echo red "✗ AppArmor: DISABLED"
    fi
    
    if grep -q "apparmor=1" /etc/default/grub && grep -q "security=apparmor" /etc/default/grub; then
        color_echo green "✓ GRUB AppArmor parameters: CONFIGURED"
    else
        color_echo red "✗ GRUB AppArmor parameters: NOT CONFIGURED"
    fi
    
    if systemctl is-enabled --quiet apparmor 2>/dev/null; then
        color_echo green "✓ AppArmor service: ENABLED"
    else
        color_echo red "✗ AppArmor service: NOT ENABLED"
    fi
    
    log_message ""
    color_echo blue "AppArmor Profile Statistics:"
    aa-status --summary 2>/dev/null | tee -a "$LOG_FILE"
    
    log_message "==================================="
}

# -----------------------------
# Display AppArmor usage tips
# -----------------------------
display_usage_tips() {
    log_message ""
    color_echo blue "APPARMOR USAGE TIPS"
    log_message "========================================"
    
    log_message "Common AppArmor commands:"
    log_message "  aa-status           - Show status of all profiles"
    log_message "  aa-enforce <profile> - Set profile to enforce mode"
    log_message "  aa-complain <profile> - Set profile to complain mode"
    log_message "  aa-disable <profile>  - Disable a profile"
    log_message "  aa-logprof          - Generate profiles from logs"
    log_message "  aa-genprof <program> - Generate profile for program"
    
    log_message "View AppArmor logs:"
    log_message "  grep -i apparmor /var/log/syslog"
    log_message "  journalctl -xe | grep -i apparmor"
    
    log_message "Profile locations:"
    log_message "  /etc/apparmor.d/"
    log_message "  /etc/apparmor.d/abstractions/"
    log_message "  /etc/apparmor.d/tunables/"
    
    log_message "========================================"
}

# -----------------------------
# Display summary
# -----------------------------
display_summary() {
    log_message ""
    color_echo green "ACCESS CONTROL HARDENING SUMMARY"
    log_message "========================================"
    
    log_message "✓ AppArmor installed (CIS 1.6.1.1)"
    log_message "✓ AppArmor enabled in GRUB (CIS 1.6.1.2)"
    log_message "✓ AppArmor profiles checked (CIS 1.6.1.3)"
    log_message "✓ AppArmor profiles enforced (CIS 1.6.1.4)"
    log_message "✓ AppArmor service enabled and started"
    
    log_message ""
    log_message "IMPORTANT NOTES:"
    log_message "- Reboot required for GRUB changes to take effect"
    log_message "- Monitor /var/log/syslog for AppArmor denials"
    log_message "- Use 'aa-logprof' to tune profiles if applications fail"
    log_message "- Profile denials don't mean attacks - they may need tuning"
    
    log_message ""
    log_message "Next steps:"
    log_message "1. Reboot the system"
    log_message "2. Verify AppArmor is active: aa-status"
    log_message "3. Monitor logs for denials"
    log_message "4. Tune profiles as needed"
    
    log_message ""
    log_message "Log file: $LOG_FILE"
    log_message "========================================"
}

# -----------------------------
# Main execution
# -----------------------------
main() {
    install_apparmor
    enable_apparmor_grub
    start_apparmor_service
    check_apparmor_profiles
    enforce_apparmor_profiles
    configure_common_profiles
    verify_apparmor
    display_usage_tips
    display_summary
    
    color_echo green "Access control hardening completed successfully!"
    color_echo yellow "Note: A system reboot is required for GRUB changes to take effect."
    
    if YN_prompt "Do you want to reboot now?" n; then
        log_message "Rebooting system..."
        reboot
    fi
}

# Run main
main
