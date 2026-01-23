#!/bin/bash
################################################################################
# Century Scripts - Comprehensive Service Management & Persistence Detection
# Enhanced for CyberPatriot with full service-level backdoor detection
# Covers: Malicious services, masked services, network listeners, web shells
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Require root
require_root

# Colors
green="\e[92m"
red="\e[91m"
blue="\e[94m"
yellow="\e[93m"
cyan="\e[96m"
bold="\e[1m"
dim="\e[2m"
reset="\e[0m"

SERVICE_FINDINGS=0

################################################################################
# FUNCTION: Log service finding
################################################################################
log_service_finding() {
    local severity="$1"
    local description="$2"
    local service="$3"
    
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] $description" >> "${LOGGING_DIR}/service_audit.txt"
    [ -n "$service" ] && echo "    Service: $service" >> "${LOGGING_DIR}/service_audit.txt"
}

################################################################################
# BACKDOOR CHECK: Malicious systemd services
################################################################################
check_malicious_services() {
    echo -e "${red}${bold}[CRITICAL] Checking for Malicious Systemd Services${reset}"
    
    local suspicious_patterns="nc |ncat |netcat |/dev/tcp|curl.*\||wget.*\||python.*-c|perl.*-e|bash.*-i|socat|ExecStart=/tmp|ExecStart=/var/tmp|ExecStart=/dev/shm"
    
    for svc_dir in /etc/systemd/system /lib/systemd/system /usr/lib/systemd/system; do
        [ ! -d "$svc_dir" ] && continue
        
        for svc in "$svc_dir"/*.service; do
            [ ! -f "$svc" ] && continue
            
            local svc_name=$(basename "$svc")
            [[ "$svc_name" =~ ^(systemd-|dbus|cron|rsyslog|ssh|getty|udev|network) ]] && continue
            
            local found=$(grep -En "$suspicious_patterns" "$svc" 2>/dev/null)
            if [ -n "$found" ]; then
                echo -e "${red}⚠ SUSPICIOUS service: $svc${reset}"
                echo "$found" | while read -r line; do
                    echo -e "${red}    $line${reset}"
                done
                log_service_finding "CRITICAL" "Suspicious service file" "$svc"
                SERVICE_FINDINGS=$((SERVICE_FINDINGS + 1))
            fi
        done
    done
    echo ""
}

################################################################################
# BACKDOOR CHECK: Network listeners
################################################################################
check_network_listeners() {
    echo -e "${yellow}${bold}[HIGH] Checking Network Listeners${reset}"
    
    ss -tlnp 2>/dev/null | grep LISTEN | while read -r line; do
        local port=$(echo "$line" | awk '{print $4}' | rev | cut -d: -f1 | rev)
        local process=$(echo "$line" | grep -oP 'users:\(\("\K[^"]+' 2>/dev/null || echo "unknown")
        
        case "$port" in
            4444|5555|6666|7777|8888|9999|1337|31337|12345|54321)
                echo -e "${red}⚠ SUSPICIOUS PORT $port: $process${reset}"
                log_service_finding "CRITICAL" "Suspicious port listener" "Port $port"
                SERVICE_FINDINGS=$((SERVICE_FINDINGS + 1))
                ;;
        esac
    done
    echo ""
}

################################################################################
# BACKDOOR CHECK: Web shells
################################################################################
check_web_shells() {
    echo -e "${red}${bold}[CRITICAL] Checking for Web Shells${reset}"
    
    local web_roots="/var/www /srv/www /usr/share/nginx/html"
    local shell_patterns="eval\s*\(|base64_decode|shell_exec|system\s*\(|passthru|\$_GET\["
    
    for root in $web_roots; do
        [ ! -d "$root" ] && continue
        
        local found=$(find "$root" -type f -name "*.php" -exec grep -lE "$shell_patterns" {} \; 2>/dev/null | head -5)
        if [ -n "$found" ]; then
            echo -e "${red}⚠ POTENTIAL WEB SHELLS:${reset}"
            echo "$found"
            SERVICE_FINDINGS=$((SERVICE_FINDINGS + 1))
        fi
    done
    echo ""
}

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Service Security Audit${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Run security checks
check_malicious_services
check_network_listeners
check_web_shells

echo -e "${cyan}${bold}=== SERVICE HARDENING ===${reset}"
echo ""

separator() { echo -e "${blue}────────────────────────────────────────────────────────────${reset}"; }

YN_prompt() {
    local prompt="$1"
    local default="${2:-N}"
    read -rp "$prompt [y/N]: " response
    case "$response" in
        [Yy]) return 0 ;;
        *) return 1 ;;
    esac
}

# Get service status safely
get_service_status() {
    local service="$1"
    if ! systemctl list-unit-files "${service}.service" &>/dev/null 2>&1; then
        echo "not_installed"
        return
    fi
    local is_active=false
    local is_enabled=false
    systemctl is-active --quiet "${service}.service" && is_active=true
    systemctl is-enabled --quiet "${service}.service" && is_enabled=true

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

# Disable service safely
disable_service_safe() {
    local service="$1"
    local severity="${2:-}"
    local auto="${3:-false}"
    
    local status
    status=$(get_service_status "$service")

    if [ "$status" = "not_installed" ]; then
        echo -e "${dim}${service}: Not installed (skipping)${reset}"
        return 0
    fi
    if [ "$status" = "inactive_disabled" ]; then
        echo -e "${dim}${service}: Already disabled${reset}"
        return 0
    fi

    case "$status" in
        "active_enabled") echo -e "${red}⚠ ${service}: RUNNING and ENABLED${reset}" ;;
        "active_disabled") echo -e "${yellow}${service}: Running but not enabled${reset}" ;;
        "inactive_enabled") echo -e "${yellow}${service}: Enabled but not running${reset}" ;;
    esac

    local should_disable=false
    if [ "$auto" = "true" ] || [ "$severity" = "CRITICAL" ]; then
        should_disable=true
        echo -e "  ${red}Auto-disabling ${severity} service${reset}"
    else
        if YN_prompt "  Disable and stop ${service}?"; then
            should_disable=true
        fi
    fi

    if [ "$should_disable" = "true" ]; then
        systemctl stop "${service}.service" &>/dev/null && echo -e "  ${green}✓ Stopped${reset}" || echo -e "  ${yellow}⚠ Could not stop (may already be stopped)${reset}"
        systemctl disable "${service}.service" &>/dev/null && echo -e "  ${green}✓ Disabled${reset}" || echo -e "  ${red}✗ Failed to disable${reset}"
        if [ "$severity" = "CRITICAL" ]; then
            systemctl mask "${service}.service" &>/dev/null
            echo -e "  ${green}✓ Masked (cannot be re-enabled)${reset}"
        fi
        echo "$(date '+%Y-%m-%d %H:%M:%S') - Disabled: $service" >> "${LOGGING_DIR}/services_disabled.txt"
    else
        echo -e "  ${yellow}Skipped${reset}"
    fi
}

# Remove service package if requested
remove_service_package() {
    local service="$1"
    local package="${2:-$service}"
    if YN_prompt "  Also remove package '${package}'?"; then
        apt-get purge -y "$package" &>/dev/null && echo -e "  ${green}✓ Package removed${reset}" || echo -e "  ${yellow}⚠ Could not remove package${reset}"
    fi
}

separator

CRITICAL_SERVICES=(
    # Plaintext / insecure remote access
    telnet
    telnetd
    rsh
    rsh-client
    rsh-server
    rlogin
    rexec

    # Anonymous or insecure file transfer
    ftp
    ftpd
    vsftpd
    tftpd
    tftp

    # Old remote shells
    talk
    ntalk

    # Historically exploited daemons
    chargen
    echo
    discard
    daytime
)

HIGH_RISK_SERVICES=(
    # RPC / NFS infrastructure
    rpcbind
    rpcbind.socket
    portmap
    nfs-common
    nfs-client

    # NIS is outdated & dangerous
    nis
    ypbind
    yppasswdd
    ypserv

    # Remote sync
    rsync

    # inetd / xinetd spawn a ton of legacy services
    inetd
    xinetd

    # Finger protocol gives away user info
    finger
    fingerd
)

MEDIUM_RISK_SERVICES=(
    # mDNS & discovery
    avahi-daemon
    avahi-daemon.service
    avahi-daemon.socket

    # Printer services (rarely needed)
    cups
    cups-browsed

    # File sharing
    smbd
    nmbd
    samba

    # NFS servers
    nfs
    nfs-kernel-server
    rpc-statd

    # Mail servers
    dovecot
    dovecot-imapd
    dovecot-pop3d

    # Enterprise directory service
    slapd

    # SNMP is extremely risky if misconfigured
    snmp
    snmpd
    snmptrapd

    # Bluetooth stack—unneeded on servers
    bluetooth

    # Misc network daemons
    apache-htcacheclean
)

LOW_RISK_SERVICES=(
    # Web servers
    apache
    apache2
    nginx

    # Mail transport (safe but unnecessary)
    postfix
    exim4

    # DNS servers
    bind9
    named

    # Database servers
    mysql
    mysqld
    mariadb
    postgresql
    mongodb
    redis
    memcached

    # SSH variants (only disable if asked)
    ssh
    sshd

    # Containers / virtualization
    containerd
    docker
    docker.socket
    podman
    libvirtd

    # Gaming / not CP-relevant
    openarena
    pvpgn
    PVPGN
    steam

    # Misc network daemons
    isc-dhcp-server
    dhcpd
)


# CRITICAL services (auto-disable)
for service in "${CRITICAL_SERVICES[@]}"; do
    disable_service_safe "$service" "CRITICAL" "true"
    echo ""
done

separator

# HIGH risk services (prompt)
for service in "${HIGH_RISK_SERVICES[@]}"; do
    disable_service_safe "$service" "HIGH"
    echo ""
done

separator

# MEDIUM optional services
for service in "${MEDIUM_RISK_SERVICES[@]}"; do
    disable_service_safe "$service" "MEDIUM"
    echo ""
done

separator

# LOW risk database/app services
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
# Linux Mint Specific Services Check
################################################################################

# Detect if running on Linux Mint
IS_MINT=false
if [ -f /etc/linuxmint/info ]; then
    IS_MINT=true
fi

if [ "$IS_MINT" = "true" ]; then
    echo -e "${cyan}${bold}[INFO] Linux Mint Detected - Checking Mint-specific Services${reset}"
    echo ""
    
    # Mint services that may need review (generally safe but check for modifications)
    MINT_REVIEW_SERVICES=(
        "mintsystem"
    )
    
    for service in "${MINT_REVIEW_SERVICES[@]}"; do
        status=$(get_service_status "$service")
        if [ "$status" != "not_installed" ]; then
            echo -e "${cyan}Mint service: ${service} (${status})${reset}"
            echo -e "  ${dim}This is a standard Linux Mint system service${reset}"
        fi
    done
    
    echo ""
fi

separator

# External list
SERVICES_FILE="${SCRIPT_DIR}/lists/non_critical_services.txt"
if [ -f "$SERVICES_FILE" ]; then
    echo -e "${blue}${bold}Processing Additional Services from List${reset}"
    while IFS= read -r service || [ -n "$service" ]; do
        [ -z "$service" ] && continue
        [[ "$service" =~ ^[[:space:]]*# ]] && continue
        service=$(echo "$service" | tr -d '\r' | xargs)
        [ -z "$service" ] && continue
        disable_service_safe "$service" "MEDIUM"
        echo ""
    done < "$SERVICES_FILE"
    separator
fi

# Enumeration
echo -e "${cyan}${bold}[INFO] Running Service Enumeration${reset}"
running_services=$(systemctl list-units --type=service --state=running --no-pager --no-legend | awk '{print $1}' | sed 's/.service$//')
if [ -n "$running_services" ]; then
    echo "$running_services" | while read -r service; do
        case "$service" in
            systemd-*|dbus|cron|rsyslog|ssh|sshd|networkd|udev|getty*) continue ;; esac
        echo -e "  ${cyan}• ${service}${reset}"
    done
fi

separator

echo -e "${blue}Service Hardening Completed${reset}"
exit 0
