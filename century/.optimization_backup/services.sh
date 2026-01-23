#!/bin/bash
################################################################################
# Century Scripts - Service Management
# Disables non-critical and insecure services for CyberPatriot hardening
# Updated with comprehensive service checks and modern best practices
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

SERVICES_FILE="${CENTURY_ROOT}/lists/non_critical_services.txt"

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Service Hardening${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""
echo -e "${cyan}This script will disable non-critical and insecure services${reset}"
echo ""

################################################################################
# Process Services from File
################################################################################

if [ -f "$SERVICES_FILE" ]; then
    echo -e "${blue}Processing services from: ${SERVICES_FILE}${reset}"
    echo ""
    
    # Read file into array, handling both Unix and Windows line endings
    mapfile -t services < <(sed 's/\r$//' "$SERVICES_FILE" | grep -v "^#" | grep -v "^$")
    
    echo -e "${cyan}Found ${#services[@]} services to check${reset}"
    separator
    
    for service in "${services[@]}"; do
        # Skip empty lines and comments
        [ -z "$service" ] && continue
        [[ "$service" =~ ^# ]] && continue
        
        # Check if service exists
        if ! systemctl list-unit-files "${service}.service" &>/dev/null; then
            echo -e "${dim}${service}: Not installed (skipping)${reset}"
            continue
        fi
        
        # Check if service is active
        if systemctl is-active --quiet "${service}.service" 2>/dev/null; then
            echo -e "${red}⚠ ${service} is RUNNING${reset}"
            
            if YN_prompt "  Stop and purge ${service}?" N; then
                # Stop and disable first
                disable_service "$service"
                
                # Offer to purge the package
                echo -e "${blue}  Purging package ${service}...${reset}"
                if apt-get purge -y "$service" &>/dev/null; then
                    echo -e "${green}  ✓ ${service} has been purged${reset}"
                    echo "Purged: $service" >> "${LOGGING_DIR}/services_removed.txt"
                else
                    echo -e "${yellow}  ⚠ Could not purge ${service} (may not be a package)${reset}"
                fi
            else
                echo -e "${yellow}  Skipped ${service}${reset}"
            fi
        elif systemctl is-enabled --quiet "${service}.service" 2>/dev/null; then
            echo -e "${yellow}${service}: Enabled but not running${reset}"
            if YN_prompt "  Disable ${service}?" Y; then
                disable_service "$service"
            fi
        else
            echo -e "${dim}${service}: Already disabled${reset}"
        fi
        
        echo ""
    done
else
    echo -e "${yellow}Warning: Services file not found: ${SERVICES_FILE}${reset}"
    echo -e "${yellow}Continuing with hardcoded insecure services list...${reset}"
    echo ""
fi

separator

################################################################################
# Comprehensive Insecure Services Check (CyberPatriot Focus)
################################################################################

echo -e "${blue}${bold}Checking Comprehensive Insecure Services List${reset}"
echo -e "${cyan}Based on CyberPatriot competition requirements and security best practices${reset}"
echo ""

# Comprehensive list of insecure/unnecessary services
# Categorized for better understanding
declare -A SERVICE_CATEGORIES

# Network Services - Plain Text Protocols (CRITICAL)
SERVICE_CATEGORIES[CRITICAL_PLAINTEXT]="telnet rsh-server rsh-client rlogin tftp talk ntalk finger"

# Old Internet Services (CRITICAL)
SERVICE_CATEGORIES[CRITICAL_INETD]="inetd xinetd openbsd-inetd"

# Insecure RPC Services (HIGH)
SERVICE_CATEGORIES[HIGH_RPC]="nis ypserv ypbind rpc.yppasswdd rpc.ypupdated portmap rpcbind"

# Test/Debug Services (HIGH)
SERVICE_CATEGORIES[HIGH_TEST]="chargen-dgram chargen-stream daytime-dgram daytime-stream discard-dgram discard-stream echo-dgram echo-stream time-dgram time-stream"

# File Sharing (MEDIUM - May be needed)
SERVICE_CATEGORIES[MEDIUM_SHARING]="nfs-server nfs-kernel-server samba smbd nmbd vsftpd proftpd pure-ftpd"

# Network Discovery (MEDIUM)
SERVICE_CATEGORIES[MEDIUM_DISCOVERY]="avahi-daemon cups cups-browsed"

# Mail Services (MEDIUM - May be needed)
SERVICE_CATEGORIES[MEDIUM_MAIL]="sendmail postfix exim4 dovecot"

# Database Services (MEDIUM - May be needed)
SERVICE_CATEGORIES[MEDIUM_DATABASE]="mysql mariadb postgresql mongodb redis-server"

# Web Services (MEDIUM - May be needed)
SERVICE_CATEGORIES[MEDIUM_WEB]="apache2 nginx lighttpd"

# DNS/DHCP (MEDIUM - May be needed)
SERVICE_CATEGORIES[MEDIUM_NETSERV]="bind9 named isc-dhcp-server dhcpd dnsmasq"

# SNMP (MEDIUM)
SERVICE_CATEGORIES[MEDIUM_SNMP]="snmpd snmptrapd"

# Remote Access (LOW - Often needed but check)
SERVICE_CATEGORIES[LOW_REMOTE]="vnc4server vncserver xrdp"

# Sync Services (LOW)
SERVICE_CATEGORIES[LOW_SYNC]="rsync rsyncd"

# Process each category
for category in "${!SERVICE_CATEGORIES[@]}"; do
    # Extract severity from category name
    severity="${category%%_*}"
    category_name="${category#*_}"
    
    # Color based on severity
    case "$severity" in
        CRITICAL) severity_color="$red" ;;
        HIGH) severity_color="$bright_red" ;;
        MEDIUM) severity_color="$yellow" ;;
        LOW) severity_color="$cyan" ;;
        *) severity_color="$white" ;;
    esac
    
    echo -e "${severity_color}${bold}[$severity] ${category_name} Services${reset}"
    
    # Convert space-separated services to array
    IFS=' ' read -ra category_services <<< "${SERVICE_CATEGORIES[$category]}"
    
    local_count=0
    for service in "${category_services[@]}"; do
        # Check if service exists
        if systemctl list-unit-files "${service}.service" &>/dev/null 2>&1 || \
           systemctl list-units --all "${service}.service" &>/dev/null 2>&1; then
            
            is_active=$(systemctl is-active "${service}.service" 2>/dev/null || echo "inactive")
            is_enabled=$(systemctl is-enabled "${service}.service" 2>/dev/null || echo "disabled")
            
            if [ "$is_active" = "active" ] || [ "$is_enabled" = "enabled" ]; then
                echo -e "  ${severity_color}⚠ ${service}${reset} [Active: $is_active, Enabled: $is_enabled]"
                local_count=$((local_count+ 1))
                
                # Auto-disable CRITICAL services, prompt for others
                if [ "$severity" = "CRITICAL" ]; then
                    if YN_prompt "    CRITICAL: Disable ${service} immediately?" Y; then
                        disable_service "$service"
                        echo "CRITICAL: Disabled $service" >> "${LOGGING_DIR}/services_disabled.txt"
                    fi
                elif [ "$severity" = "HIGH" ]; then
                    if YN_prompt "    HIGH RISK: Disable ${service}?" Y; then
                        disable_service "$service"
                        echo "HIGH: Disabled $service" >> "${LOGGING_DIR}/services_disabled.txt"
                    fi
                else
                    if YN_prompt "    Disable ${service}?" N; then
                        disable_service "$service"
                        echo "$severity: Disabled $service" >> "${LOGGING_DIR}/services_disabled.txt"
                    fi
                fi
            fi
        fi
    done
    
    if [ $local_count -eq 0 ]; then
        echo -e "  ${green}✓ No services in this category are running${reset}"
    fi
    echo ""
