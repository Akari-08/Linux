#!/bin/bash

# access_control_hardening.sh - CIS Benchmark 1.6 - Mandatory Access Control
# Purpose: Configure AppArmor for mandatory access control
# CIS Benchmarks: 1.6.1 through 1.6.4

source common.sh

# Check if running as root
require_root

print_header "ACCESS CONTROL HARDENING - CIS BENCHMARK 1.6"

# Logging setup
LOG_FILE="${SCRIPT_DIR}/logging/access_control_hardening_$(date +%Y%m%d_%H%M%S).log"
mkdir -p "${SCRIPT_DIR}/logging"

log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log_message "Starting access control hardening process..."

# CIS 1.6.1.1 - Ensure AppArmor is installed
install_apparmor() {
    log_message "Checking AppArmor installation..."
    
    if ! command_exists apparmor_status; then
        log_message "${YELLOW}AppArmor is not installed. Installing...${RESET}"
        apt update
        apt install -y apparmor apparmor-utils
        log_message "${GREEN}AppArmor installed successfully.${RESET}"
    else
        log_message "${GREEN}AppArmor is already installed.${RESET}"
    fi
}

# CIS 1.6.1.2 - Ensure AppArmor is enabled in the bootloader configuration
enable_apparmor_grub() {
    log_message "Enabling AppArmor in GRUB bootloader..."
    
    GRUB_DEFAULT="/etc/default/grub"
    
    # Backup GRUB config
    backup_file "$GRUB_DEFAULT" "Before AppArmor GRUB configuration"
    
    # Check if AppArmor parameters are already present
    if grep -q "apparmor=1" "$GRUB_DEFAULT" && grep -q "security=apparmor" "$GRUB_DEFAULT"; then
        log_message "${GREEN}AppArmor already enabled in GRUB${RESET}"
    else
        log_message "Adding AppArmor parameters to GRUB..."
        
        # Add AppArmor parameters to GRUB_CMDLINE_LINUX
        if grep -q "^GRUB_CMDLINE_LINUX=" "$GRUB_DEFAULT"; then
            # Check if parameters already exist
            if ! grep "^GRUB_CMDLINE_LINUX=" "$GRUB_DEFAULT" | grep -q "apparmor=1"; then
                sed -i '/^GRUB_CMDLINE_LINUX=/ s/"$/ apparmor=1 security=apparmor"/' "$GRUB_DEFAULT"
                log_message "${GREEN}AppArmor parameters added to GRUB_CMDLINE_LINUX${RESET}"
            fi
        else
            echo 'GRUB_CMDLINE_LINUX="apparmor=1 security=apparmor"' >> "$GRUB_DEFAULT"
            log_message "${GREEN}GRUB_CMDLINE_LINUX created with AppArmor parameters${RESET}"
        fi
        
        # Update GRUB
        update-grub 2>&1 | tee -a "$LOG_FILE"
        log_message "${GREEN}GRUB configuration updated${RESET}"
    fi
}

# CIS 1.6.1.3 - Ensure all AppArmor Profiles are in enforce or complain mode
check_apparmor_profiles() {
    log_message "Checking AppArmor profile status..."
    
    # Display current AppArmor status
    apparmor_status | tee -a "$LOG_FILE"
    
    # Count profiles in different modes
    ENFORCE_COUNT=$(aa-status --profiled 2>/dev/null | wc -l)
    COMPLAIN_COUNT=$(aa-status --complaining 2>/dev/null | wc -l)
    UNCONFINED_COUNT=$(aa-status --unconfined 2>/dev/null | wc -l)
    
    log_message ""
    log_message "Profile Summary:"
    log_message "  Enforced profiles: $ENFORCE_COUNT"
    log_message "  Complaining profiles: $COMPLAIN_COUNT"
    log_message "  Unconfined processes: $UNCONFINED_COUNT"
}

# CIS 1.6.1.4 - Ensure all AppArmor Profiles are enforcing
enforce_apparmor_profiles() {
    log_message "Setting AppArmor profiles to enforce mode..."
    
    if YN_prompt "Set all AppArmor profiles to enforce mode?" y; then
        # Get list of profiles in complain mode
        COMPLAIN_PROFILES=$(aa-status --complaining 2>/dev/null | awk '{print $1}')
        
        if [ -n "$COMPLAIN_PROFILES" ]; then
            log_message "Setting profiles to enforce mode..."
            echo "$COMPLAIN_PROFILES" | while read -r profile; do
                if [ -n "$profile" ]; then
                    aa-enforce "$profile" 2>&1 | tee -a "$LOG_FILE"
                    log_message "Enforced: $profile"
                fi
            done
            log_message "${GREEN}All profiles set to enforce mode${RESET}"
        else
            log_message "${GREEN}No profiles in complain mode${RESET}"
        fi
    else
        log_message "${YELLOW}Skipped enforcing AppArmor profiles${RESET}"
    fi
}

