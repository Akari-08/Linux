#!/bin/bash
################################################################################
# Century Scripts - Enhanced Hidden Users Detection and Removal
# Detects and removes unauthorized users with comprehensive safety checks
# Version 2.0 - Refactored with modular functions and enhanced logging
################################################################################

# Source common functions library
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common_functions.sh" || {
    echo "ERROR: Cannot load common functions library"
    exit 1
}

# Initialize module
MODULE_NAME="hidden_users"
init_logging "$MODULE_NAME"

# Module configuration
readonly STATUS_LINE=5  # Line number in status.txt for this module

################################################################################
# Main Functions
################################################################################

# Check for users with UID 0 (hidden root accounts)
check_uid_zero_users() {
    print_section "Checking for Hidden Root Accounts (UID 0)"
    
    log_info "Scanning for users with UID 0..."
    
    local found_users=()
    local found_count=0
    
    # Find users with UID 0 that aren't 'root'
    while IFS=: read -r username _ uid _; do
        if [ "$uid" = "0" ] && [ "$username" != "root" ]; then
            found_users+=("$username")
            found_count=$((found_count+ 1))
            log_finding "CRITICAL" "HIDDEN_ROOT_USER" "User '$username' has UID 0 (root privileges)" "username=$username,uid=0"
        fi
    done < /etc/passwd
    
    if [ $found_count -eq 0 ]; then
        print_status "No hidden root accounts found" "success"
        return 0
    fi
    
    # Display findings
    print_status "Found $found_count hidden root account(s)" "warning"
    for user in "${found_users[@]}"; do
        echo -e "  ${COLOR_BRIGHT_RED}→${FORMAT_RESET} $user"
    done
    echo ""
    
    # Offer to remove them
    if confirm_action "Remove all hidden root accounts?" y; then
        for user in "${found_users[@]}"; do
            remove_user "$user" "Hidden root account (UID 0)"
        done
        return 0
    else
        log_warning "User chose not to remove hidden root accounts"
        return 1
    fi
}

# Check for users with empty passwords
check_empty_passwords() {
    print_section "Checking for Empty Passwords"
    
    log_info "Scanning for users with empty passwords..."
    
    local empty_pass_users=()
    local found_count=0
    
    # Check /etc/shadow for empty password fields
    while IFS=: read -r username password _; do
        if [ -z "$password" ] || [ "$password" = "" ]; then
            empty_pass_users+=("$username")
            found_count=$((found_count+ 1))
            log_finding "CRITICAL" "EMPTY_PASSWORD" "User '$username' has an empty password" "username=$username"
        fi
    done < /etc/shadow
    
    if [ $found_count -eq 0 ]; then
        print_status "No users with empty passwords found" "success"
        return 0
    fi
    
    # Display findings
    print_status "Found $found_count user(s) with empty passwords" "error"
    for user in "${empty_pass_users[@]}"; do
        echo -e "  ${COLOR_BRIGHT_RED}→${FORMAT_RESET} $user"
    done
    echo ""
    
    # Offer to lock them
    if confirm_action "Lock all accounts with empty passwords?" y; then
        for user in "${empty_pass_users[@]}"; do
            if passwd -l "$user" >> "$CURRENT_LOG_FILE" 2>&1; then
                log_success "Locked account: $user"
                log_action "USER_LOCKED" "Locked user with empty password: $user" "username=$user"
                print_status "Locked: $user" "success"
            else
                log_error "Failed to lock account: $user"
                print_status "Failed to lock: $user" "error"
            fi
        done
        return 0
    else
        log_warning "User chose not to lock accounts with empty passwords"
        return 1
    fi
}

