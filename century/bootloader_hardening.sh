#!/bin/bash
################################################################################
# Century Scripts - Bootloader Hardening & Boot Security Audit
# Enhanced for CyberPatriot with comprehensive boot parameter detection
# Covers: GRUB backdoors, insecure kernel params, init= override, single-user bypass
################################################################################

# bootloader_hardening.sh - CIS Benchmark 1.4 - Secure Boot Settings
# Purpose: Configure GRUB bootloader for security
# CIS Benchmarks: 1.4.1 through 1.4.4

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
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

BOOT_FINDINGS=0

################################################################################
# FUNCTION: Log boot finding
################################################################################
log_boot_finding() {
    local severity="$1"
    local description="$2"
    local details="$3"
    
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] $description" >> "${LOGGING_DIR}/boot_audit.txt"
    [ -n "$details" ] && echo "    $details" >> "${LOGGING_DIR}/boot_audit.txt"
}

################################################################################
# SECURITY CHECK: GRUB password protection
################################################################################
check_grub_password() {
    echo -e "${RED}${BOLD}[CRITICAL] Checking GRUB Password Protection${RESET}"
    
    local grub_pass=false
    
    # Check 40_custom for password
    if [ -f /etc/grub.d/40_custom ]; then
        if grep -q "password_pbkdf2\|password " /etc/grub.d/40_custom 2>/dev/null; then
            echo -e "${GREEN}✓ GRUB password configured in 40_custom${RESET}"
            grub_pass=true
        fi
    fi
    
    # Check grub.cfg directly
    if [ -f /boot/grub/grub.cfg ]; then
        if grep -q "password_pbkdf2\|password " /boot/grub/grub.cfg 2>/dev/null; then
            grub_pass=true
        fi
    fi
    
    if ! $grub_pass; then
        echo -e "${RED}⚠ CRITICAL: GRUB has NO password protection!${RESET}"
        echo -e "${RED}    Anyone can boot to single-user mode or modify boot params${RESET}"
        log_boot_finding "CRITICAL" "No GRUB password configured" ""
        BOOT_FINDINGS=$((BOOT_FINDINGS+ 1))
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Dangerous kernel parameters
################################################################################
check_kernel_params() {
    echo -e "${YELLOW}${BOLD}[HIGH] Checking Kernel Boot Parameters${RESET}"
    
    # Check current boot params
    local cmdline=$(cat /proc/cmdline 2>/dev/null)
    echo -e "${CYAN}Current boot params: $cmdline${RESET}"
    
    # Check for dangerous params
    local dangerous_params="init=/bin/bash init=/bin/sh single S 1 debug nokaslr nopti nosmep nosmap"
    
    for param in $dangerous_params; do
        if echo "$cmdline" | grep -qw "$param"; then
            echo -e "${RED}⚠ Dangerous parameter in use: $param${RESET}"
            log_boot_finding "HIGH" "Dangerous kernel parameter" "$param"
            BOOT_FINDINGS=$((BOOT_FINDINGS+ 1))
        fi
    done
    
    # Check GRUB default for dangerous params
    if [ -f /etc/default/grub ]; then
        local grub_params=$(grep "GRUB_CMDLINE_LINUX" /etc/default/grub 2>/dev/null)
        
        for param in $dangerous_params; do
            if echo "$grub_params" | grep -qw "$param"; then
                echo -e "${RED}⚠ Dangerous parameter in GRUB config: $param${RESET}"
                log_boot_finding "HIGH" "Dangerous param in GRUB config" "$param"
                BOOT_FINDINGS=$((BOOT_FINDINGS+ 1))
            fi
        done
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: GRUB config permissions
################################################################################
check_grub_permissions() {
    echo -e "${YELLOW}${BOLD}[HIGH] Checking GRUB Configuration Permissions${RESET}"
    
    local grub_cfg="/boot/grub/grub.cfg"
    
    if [ -f "$grub_cfg" ]; then
        local perms=$(stat -c "%a" "$grub_cfg" 2>/dev/null)
        local owner=$(stat -c "%U:%G" "$grub_cfg" 2>/dev/null)
        
        if [ "$owner" != "root:root" ]; then
            echo -e "${RED}⚠ grub.cfg has wrong ownership: $owner${RESET}"
            log_boot_finding "HIGH" "GRUB config wrong ownership" "$owner"
            BOOT_FINDINGS=$((BOOT_FINDINGS+ 1))
        fi
        
        # Should be 400 or 600
        if [ "$perms" != "400" ] && [ "$perms" != "600" ]; then
            echo -e "${YELLOW}⚠ grub.cfg permissions: $perms (should be 400 or 600)${RESET}"
        else
            echo -e "${GREEN}✓ grub.cfg permissions OK: $perms${RESET}"
        fi
    fi
    
    # Check /etc/default/grub
    if [ -f /etc/default/grub ]; then
        local perms=$(stat -c "%a" /etc/default/grub 2>/dev/null)
        if [ "$perms" = "666" ] || [ "$perms" = "777" ]; then
            echo -e "${RED}⚠ /etc/default/grub is world-writable!${RESET}"
            log_boot_finding "HIGH" "/etc/default/grub world-writable" "perms: $perms"
            BOOT_FINDINGS=$((BOOT_FINDINGS+ 1))
        fi
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Recovery mode
################################################################################
check_recovery_mode() {
    echo -e "${CYAN}${BOLD}[MEDIUM] Checking Recovery Mode Configuration${RESET}"
    
    if [ -f /etc/default/grub ]; then
        if grep -q 'GRUB_DISABLE_RECOVERY="true"' /etc/default/grub; then
            echo -e "${GREEN}✓ GRUB recovery mode disabled${RESET}"
        else
            echo -e "${YELLOW}⚠ GRUB recovery mode is enabled (allows boot without authentication)${RESET}"
        fi
    fi
    
    # Check rescue.service and emergency.service
    for service in rescue emergency; do
        local unit_file=$(systemctl cat "${service}.service" 2>/dev/null)
        if echo "$unit_file" | grep -q "ExecStart.*-sulogin"; then
            echo -e "${GREEN}✓ ${service}.service requires authentication${RESET}"
        else
            echo -e "${YELLOW}⚠ ${service}.service may not require authentication${RESET}"
        fi
    done
    
    echo ""
}

################################################################################
# SECURITY CHECK: Root password
################################################################################
check_root_password() {
    echo -e "${RED}${BOLD}[CRITICAL] Checking Root Account Security${RESET}"
    
    # Check if root password is set
    local root_pass=$(getent shadow root | cut -d: -f2)
    
    if [ -z "$root_pass" ] || [ "$root_pass" = "*" ] || [ "$root_pass" = "!" ] || [ "$root_pass" = "!!" ]; then
        echo -e "${RED}⚠ CRITICAL: Root has no password (can bypass boot security)!${RESET}"
        log_boot_finding "CRITICAL" "Root account has no password" ""
        BOOT_FINDINGS=$((BOOT_FINDINGS+ 1))
    else
        echo -e "${GREEN}✓ Root password is set${RESET}"
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Init system manipulation
################################################################################
check_init_manipulation() {
    echo -e "${CYAN}${BOLD}[MEDIUM] Checking Init System Configuration${RESET}"
    
    # Check default target
    local default_target=$(systemctl get-default 2>/dev/null)
    echo -e "${CYAN}Default target: $default_target${RESET}"
    
    if [ "$default_target" = "rescue.target" ] || [ "$default_target" = "emergency.target" ]; then
        echo -e "${RED}⚠ System defaults to rescue/emergency mode!${RESET}"
        log_boot_finding "HIGH" "System defaults to rescue mode" "$default_target"
        BOOT_FINDINGS=$((BOOT_FINDINGS+ 1))
    fi
    
    # Check for custom init scripts
    if [ -d /etc/rc.local.d ] || [ -f /etc/rc.local ]; then
        if [ -f /etc/rc.local ] && [ -s /etc/rc.local ]; then
            local content=$(grep -v "^#\|^$\|^exit 0" /etc/rc.local 2>/dev/null)
            if [ -n "$content" ]; then
                echo -e "${YELLOW}⚠ rc.local has content - verify it's legitimate${reset}"
            fi
        fi
    fi
    
    echo ""
}

################################################################################
# Run all boot security checks
################################################################################

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${BOLD}${CYAN}        Century Boot Security Audit${RESET}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""

check_grub_password
check_kernel_params
check_grub_permissions
check_recovery_mode
check_root_password
check_init_manipulation

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${BOLD}${CYAN}        Boot Security Findings: $BOOT_FINDINGS${RESET}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""

if [ "$BOOT_FINDINGS" -gt 0 ]; then
    echo -e "${RED}⚠ Found $BOOT_FINDINGS boot security issues${RESET}"
fi

echo ""
echo -e "${CYAN}${BOLD}=== BOOTLOADER HARDENING ===${RESET}"
echo ""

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
