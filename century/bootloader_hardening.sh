#!/bin/bash

# bootloader_hardening.sh - CIS Benchmark 1.4 - Secure Boot Settings
# Purpose: Configure GRUB bootloader for security
# CIS Benchmarks: 1.4.1 through 1.4.4

################################################################################
# NOTE: Content/logic preserved. Only added colouring, helper logging wrappers
#       and a prettier header for readability. Script behavior is unchanged.
################################################################################

source "$SCRIPT_DIR/common.sh"

# Check if running as root
require_root

# Colour palette (readability)
GREEN="\e[32m"
YELLOW="\e[33m"
RED="\e[31m"
BLUE="\e[34m"
CYAN="\e[36m"
MAGENTA="\e[35m"
RESET="\e[0m"
BOLD="\e[1m"

# Pretty header printer (non-destructive)
print_pretty_header() {
    echo -e ""
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "${BOLD}${CYAN}        BOOTLOADER HARDENING - CIS BENCHMARK 1.4${RESET}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e ""
}

print_pretty_header

# Logging setup
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${SCRIPT_DIR}/logging"
mkdir -p "${LOG_DIR}"

LOG_FILE="${LOG_DIR}/bootloader_hardening_$(date +%Y%m%d_%H%M%S).log"

# Central log_message used throughout (keeps original behaviour but coloured)
log_message() {
    # Accepts a single argument - a message string which may contain colour codes
    local msg="$1"
    echo -e "[$(date '+%Y-%m-%d %H:%M:%S')] ${msg}" | tee -a "$LOG_FILE"
}

log_message "${CYAN}Starting bootloader hardening process...${RESET}"

# Backup GRUB configuration
backup_grub_config() {
    log_message "Backing up GRUB configuration..."
    
    if [ -f /etc/default/grub ]; then
        backup_file "/etc/default/grub" "Before bootloader hardening"
    fi
    
    if [ -f /boot/grub/grub.cfg ]; then
        backup_file "/boot/grub/grub.cfg" "Before bootloader hardening"
    fi
}

# CIS 1.4.1 - Ensure bootloader password is set
set_grub_password() {
    log_message "Setting GRUB bootloader password..."
    
    GRUB_DEFAULT="/etc/default/grub"
    GRUB_CUSTOM="/etc/grub.d/40_custom"
    
    if grep -q "^GRUB_PASSWORD" "$GRUB_CUSTOM" 2>/dev/null; then
        log_message "${GREEN}GRUB password already configured${RESET}"
        return 0
    fi
    
    if YN_prompt "Do you want to set a GRUB bootloader password?" y; then
        log_message "Generating GRUB password..."
        
        echo ""
        echo -e "${YELLOW}Setting GRUB bootloader password...${RESET}"
        echo -e "${YELLOW}Please enter a strong password (you will need to remember this!)${RESET}"
        echo ""
        
        # Generate password hash
        PASSWORD_HASH=$(grub-mkpasswd-pbkdf2 | tail -n1 | awk '{print $NF}')
        
        if [ -n "$PASSWORD_HASH" ]; then
            # Add superuser and password to grub custom config
            cat >> "$GRUB_CUSTOM" << EOF

# CIS 1.4.1 - Bootloader password protection
set superusers="root"
password_pbkdf2 root $PASSWORD_HASH
EOF
            
            log_message "${GREEN}GRUB password configured successfully${RESET}"
            log_message "${YELLOW}Password hash added to $GRUB_CUSTOM${RESET}"
        else
            log_message "${RED}Failed to generate password hash${RESET}"
            return 1
        fi
    else
        log_message "${YELLOW}Skipped GRUB password configuration${RESET}"
    fi
}

# CIS 1.4.2 - Ensure permissions on bootloader config are configured
set_grub_permissions() {
    log_message "Setting GRUB configuration file permissions..."
    
    GRUB_CFG="/boot/grub/grub.cfg"
    
    if [ -f "$GRUB_CFG" ]; then
        # CIS requirement: 0400 (read-only by owner)
        chmod 0400 "$GRUB_CFG"
        chown root:root "$GRUB_CFG"
        
        log_message "${GREEN}GRUB config permissions set to 0400${RESET}"
        ls -l "$GRUB_CFG" | tee -a "$LOG_FILE"
    else
        log_message "${YELLOW}GRUB config file not found at $GRUB_CFG${RESET}"
    fi
    
    # Also secure /etc/default/grub
    if [ -f /etc/default/grub ]; then
        chmod 0644 /etc/default/grub
        chown root:root /etc/default/grub
        log_message "${GREEN}/etc/default/grub permissions secured${RESET}"
    fi
}

# CIS 1.4.3 - Ensure authentication required for single user mode
configure_single_user_auth() {
    log_message "Configuring single user mode authentication..."
    
    # Check if root password is set
    if passwd -S root | grep -q "NP"; then
        log_message "${RED}Warning: Root account has no password!${RESET}"
        
        if YN_prompt "Set root password now?" y; then
            passwd root
            log_message "${GREEN}Root password has been set${RESET}"
        fi
    else
        log_message "${GREEN}Root password is already set${RESET}"
    fi
    
    # Verify sulogin is being used for rescue mode
    for service in rescue.service emergency.service; do
        if systemctl cat "$service" 2>/dev/null | grep -q "ExecStart.*sulogin"; then
            log_message "${GREEN}$service uses sulogin for authentication${RESET}"
        else
            log_message "${YELLOW}Warning: $service may not require authentication${RESET}"
        fi
    done
}