# Check for duplicate UIDs
check_duplicate_uids() {
    print_section "Checking for Duplicate UIDs"
    
    log_info "Scanning for duplicate UIDs..."
    
    local duplicate_uids=()
    
    # Find duplicate UIDs
    duplicate_uids=($(awk -F: '{print $3}' /etc/passwd | sort | uniq -d))
    
    if [ ${#duplicate_uids[@]} -eq 0 ]; then
        print_status "No duplicate UIDs found" "success"
        return 0
    fi
    
    # Display findings
    print_status "Found ${#duplicate_uids[@]} duplicate UID(s)" "warning"
    
    for uid in "${duplicate_uids[@]}"; do
        echo -e "\n${COLOR_YELLOW}UID $uid is used by:${FORMAT_RESET}"
        
        # List all users with this UID
        awk -F: -v uid="$uid" '$3 == uid {print "  → " $1}' /etc/passwd
        
        log_finding "HIGH" "DUPLICATE_UID" "Multiple users share UID $uid" "uid=$uid"
    done
    
    echo ""
    log_warning "Manual review required for duplicate UIDs"
    print_status "Manual review recommended" "warning"
    
    return 0
}

# Check for duplicate usernames
check_duplicate_usernames() {
    print_section "Checking for Duplicate Usernames"
    
    log_info "Scanning for duplicate usernames..."
    
    local duplicate_users=()
    
    # Find duplicate usernames
    duplicate_users=($(awk -F: '{print $1}' /etc/passwd | sort | uniq -d))
    
    if [ ${#duplicate_users[@]} -eq 0 ]; then
        print_status "No duplicate usernames found" "success"
        return 0
    fi
    
    # Display findings
    print_status "Found ${#duplicate_users[@]} duplicate username(s)" "error"
    
    for username in "${duplicate_users[@]}"; do
        echo -e "  ${COLOR_BRIGHT_RED}→${FORMAT_RESET} $username"
        log_finding "CRITICAL" "DUPLICATE_USERNAME" "Duplicate username: $username" "username=$username"
    done
    
    echo ""
    log_error "Duplicate usernames found - system integrity compromised"
    print_status "Critical issue - requires immediate attention" "error"
    
    return 1
}

# Check for users with unusual shells
check_unusual_shells() {
    print_section "Checking for Unusual Shells"
    
    log_info "Scanning for users with unusual shells..."
    
    local unusual_found=0
    
    # Standard shells pattern
    local standard_shells="bash|sh|dash|zsh|fish|nologin|false"
    
    while IFS=: read -r username _ _ _ _ _ shell; do
        # Skip if shell is empty or matches standard shells
        if [ -z "$shell" ]; then
            continue
        fi
        
        if ! echo "$shell" | grep -qE "/(${standard_shells})$"; then
            echo -e "  ${COLOR_YELLOW}→${FORMAT_RESET} User: $username, Shell: $shell"
            log_finding "MEDIUM" "UNUSUAL_SHELL" "User '$username' has unusual shell: $shell" "username=$username,shell=$shell"
            unusual_found=$((unusual_found+ 1))
        fi
    done < /etc/passwd
    
    if [ $unusual_found -eq 0 ]; then
        print_status "No users with unusual shells found" "success"
        return 0
    else
        print_status "Found $unusual_found user(s) with unusual shells" "warning"
        log_warning "Users with unusual shells require review"
        return 0
    fi
}

# Check for users without home directories
check_missing_home_dirs() {
    print_section "Checking for Missing Home Directories"
    
    log_info "Scanning for users with missing home directories..."
    
    local missing_count=0
    
    while IFS=: read -r username _ uid _ _ homedir _; do
        # Skip system users (UID < 1000)
        if [ "$uid" -lt 1000 ]; then
            continue
        fi
        
        # Check if home directory exists
        if [ ! -d "$homedir" ]; then
            echo -e "  ${COLOR_YELLOW}→${FORMAT_RESET} User: $username, Missing: $homedir"
            log_finding "MEDIUM" "MISSING_HOME_DIR" "User '$username' home directory missing: $homedir" "username=$username,homedir=$homedir"
            missing_count=$((missing_count+ 1))
        fi
    done < /etc/passwd
    
    if [ $missing_count -eq 0 ]; then
        print_status "All users have home directories" "success"
        return 0
    else
        print_status "Found $missing_count user(s) with missing home directories" "warning"
        return 0
    fi
}

# Check for users with non-standard home directories
check_unusual_home_dirs() {
    print_section "Checking for Unusual Home Directories"
    
    log_info "Scanning for users with unusual home directories..."
    
    local unusual_count=0
    
    while IFS=: read -r username _ uid _ _ homedir _; do
        # Skip system users (UID < 1000)
        if [ "$uid" -lt 1000 ]; then
            continue
        fi
        
        # Check if home directory is not in /home
        if [ "$homedir" != "/home/$username" ] && [ "$homedir" != "/root" ]; then
            echo -e "  ${COLOR_YELLOW}→${FORMAT_RESET} User: $username, Home: $homedir"
            log_finding "MEDIUM" "UNUSUAL_HOME_DIR" "User '$username' has unusual home directory: $homedir" "username=$username,homedir=$homedir"
            unusual_count=$((unusual_count+ 1))
        fi
    done < /etc/passwd
    
    if [ $unusual_count -eq 0 ]; then
        print_status "No unusual home directories found" "success"
        return 0
    else
        print_status "Found $unusual_count user(s) with unusual home directories" "warning"
        return 0
    fi
}

# Remove a user safely with confirmation
remove_user() {
    local username="$1"
    local reason="${2:-unauthorized user}"
    
    log_info "Preparing to remove user: $username ($reason)"
    
    # Backup passwd file before modification
    backup_file "/etc/passwd" "Before removing user $username"
    backup_file "/etc/shadow" "Before removing user $username"
    backup_file "/etc/group" "Before removing user $username"
    
    # Remove user
    if userdel -r "$username" >> "$CURRENT_LOG_FILE" 2>&1; then
        log_success "Successfully removed user: $username"
        log_action "USER_REMOVED" "Removed user: $username" "username=$username,reason=$reason"
        print_status "Removed user: $username" "success"
        return 0
    else
        log_error "Failed to remove user: $username"
        print_status "Failed to remove: $username" "error"
        return 1
    fi
}

################################################################################
# Main Execution
################################################################################

main() {
    # Check root access
    require_root
    
    # Print module header
    print_banner "Hidden Users Detection & Removal" "$COLOR_MAGENTA"
    
    log_info "Starting hidden users module..."
    log_info "System: $(uname -n)"
    log_info "User: $PRIMARY_USER"
    
    # Safety warning
    echo -e "${COLOR_YELLOW}⚠ WARNING:${FORMAT_RESET} This module will detect and potentially remove unauthorized user accounts."
    echo -e "${COLOR_YELLOW}⚠${FORMAT_RESET} Always review findings before removing accounts."
    echo ""
    
    if ! confirm_action "Continue with user account security checks?" y; then
        log_info "User cancelled module execution"
        print_status "Module cancelled by user" "warning"
        exit 2
    fi
    
    # Run all checks
    local checks_run=0
    local checks_passed=0
    local issues_found=0
    
    # Check 1: UID 0 users
    checks_run=$((checks_run+ 1))
    if check_uid_zero_users; then
        checks_passed=$((checks_passed+ 1))
    else
        issues_found=$((issues_found+ 1))
    fi
    
    # Check 2: Empty passwords
    checks_run=$((checks_run+ 1))
    if check_empty_passwords; then
        checks_passed=$((checks_passed+ 1))
    else
        issues_found=$((issues_found+ 1))
    fi
    
    # Check 3: Duplicate UIDs
    checks_run=$((checks_run+ 1))
    if check_duplicate_uids; then
        checks_passed=$((checks_passed+ 1))
    else
        issues_found=$((issues_found+ 1))
    fi
    
    # Check 4: Duplicate usernames
    checks_run=$((checks_run+ 1))
    if check_duplicate_usernames; then
        checks_passed=$((checks_passed+ 1))
    else
        issues_found=$((issues_found+ 1))
    fi
    
    # Check 5: Unusual shells
    checks_run=$((checks_run+ 1))
    if check_unusual_shells; then
        checks_passed=$((checks_passed+ 1))
    else
        issues_found=$((issues_found+ 1))
    fi
    
    # Check 6: Missing home directories
    checks_run=$((checks_run+ 1))
    if check_missing_home_dirs; then
        checks_passed=$((checks_passed+ 1))
    else
        issues_found=$((issues_found+ 1))
    fi
    
    # Check 7: Unusual home directories
    checks_run=$((checks_run+ 1))
    if check_unusual_home_dirs; then
        checks_passed=$((checks_passed+ 1))
    else
        issues_found=$((issues_found+ 1))
    fi
    
    # Generate module summary
    print_section "Module Execution Summary" "$COLOR_CYAN"
    echo -e "  Checks Run:    $checks_run"
    echo -e "  Checks Passed: ${COLOR_GREEN}$checks_passed${FORMAT_RESET}"
    echo -e "  Issues Found:  ${COLOR_YELLOW}$issues_found${FORMAT_RESET}"
    echo ""
    
    # Update status
    if [ $issues_found -eq 0 ]; then
        log_success "Hidden users module completed successfully"
        status_success "$STATUS_LINE"
        print_status "Module completed successfully" "success"
        generate_summary_report "$MODULE_NAME"
        exit 0
    else
        log_warning "Hidden users module completed with issues"
        status_success "$STATUS_LINE"  # Still mark as success since it ran
        print_status "Module completed with warnings" "warning"
        generate_summary_report "$MODULE_NAME"
        exit 0
    fi
}

# Run main function
main "$@"
