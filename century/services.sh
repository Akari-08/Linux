#!/bin/bash
################################################################################
# Century Scripts - Comprehensive Service Management
# Consolidated from services.sh and services_enhanced.sh
# Optimized for CyberPatriot competitions with modern service detection
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Service Hardening${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""
echo -e "${cyan}Comprehensive service auditing and hardening for CyberPatriot${reset}"
echo ""

# Initialize counters
SERVICES_DISABLED=0
SERVICES_REMOVED=0
SERVICES_SKIPPED=0

################################################################################
# Enhanced Service Functions
################################################################################

# Check if service exists and get detailed status
get_service_status() {
    local service="$1"
    
    # Check if service file exists
    if ! systemctl list-unit-files "${service}.service" &>/dev/null 2>&1; then
        echo "not_installed"
        return
    fi
    
    # Get active and enabled status
    local is_active=false
    local is_enabled=false
    
    systemctl is-active --quiet "${service}.service" 2>/dev/null && is_active=true
    systemctl is-enabled --quiet "${service}.service" 2>/dev/null && is_enabled=true
    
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

# Disable service with comprehensive error handling
disable_service_safe() {
    local service="$1"
    local severity="$2"
    local auto="${3:-false}"
    
    local status=$(get_service_status "$service")
    
    # Skip if not installed
    if [ "$status" = "not_installed" ]; then
        echo -e "${dim}${service}: Not installed (skipping)${reset}"
        return 0
    fi
    
    # Skip if already disabled
    if [ "$status" = "inactive_disabled" ]; then
        echo -e "${dim}${service}: Already disabled${reset}"
        return 0
    fi
    
    # Display status
    case "$status" in
        "active_enabled")
            echo -e "${red}⚠ ${service}: RUNNING and ENABLED${reset}"
            ;;
        "active_disabled")
            echo -e "${yellow}${service}: Running but not enabled${reset}"
            ;;
        "inactive_enabled")
            echo -e "${yellow}${service}: Enabled but not running${reset}"
            ;;
    esac
    
    # Auto-disable critical services or prompt for others
    local should_disable=false
    if [ "$auto" = "true" ] || [ "$severity" = "CRITICAL" ]; then
        should_disable=true
        echo -e "  ${red}Auto-disabling ${severity} service${reset}"
    else
        if YN_prompt "  Disable and stop ${service}?" Y; then
            should_disable=true
        fi
    fi
    
    if [ "$should_disable" = "true" ]; then
        # Stop the service
        if systemctl stop "${service}.service" &>/dev/null; then
            echo -e "  ${green}✓ Stopped${reset}"
        else
            echo -e "  ${yellow}⚠ Could not stop (may already be stopped)${reset}"
        fi
        
        # Disable the service
        if systemctl disable "${service}.service" &>/dev/null; then
            echo -e "  ${green}✓ Disabled${reset}"
            ((SERVICES_DISABLED++))
            echo "$(date '+%Y-%m-%d %H:%M:%S') - Disabled: $service" >> "${LOGGING_DIR}/services_disabled.txt"
            
            # Mask critical services to prevent re-enabling
            if [ "$severity" = "CRITICAL" ]; then
                systemctl mask "${service}.service" &>/dev/null
                echo -e "  ${green}✓ Masked (cannot be re-enabled)${reset}"
            fi
            
            return 0
        else
            echo -e "  ${red}✗ Failed to disable${reset}"
            return 1
        fi
    else
        echo -e "  ${yellow}Skipped${reset}"
        ((SERVICES_SKIPPED++))
        return 2
    fi
}

# Remove service package entirely
remove_service_package() {
    local service="$1"
    local package="${2:-$service}"
    
    if YN_prompt "  Also remove package '${package}'?" N; then
        echo -e "  ${blue}Removing package...${reset}"
        if apt-get purge -y "$package" &>/dev/null; then
            echo -e "  ${green}✓ Package removed${reset}"
            ((SERVICES_REMOVED++))
            echo "$(date '+%Y-%m-%d %H:%M:%S') - Removed: $package" >> "${LOGGING_DIR}/services_removed.txt"
            return 0
        else
            echo -e "  ${yellow}⚠ Could not remove package${reset}"
            return 1
        fi
    fi
}

separator

################################################################################
# Service Categories (Organized by Risk Level)
################################################################################

echo -e "${red}${bold}[CRITICAL] Plain-Text Protocol Services${reset}"
echo -e "${cyan}These services transmit data without encryption${reset}"
echo ""

# CRITICAL - Plain text protocols (auto-disable)
declare -a CRITICAL_SERVICES=(
    "telnet"
    "rsh-server"
    "rsh"
    "rlogin"
    "rexec"
    "tftp"
    "ftp"
    "vsftpd"
)

for service in "${CRITICAL_SERVICES[@]}"; do
    disable_service_safe "$service" "CRITICAL" "true"
    echo ""
done

separator

echo -e "${red}${bold}[HIGH] Obsolete and Dangerous Services${reset}"
echo -e "${cyan}Outdated services that should never be running${reset}"
echo ""

# HIGH - Obsolete dangerous services
declare -a HIGH_RISK_SERVICES=(
    "nis"
    "rpcbind"
    "portmap"
    "inetd"
    "xinetd"
    "chargen"
    "daytime"
    "discard"
    "echo"
    "time"
    "finger"
    "talk"
    "ntalk"
)

for service in "${HIGH_RISK_SERVICES[@]}"; do
    disable_service_safe "$service" "HIGH"
    echo ""
done

separator