done

separator

################################################################################
# Summary and Recommendations
################################################################################

echo -e "${green}${bold}Service Hardening Complete${reset}"
echo ""

if [ -f "${LOGGING_DIR}/services_disabled.txt" ]; then
    disabled_count=$(wc -l < "${LOGGING_DIR}/services_disabled.txt")
    echo -e "${cyan}Services modified: ${disabled_count}${reset}"
    echo -e "${cyan}Details saved to: ${LOGGING_DIR}/services_disabled.txt${reset}"
fi

if [ -f "${LOGGING_DIR}/services_removed.txt" ]; then
    removed_count=$(wc -l < "${LOGGING_DIR}/services_removed.txt")
    echo -e "${cyan}Packages purged: ${removed_count}${reset}"
    echo -e "${cyan}Details saved to: ${LOGGING_DIR}/services_removed.txt${reset}"
fi

echo ""
echo -e "${yellow}Next Steps:${reset}"
echo -e "  1. Review remaining active services with: systemctl list-units --type=service --state=active"
echo -e "  2. Check for services listening on network ports: ss -tulpn"
echo -e "  3. Verify no unexpected services restart on reboot: systemctl list-unit-files --state=enabled"
echo -e "  4. Configure firewall to block unused ports (run ufw.sh)"

status_success 10

echo ""
echo -e "${green}✓ Service management completed successfully${reset}"
exit 0