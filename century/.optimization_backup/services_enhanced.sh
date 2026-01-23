#!/bin/bash
################################################################################
# Century Scripts - Enhanced Service Management
# Identifies and disables non-critical and insecure services
# Version 2.0 - Refactored with comprehensive safety and logging
################################################################################

# Source common functions library
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common_functions.sh" || {
    echo "ERROR: Cannot load common functions library"
    exit 1
}

# Initialize module
MODULE_NAME="services"
init_logging "$MODULE_NAME"
readonly STATUS_LINE=10  # Line number in status.txt for this module

# Configuration
readonly SERVICES_LIST_FILE="${SCRIPT_DIR}/lists/non_critical_services.txt"

################################################################################
# Service Categories (from bigBrainStrat)
################################################################################

# Insecure network services that should never be running
declare -a INSECURE_SERVICES=(
    "telnet"
    "rsh-server"
    "rsh"
    "nis"
    "tftp"
    "talk"
    "inetd"
    "xinetd"
)

# Obsolete/dangerous services from bigBrainStrat
declare -a OBSOLETE_SERVICES=(
    "chargen-dgram"
    "chargen-stream"
    "daytime-dgram"
    "daytime-stream"
    "discard-dgram"
    "discard-stream"
    "echo-dgram"
    "echo-stream"
    "time-dgram"
    "time-stream"
    "finger"
)

# Optional services (disable if not needed)
declare -a OPTIONAL_SERVICES=(
    "avahi-daemon"
    "cups"
    "bluetooth"
    "isc-dhcp-server"
    "slapd"
    "nfs-server"
    "rpcbind"
    "bind9"
    "vsftpd"
    "dovecot"
    "postfix"
    "smbd"
    "snmpd"
    "rsync"
)

################################################################################
# Service Checking Functions
################################################################################

# Check if service exists
service_exists() {
    local service="$1"
    systemctl list-unit-files 2>/dev/null | grep -q "^${service}.service"
}

# Get service status
get_service_status() {
    local service="$1"
    
    if ! service_exists "$service"; then
        echo "not_installed"
        return
    fi
    
    local is_active=false
    local is_enabled=false
    
    systemctl is-active --quiet "$service" 2>/dev/null && is_active=true
    systemctl is-enabled --quiet "$service" 2>/dev/null && is_enabled=true
    
    if $is_active && $is_enabled; then
        echo "active_enabled"
        elif $is_active; then
        echo "active_disabled"
        elif $is_enabled; then
        echo "inactive_enabled"
    else
        echo "inactive_disabled"
    fi
}

# Disable and stop a service
disable_and_stop_service() {
    local service="$1"
    local reason="${2:-security}"
    local force="${3:-false}"
    
    log_info "Attempting to disable service: $service ($reason)"
    
    # Check if service exists
    if ! service_exists "$service"; then
        log_info "Service $service not installed"
        return 0
    fi
    
    # Get current status
    local status=$(get_service_status "$service")
    
    if [ "$status" = "inactive_disabled" ]; then
        log_info "Service $service already disabled and stopped"
        return 0
    fi
    
    # Ask for confirmation unless forced
    if [ "$force" != "true" ]; then
        if ! confirm_action "Disable service '$service'? ($reason)" y; then
            log_info "User skipped disabling $service"
            return 1
        fi
    fi
    
    # Stop service
    if systemctl stop "$service" >> "$CURRENT_LOG_FILE" 2>&1; then
        log_success "Stopped service: $service"
    else
        log_warning "Could not stop service: $service (may already be stopped)"
    fi
    
    # Disable service
    if systemctl disable "$service" >> "$CURRENT_LOG_FILE" 2>&1; then
        log_success "Disabled service: $service"
        log_action "SERVICE_DISABLED" "Disabled service: $service" "service=$service,reason=$reason"
        print_status "Disabled: $service" "success"
        return 0
    else
        log_error "Failed to disable service: $service"
        print_status "Failed: $service" "error"
        return 1
    fi
}

# Mask a service (stronger than disable)
mask_service() {
    local service="$1"
    local reason="${2:-security}"
    
    log_info "Masking service: $service ($reason)"
    
    if systemctl mask "$service" >> "$CURRENT_LOG_FILE" 2>&1; then
        log_success "Masked service: $service"
        log_action "SERVICE_MASKED" "Masked service: $service" "service=$service,reason=$reason"
        return 0
    else
        log_error "Failed to mask service: $service"
        return 1
    fi
}

################################################################################
# Main Checking Functions
################################################################################