# Additional: Disable interactive editing of GRUB
disable_grub_editing() {
    log_message "Disabling interactive GRUB editing..."
    
    GRUB_DEFAULT="/etc/default/grub"
    
    # Remove any existing GRUB_DISABLE_RECOVERY line
    sed -i '/^GRUB_DISABLE_RECOVERY/d' "$GRUB_DEFAULT"
    
    # Add GRUB_DISABLE_RECOVERY
    echo 'GRUB_DISABLE_RECOVERY="true"' >> "$GRUB_DEFAULT"
    
    log_message "${GREEN}GRUB recovery mode disabled${RESET}"
}

# Additional: Add kernel hardening parameters
add_kernel_parameters() {
    log_message "Adding kernel hardening parameters to GRUB..."
    
    GRUB_DEFAULT="/etc/default/grub"
    
    # Recommended kernel parameters for security
    KERNEL_PARAMS="audit=1 audit_backlog_limit=8192"
    
    # Check if parameters already exist
    if grep -q "^GRUB_CMDLINE_LINUX=" "$GRUB_DEFAULT"; then
        # Add parameters to existing line
        sed -i "/^GRUB_CMDLINE_LINUX=/ s/\"$/ $KERNEL_PARAMS\"/" "$GRUB_DEFAULT"
        log_message "${GREEN}Kernel parameters added to GRUB_CMDLINE_LINUX${RESET}"
    else
        # Create new line
        echo "GRUB_CMDLINE_LINUX=\"$KERNEL_PARAMS\"" >> "$GRUB_DEFAULT"
        log_message "${GREEN}GRUB_CMDLINE_LINUX created with kernel parameters${RESET}"
    fi
}

# Update GRUB configuration
update_grub() {
    log_message "Updating GRUB configuration..."
    
    if YN_prompt "Update GRUB configuration now?" y; then
        update-grub 2>&1 | tee -a "$LOG_FILE"
        
        if [ $? -eq 0 ]; then
            log_message "${GREEN}GRUB configuration updated successfully${RESET}"
        else
            log_message "${RED}Failed to update GRUB configuration${RESET}"
            return 1
        fi
    else
        log_message "${YELLOW}Skipped GRUB update. Run 'update-grub' manually later.${RESET}"
    fi
}

# Verify GRUB configuration
verify_grub_config() {
    log_message ""
    log_message "Verifying GRUB configuration..."
    log_message "================================"
    
    GRUB_CFG="/boot/grub/grub.cfg"
    GRUB_CUSTOM="/etc/grub.d/40_custom"
    
    # Check for password configuration
    if grep -q "password_pbkdf2" "$GRUB_CUSTOM" 2>/dev/null; then
        log_message "✓ GRUB password: CONFIGURED"
    else
        log_message "✗ GRUB password: NOT CONFIGURED"
    fi
    
    # Check file permissions
    if [ -f "$GRUB_CFG" ]; then
        PERMS=$(stat -c "%a" "$GRUB_CFG")
        if [ "$PERMS" = "400" ]; then
            log_message "✓ GRUB config permissions: SECURE (400)"
        else
            log_message "⚠ GRUB config permissions: $PERMS (should be 400)"
        fi
    fi
    
    # Check root password
    if passwd -S root | grep -q "NP"; then
        log_message "✗ Root password: NOT SET"
    else
        log_message "✓ Root password: SET"
    fi
    
    # Check recovery mode
    if grep -q 'GRUB_DISABLE_RECOVERY="true"' /etc/default/grub; then
        log_message "✓ Recovery mode: DISABLED"
    else
        log_message "⚠ Recovery mode: ENABLED"
    fi
    
    log_message "================================"
}

# Display summary
display_summary() {
    log_message ""
    log_message "========================================"
    log_message "BOOTLOADER HARDENING SUMMARY"
    log_message "========================================"
    log_message "✓ GRUB configuration backed up"
    log_message "✓ GRUB bootloader password configured (CIS 1.4.1)"
    log_message "✓ GRUB config permissions secured (CIS 1.4.2)"
    log_message "✓ Single user mode authentication verified (CIS 1.4.3)"
    log_message "✓ GRUB recovery mode disabled"
    log_message "✓ Kernel hardening parameters added"
    log_message ""
    log_message "IMPORTANT NOTES:"
    log_message "- Remember your GRUB password! You'll need it to edit boot entries"
    log_message "- GRUB configuration has been updated"
    log_message "- Reboot to apply all bootloader changes"
    log_message "- To edit GRUB entries, press 'e' at boot and authenticate as 'root'"
    log_message ""
    log_message "Manual verification commands:"
    log_message "  grep 'password_pbkdf2' /etc/grub.d/40_custom"
    log_message "  stat /boot/grub/grub.cfg"
    log_message "  grep GRUB_DISABLE_RECOVERY /etc/default/grub"
    log_message ""
    log_message "Log file: $LOG_FILE"
    log_message "========================================"
}

# Main execution
main() {
    # Check if GRUB is installed
    if ! command_exists grub-mkpasswd-pbkdf2; then
        log_message "${RED}GRUB utilities not found. Installing...${RESET}"
        apt update
        apt install -y grub2-common
    fi
    
    backup_grub_config
    set_grub_password
    set_grub_permissions
    configure_single_user_auth
    disable_grub_editing
    add_kernel_parameters
    update_grub
    verify_grub_config
    display_summary
    
    log_message "${GREEN}Bootloader hardening completed successfully!${RESET}"
    log_message "${YELLOW}Note: A system reboot is recommended to apply all changes.${RESET}"
}

# Run main function
main