echo -e "${yellow}${bold}[MEDIUM] Optional Network Services${reset}"
echo -e "${cyan}Services that are often unnecessary in competitions${reset}"
echo ""

# MEDIUM - Optional services
declare -a MEDIUM_RISK_SERVICES=(
    "avahi-daemon"
    "cups"
    "cups-browsed"
    "bluetooth"
    "smbd"
    "nmbd"
    "samba"
    "nfs-server"
    "nfs-kernel-server"
    "rpc-statd"
    "snmpd"
    "snmptrapd"
)

for service in "${MEDIUM_RISK_SERVICES[@]}"; do
    disable_service_safe "$service" "MEDIUM"
    echo ""
done

separator

echo -e "${yellow}${bold}[LOW] Database and Application Services${reset}"
echo -e "${cyan}Review based on competition requirements${reset}"
echo ""

# LOW - Database/Application services (check requirements first)
declare -a LOW_RISK_SERVICES=(
    "mysql"
    "mysqld"
    "mariadb"
    "postgresql"
    "mongodb"
    "redis"
    "memcached"
    "apache2"
    "nginx"
    "dovecot"
    "postfix"
    "bind9"
    "named"
)

echo -e "${cyan}Review these based on your README requirements:${reset}"
echo ""

for service in "${LOW_RISK_SERVICES[@]}"; do
    status=$(get_service_status "$service")
    if [ "$status" != "not_installed" ]; then
        echo -e "${cyan}Found: ${service} (${status})${reset}"
        disable_service_safe "$service" "LOW"
        echo ""
    fi
done

separator

################################################################################
# External Services File Processing
################################################################################

SERVICES_FILE="${SCRIPT_DIR}/lists/non_critical_services.txt"

if [ -f "$SERVICES_FILE" ]; then
    echo -e "${blue}${bold}Processing Additional Services from List${reset}"
    echo -e "${cyan}Reading: ${SERVICES_FILE}${reset}"
    echo ""
    
    # Read and process file
    while IFS= read -r service || [ -n "$service" ]; do
        # Skip empty lines and comments
        [ -z "$service" ] && continue
        [[ "$service" =~ ^[[:space:]]*# ]] && continue
        
        # Trim whitespace
        service=$(echo "$service" | tr -d '\r' | xargs)
        [ -z "$service" ] && continue
        
        disable_service_safe "$service" "MEDIUM"
        echo ""
    done < "$SERVICES_FILE"
    
    separator
fi

################################################################################
# Service Enumeration and Discovery
################################################################################

echo -e "${cyan}${bold}[INFO] Running Service Enumeration${reset}"
echo -e "${cyan}Checking for running services...${reset}"
echo ""

# List all running services
echo -e "${cyan}Currently running services:${reset}"
running_services=$(systemctl list-units --type=service --state=running --no-pager --no-legend | awk '{print $1}' | sed 's/.service$//')

if [ -n "$running_services" ]; then
    echo "$running_services" | while read -r service; do
        # Skip essential system services
        case "$service" in
            systemd-*|dbus|cron|rsyslog|ssh|sshd|networkd|udev|getty*)
                continue
                ;;
        esac
        echo -e "  ${cyan}• ${service}${reset}"
    done
    
    echo ""
    total_running=$(echo "$running_services" | wc -l)
    echo -e "${cyan}Total running services: ${total_running}${reset}"
else
    echo -e "${green}✓ Minimal services running${reset}"
fi

echo ""
separator

################################################################################
# Network Service Detection
################################################################################

echo -e "${cyan}${bold}[INFO] Checking for Network Listeners${reset}"
echo -e "${cyan}Services listening on network ports...${reset}"
echo ""

if command_exists ss; then
    echo -e "${cyan}TCP Listeners:${reset}"
    ss -tlnp 2>/dev/null | grep LISTEN | awk '{print $4, $6}' | while read -r addr process; do
        echo -e "  ${cyan}${addr} -> ${process}${reset}"
    done
    echo ""
elif command_exists netstat; then
    echo -e "${cyan}TCP Listeners:${reset}"
    netstat -tlnp 2>/dev/null | grep LISTEN | awk '{print $4, $7}' | while read -r addr process; do
        echo -e "  ${cyan}${addr} -> ${process}${reset}"
    done
    echo ""
else
    echo -e "${yellow}⚠ No network tools available (ss or netstat)${reset}"
fi

separator

################################################################################
# Summary Report
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Service Hardening Summary${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

echo -e "${green}Services Disabled: ${SERVICES_DISABLED}${reset}"
echo -e "${green}Packages Removed: ${SERVICES_REMOVED}${reset}"
echo -e "${yellow}Services Skipped: ${SERVICES_SKIPPED}${reset}"
echo ""

if [ $SERVICES_DISABLED -gt 0 ]; then
    echo -e "${green}✓ System attack surface reduced${reset}"
fi

echo ""
echo -e "${cyan}Logs saved to:${reset}"
echo -e "  ${cyan}• ${LOGGING_DIR}/services_disabled.txt${reset}"
echo -e "  ${cyan}• ${LOGGING_DIR}/services_removed.txt${reset}"
echo ""

echo -e "${yellow}Next Steps:${reset}"
echo -e "  ${cyan}1. Review README for required services${reset}"
echo -e "  ${cyan}2. Re-enable any needed services${reset}"
echo -e "  ${cyan}3. Run 'systemctl list-units --type=service --state=running'${reset}"
echo -e "  ${cyan}4. Verify critical services (SSH, etc.) still work${reset}"
echo ""

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

exit 0