# Check insecure services
check_insecure_services() {
    print_section "Checking Insecure Network Services"
    
    log_info "Scanning for insecure network services..."
    
    local found_count=0
    local disabled_count=0
    
    for service in "${INSECURE_SERVICES[@]}"; do
        local status=$(get_service_status "$service")
        
        if [ "$status" != "not_installed" ] && [ "$status" != "inactive_disabled" ]; then
            echo -e "  ${COLOR_BRIGHT_RED}→${FORMAT_RESET} ${FORMAT_BOLD}$service${FORMAT_RESET} is $status"
            log_finding "HIGH" "INSECURE_SERVICE" "Insecure service $service is $status" "service=$service,status=$status"
            found_count=$((found_count+ 1))
            
            # Attempt to disable
            if disable_and_stop_service "$service" "insecure service" false; then
                disabled_count=$((disabled_count+ 1))
            fi
        fi
    done
    
    if [ $found_count -eq 0 ]; then
        print_status "No insecure services found" "success"
        return 0
    else
        print_status "Found $found_count insecure service(s), disabled $disabled_count" "warning"
        return 0
    fi
}

# Check obsolete services
check_obsolete_services() {
    print_section "Checking Obsolete Services"
    
    log_info "Scanning for obsolete services..."
    
    local found_count=0
    local disabled_count=0
    
    for service in "${OBSOLETE_SERVICES[@]}"; do
        local status=$(get_service_status "$service")
        
        if [ "$status" != "not_installed" ] && [ "$status" != "inactive_disabled" ]; then
            echo -e "  ${COLOR_YELLOW}→${FORMAT_RESET} $service is $status"
            log_finding "MEDIUM" "OBSOLETE_SERVICE" "Obsolete service $service is $status" "service=$service,status=$status"
            found_count=$((found_count+ 1))
            
            # Attempt to disable
            if disable_and_stop_service "$service" "obsolete service" false; then
                disabled_count=$((disabled_count+ 1))
            fi
        fi
    done
    
    if [ $found_count -eq 0 ]; then
        print_status "No obsolete services found" "success"
        return 0
    else
        print_status "Found $found_count obsolete service(s), disabled $disabled_count" "warning"
        return 0
    fi
}

# Check optional services
check_optional_services() {
    print_section "Checking Optional Services"
    
    log_info "Scanning for optional services..."
    
    echo -e "${COLOR_CYAN}These services may be needed for specific functionality.${FORMAT_RESET}"
    echo -e "${COLOR_CYAN}Review each carefully before disabling.${FORMAT_RESET}"
    echo ""
    
    local found_count=0
    
    for service in "${OPTIONAL_SERVICES[@]}"; do
        local status=$(get_service_status "$service")
        
        if [ "$status" != "not_installed" ] && [ "$status" != "inactive_disabled" ]; then
            echo -e "  ${COLOR_BLUE}→${FORMAT_RESET} $service is $status"
            log_finding "LOW" "OPTIONAL_SERVICE" "Optional service $service is $status" "service=$service,status=$status"
            found_count=$((found_count+ 1))
            
            # Ask individually for optional services
            if confirm_action "Disable optional service '$service'?" n; then
                disable_and_stop_service "$service" "optional service" true
            fi
        fi
    done
    
    if [ $found_count -eq 0 ]; then
        print_status "No optional services found" "success"
    else
        print_status "Reviewed $found_count optional service(s)" "info"
    fi
    
    return 0
}