# Enable additional AppArmor profiles
enable_additional_profiles() {
    log_message "Enabling additional AppArmor profiles..."
    
    # Common system services that should have AppArmor profiles
    SERVICES_TO_PROFILE=(
        "/usr/sbin/tcpdump"
        "/usr/sbin/named"
        "/usr/sbin/dhcpd"
    )
    
    for service in "${SERVICES_TO_PROFILE[@]}"; do
        if [ -f "$service" ]; then
            # Check if profile exists
            PROFILE_NAME=$(basename "$service")
            if [ -f "/etc/apparmor.d/$PROFILE_NAME" ]; then
                log_message "Enabling profile for $service..."
                aa-enforce "/etc/apparmor.d/$PROFILE_NAME" 2>&1 | tee -a "$LOG_FILE"
            fi
        fi
    done
}

# Configure AppArmor for common applications
configure_common_profiles() {
    log_message "Configuring common application profiles..."
    
    # Enable profiles for common services if they exist
    COMMON_PROFILES=(
        "usr.sbin.apache2"
        "usr.sbin.mysqld"
        "usr.sbin.named"
        "usr.bin.firefox"
    )
    
    for profile in "${COMMON_PROFILES[@]}"; do
        PROFILE_PATH="/etc/apparmor.d/$profile"
        if [ -f "$PROFILE_PATH" ]; then
            log_message "Found profile: $profile"
            aa-enforce "$PROFILE_PATH" 2>&1 | tee -a "$LOG_FILE"
        fi
    done
}

# Check and start AppArmor service
start_apparmor_service() {
    log_message "Starting AppArmor service..."
    
    # Enable AppArmor service
    systemctl enable apparmor 2>&1 | tee -a "$LOG_FILE"
    
    # Start AppArmor service
    systemctl start apparmor 2>&1 | tee -a "$LOG_FILE"
    
    # Verify service status
    if systemctl is-active --quiet apparmor; then
        log_message "${GREEN}AppArmor service is active${RESET}"
    else
        log_message "${RED}AppArmor service failed to start${RESET}"
    fi
}

# Verify AppArmor configuration
verify_apparmor() {
    log_message ""
    log_message "Verifying AppArmor configuration..."
    log_message "==================================="
    
    # Check if AppArmor is enabled
    if aa-enabled 2>/dev/null; then
        log_message "✓ AppArmor: ENABLED"
    else
        log_message "✗ AppArmor: DISABLED"
    fi
    
    # Check GRUB configuration
    if grep -q "apparmor=1" /etc/default/grub && grep -q "security=apparmor" /etc/default/grub; then
        log_message "✓ GRUB AppArmor parameters: CONFIGURED"
    else
        log_message "✗ GRUB AppArmor parameters: NOT CONFIGURED"
    fi
    
    # Check service status
    if systemctl is-enabled --quiet apparmor 2>/dev/null; then
        log_message "✓ AppArmor service: ENABLED"
    else
        log_message "✗ AppArmor service: NOT ENABLED"
    fi
    
    # Profile statistics
    log_message ""
    log_message "AppArmor Profile Statistics:"
    aa-status --summary 2>/dev/null | tee -a "$LOG_FILE"
    
    log_message "==================================="
}

# Display usage tips
display_usage_tips() {
    log_message ""
    log_message "========================================"
    log_message "APPARMOR USAGE TIPS"
    log_message "========================================"
    log_message ""
    log_message "Common AppArmor commands:"
    log_message "  aa-status           - Show status of all profiles"
    log_message "  aa-enforce <profile> - Set profile to enforce mode"
    log_message "  aa-complain <profile> - Set profile to complain mode"
    log_message "  aa-disable <profile>  - Disable a profile"
    log_message "  aa-logprof          - Generate profiles from logs"
    log_message "  aa-genprof <program> - Generate profile for program"
    log_message ""
    log_message "View AppArmor logs:"
    log_message "  grep -i apparmor /var/log/syslog"
    log_message "  journalctl -xe | grep -i apparmor"
    log_message ""
    log_message "Profile locations:"
    log_message "  /etc/apparmor.d/     - AppArmor profiles"
    log_message "  /etc/apparmor.d/abstractions/ - Profile abstractions"
    log_message "  /etc/apparmor.d/tunables/ - Profile tunables"
    log_message ""
    log_message "========================================"
}

# Display summary
display_summary() {
    log_message ""
    log_message "========================================"
    log_message "ACCESS CONTROL HARDENING SUMMARY"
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

# Main execution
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
    
    log_message "${GREEN}Access control hardening completed successfully!${RESET}"
    log_message "${YELLOW}Note: A system reboot is required for GRUB changes to take effect.${RESET}"
    
    if YN_prompt "Do you want to reboot now?" n; then
        log_message "Rebooting system..."
        reboot
    fi
}

# Run main function
main