# Check services from custom list file
check_custom_services_list() {
    print_section "Checking Custom Services List"
    
    if [ ! -f "$SERVICES_LIST_FILE" ]; then
        log_warning "Services list file not found: $SERVICES_LIST_FILE"
        print_status "Services list file not found" "warning"
        return 1
    fi
    
    log_info "Loading services from: $SERVICES_LIST_FILE"
    
    local services_in_file=()
    while IFS= read -r line || [ -n "$line" ]; do
        # Skip empty lines and comments
        [ -z "$line" ] && continue
        [[ "$line" =~ ^# ]] && continue
        
        # Remove carriage returns and whitespace
        line=$(echo "$line" | tr -d '\r' | xargs)
        [ -n "$line" ] && services_in_file+=("$line")
    done < "$SERVICES_LIST_FILE"
    
    if [ ${#services_in_file[@]} -eq 0 ]; then
        log_info "No services listed in custom file"
        return 0
    fi
    
    log_info "Found ${#services_in_file[@]} services in custom list"
    
    for service in "${services_in_file[@]}"; do
        local status=$(get_service_status "$service")
        
        if [ "$status" = "not_installed" ]; then
            continue
        fi
        
        if [ "$status" != "inactive_disabled" ]; then
            echo -e "  ${COLOR_YELLOW}→${FORMAT_RESET} $service is $status"
            
            if confirm_action "Disable '$service' from custom list?" y; then
                disable_and_stop_service "$service" "custom list" true
            fi
        fi
    done
    
    return 0
}

# List all running services
list_running_services() {
    print_section "Currently Running Services"
    
    log_info "Listing all running services..."
    
    echo -e "${COLOR_CYAN}Active services on this system:${FORMAT_RESET}"
    echo ""
    
    # Get list of running services
    systemctl list-units --type=service --state=running --no-pager --no-legend | \
    awk '{print $1}' | \
    sed 's/.service$//' | \
    while read -r service; do
        echo -e "  ${COLOR_GREEN}●${FORMAT_RESET} $service"
    done
    
    echo ""
    log_info "Service listing complete"
}

# Check for services listening on suspicious ports
check_suspicious_ports() {
    print_section "Checking for Suspicious Ports"
    
    log_info "Scanning for services on suspicious ports..."
    
    # Common malicious ports
    local suspicious_ports=(1337 31337 4444 5555 6666 7777 8888 9999 12345 54321)
    local found_count=0
    
    for port in "${suspicious_ports[@]}"; do
        if netstat -tuln 2>/dev/null | grep -q ":$port "; then
            local service=$(netstat -tulnp 2>/dev/null | grep ":$port " | awk '{print $7}' | cut -d'/' -f2)
            echo -e "  ${COLOR_BRIGHT_RED}→${FORMAT_RESET} Port $port is open (service: $service)"
            log_finding "HIGH" "SUSPICIOUS_PORT" "Service listening on suspicious port $port" "port=$port,service=$service"
            found_count=$((found_count+ 1))
        fi
    done
    
    if [ $found_count -eq 0 ]; then
        print_status "No suspicious ports found" "success"
        return 0
    else
        print_status "Found $found_count suspicious port(s)" "error"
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
    print_banner "Service Management & Security" "$COLOR_BLUE"
    
    log_info "Starting service management module..."
    log_info "System: $(uname -n)"
    log_info "User: $PRIMARY_USER"
    
    # Safety warning
    echo -e "${COLOR_YELLOW}⚠ WARNING:${FORMAT_RESET} This module will identify and potentially disable services."
    echo -e "${COLOR_YELLOW}⚠${FORMAT_RESET} Disabling critical services can break system functionality."
    echo -e "${COLOR_YELLOW}⚠${FORMAT_RESET} Review each service carefully before confirming."
    echo ""
    
    if ! confirm_action "Continue with service security checks?" y; then
        log_info "User cancelled module execution"
        print_status "Module cancelled by user" "warning"
        exit 2
    fi
    
    # Run all checks
    local checks_run=0
    local checks_passed=0
    local issues_found=0
    
    # Check 1: Insecure services
    checks_run=$((checks_run+ 1))
    if check_insecure_services; then
        checks_passed=$((checks_passed+ 1))
    else
        issues_found=$((issues_found+ 1))
    fi
    
    # Check 2: Obsolete services
    checks_run=$((checks_run+ 1))
    if check_obsolete_services; then
        checks_passed=$((checks_passed+ 1))
    else
        issues_found=$((issues_found+ 1))
    fi
    
    # Check 3: Suspicious ports
    checks_run=$((checks_run+ 1))
    if check_suspicious_ports; then
        checks_passed=$((checks_passed+ 1))
    else
        issues_found=$((issues_found+ 1))
    fi
    
    # Check 4: Optional services (informational)
    checks_run=$((checks_run+ 1))
    check_optional_services
    checks_passed=$((checks_passed+ 1))
    
    # Check 5: Custom list (if available)
    checks_run=$((checks_run+ 1))
    check_custom_services_list
    checks_passed=$((checks_passed+ 1))
    
    # Optional: List all running services
    if confirm_action "Show all currently running services?" n; then
        list_running_services
    fi
    
    # Generate module summary
    print_section "Module Execution Summary" "$COLOR_CYAN"
    echo -e "  Checks Run:      $checks_run"
    echo -e "  Checks Passed:   ${COLOR_GREEN}$checks_passed${FORMAT_RESET}"
    echo -e "  Issues Found:    ${COLOR_YELLOW}$issues_found${FORMAT_RESET}"
    echo -e "  Services in Log: ${COLOR_CYAN}$(grep -c "SERVICE_DISABLED" "$CURRENT_LOG_FILE" 2>/dev/null || echo 0)${FORMAT_RESET}"
    echo ""
    
    # Update status
    if [ $issues_found -eq 0 ]; then
        log_success "Service management module completed successfully"
        status_success "$STATUS_LINE"
        print_status "Module completed successfully" "success"
    else
        log_warning "Service management module completed with issues"
        status_success "$STATUS_LINE"  # Still mark as success since it ran
        print_status "Module completed with warnings" "warning"
    fi
    
    # Generate report
    generate_summary_report "$MODULE_NAME"
    
    # Final message
    echo ""
    echo -e "${COLOR_CYAN}Service management complete.${FORMAT_RESET}"
    echo -e "${COLOR_CYAN}Review logs in: ${FORMAT_BOLD}$CURRENT_LOG_FILE${FORMAT_RESET}"
    echo ""
    
    exit 0
}

# Run main function
main "$@"
