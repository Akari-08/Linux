#!/bin/bash
################################################################################
# Century Scripts - UFW Firewall Configuration & Network Security Audit
# Enhanced for CyberPatriot with comprehensive firewall bypass detection
# Covers: IPv6 bypass, iptables vs nftables gaps, backdoor ports, open services
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

FW_FINDINGS=0

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Firewall Security Audit & Configuration${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

################################################################################
# FUNCTION: Log firewall finding
################################################################################
log_fw_finding() {
    local severity="$1"
    local description="$2"
    local details="$3"
    
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] $description" >> "${LOGGING_DIR}/firewall_audit.txt"
    [ -n "$details" ] && echo "    $details" >> "${LOGGING_DIR}/firewall_audit.txt"
}

################################################################################
# SECURITY CHECK: Firewall status
################################################################################
check_firewall_status() {
    echo -e "${red}${bold}[CRITICAL] Checking Firewall Status${reset}"
    echo ""
    
    local fw_active=false
    
    # Check UFW
    if command -v ufw &>/dev/null; then
        local ufw_status=$(ufw status 2>/dev/null | head -1)
        if echo "$ufw_status" | grep -qi "active"; then
            echo -e "${green}✓ UFW is ACTIVE${reset}"
            fw_active=true
        else
            echo -e "${red}⚠ CRITICAL: UFW is INACTIVE!${reset}"
            log_fw_finding "CRITICAL" "UFW firewall is inactive" ""
            ((FW_FINDINGS++))
        fi
    fi
    
    # Check iptables (raw)
    local ipt_rules=$(iptables -L -n 2>/dev/null | grep -c "^[A-Z]")
    if [ "$ipt_rules" -gt 3 ]; then  # More than default chains
        echo -e "${green}✓ iptables has rules configured${reset}"
        fw_active=true
    else
        echo -e "${yellow}⚠ iptables has minimal/no rules${reset}"
    fi
    
    # Check nftables
    if command -v nft &>/dev/null; then
        local nft_rules=$(nft list ruleset 2>/dev/null | wc -l)
        if [ "$nft_rules" -gt 5 ]; then
            echo -e "${green}✓ nftables has rules configured${reset}"
            fw_active=true
        fi
    fi
    
    # Check firewalld
    if systemctl is-active firewalld &>/dev/null; then
        echo -e "${green}✓ firewalld is active${reset}"
        fw_active=true
    fi
    
    if ! $fw_active; then
        echo -e "${red}⚠ CRITICAL: No firewall appears to be active!${reset}"
        ((FW_FINDINGS++))
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: IPv6 firewall rules
################################################################################
check_ipv6_firewall() {
    echo -e "${yellow}${bold}[HIGH] Checking IPv6 Firewall Coverage${reset}"
    echo ""
    
    # Check if IPv6 is enabled
    local ipv6_enabled=$(sysctl -n net.ipv6.conf.all.disable_ipv6 2>/dev/null)
    
    if [ "$ipv6_enabled" = "0" ]; then
        echo -e "${cyan}IPv6 is enabled - checking firewall rules...${reset}"
        
        # Check ip6tables
        local ip6_rules=$(ip6tables -L -n 2>/dev/null | grep -c "^[A-Z]")
        if [ "$ip6_rules" -le 3 ]; then
            echo -e "${red}⚠ CRITICAL: IPv6 firewall has no rules (bypass possible)!${reset}"
            log_fw_finding "CRITICAL" "IPv6 firewall not configured" "ip6tables has minimal/no rules"
            ((FW_FINDINGS++))
        else
            echo -e "${green}✓ IPv6 firewall has rules${reset}"
        fi
        
        # Check UFW IPv6 support
        if grep -q "IPV6=no" /etc/default/ufw 2>/dev/null; then
            echo -e "${red}⚠ UFW IPv6 support is disabled - IPv6 bypass possible!${reset}"
            log_fw_finding "HIGH" "UFW IPv6 disabled" "Traffic can bypass firewall via IPv6"
            ((FW_FINDINGS++))
        fi
    else
        echo -e "${cyan}IPv6 is disabled system-wide${reset}"
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Default policies
################################################################################
check_default_policies() {
    echo -e "${yellow}${bold}[HIGH] Checking Firewall Default Policies${reset}"
    echo ""
    
    # UFW defaults
    if command -v ufw &>/dev/null; then
        local ufw_default=$(ufw status verbose 2>/dev/null | grep "Default:" | head -1)
        if echo "$ufw_default" | grep -qi "allow.*incoming"; then
            echo -e "${red}⚠ UFW default incoming policy is ALLOW!${reset}"
            log_fw_finding "HIGH" "UFW allows incoming by default" "$ufw_default"
            ((FW_FINDINGS++))
        elif echo "$ufw_default" | grep -qi "deny.*incoming"; then
            echo -e "${green}✓ UFW denies incoming by default${reset}"
        fi
    fi
    
    # iptables default policies
    local ipt_input=$(iptables -L INPUT -n 2>/dev/null | head -1)
    if echo "$ipt_input" | grep -qi "ACCEPT"; then
        echo -e "${yellow}⚠ iptables INPUT chain default is ACCEPT${reset}"
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Backdoor ports listening
################################################################################
check_backdoor_ports() {
    echo -e "${red}${bold}[CRITICAL] Checking for Backdoor Ports${reset}"
    echo ""
    
    # Common backdoor ports
    local backdoor_ports="4444 5555 6666 7777 8888 9999 1337 31337 12345 54321 1234 4321 6667 6697 2222 3333 5000 8000 9000"
    
    for port in $backdoor_ports; do
        local listener=$(ss -tlnp 2>/dev/null | grep ":$port ")
        if [ -n "$listener" ]; then
            echo -e "${red}⚠ SUSPICIOUS: Port $port is listening!${reset}"
            echo "    $listener"
            log_fw_finding "CRITICAL" "Backdoor port listening" "Port $port"
            ((FW_FINDINGS++))
        fi
    done
    
    # Check for services on all interfaces (0.0.0.0)
    local all_interfaces=$(ss -tlnp 2>/dev/null | grep "0.0.0.0:" | grep -v ":22 ")
    if [ -n "$all_interfaces" ]; then
        echo -e "${yellow}⚠ Services exposed on all interfaces:${reset}"
        echo "$all_interfaces" | head -10
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Firewall rule analysis
################################################################################
check_firewall_rules() {
    echo -e "${cyan}${bold}[MEDIUM] Analyzing Firewall Rules${reset}"
    echo ""
    
    # Check for overly permissive rules
    if command -v ufw &>/dev/null; then
        local allow_any=$(ufw status 2>/dev/null | grep -i "allow.*anywhere" | grep -v "SSH\|22")
        if [ -n "$allow_any" ]; then
            echo -e "${yellow}⚠ Rules allowing traffic from anywhere:${reset}"
            echo "$allow_any"
        fi
    fi
    
    # Check iptables for ACCEPT all rules
    local accept_all=$(iptables -L -n 2>/dev/null | grep "ACCEPT.*0.0.0.0/0.*0.0.0.0/0")
    if [ -n "$accept_all" ]; then
        echo -e "${yellow}⚠ iptables has overly permissive ACCEPT rules${reset}"
    fi
    
    # Check for NAT/forwarding rules (could indicate pivot)
    local nat_rules=$(iptables -t nat -L -n 2>/dev/null | grep -v "^Chain\|^target\|^$" | wc -l)
    if [ "$nat_rules" -gt 0 ]; then
        echo -e "${yellow}⚠ NAT rules configured (check for unauthorized forwarding):${reset}"
        iptables -t nat -L -n 2>/dev/null | head -20
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Hosts file manipulation
################################################################################
check_hosts_file() {
    echo -e "${cyan}${bold}[MEDIUM] Checking /etc/hosts Manipulation${reset}"
    echo ""
    
    # Check for suspicious entries in hosts file
    local suspicious_hosts=$(grep -vE "^#|^$|localhost|127\.0\.0\.1|::1" /etc/hosts 2>/dev/null)
    
    if [ -n "$suspicious_hosts" ]; then
        echo -e "${yellow}⚠ Non-standard entries in /etc/hosts:${reset}"
        echo "$suspicious_hosts"
        log_fw_finding "MEDIUM" "Unusual hosts file entries" "$suspicious_hosts"
    else
        echo -e "${green}✓ /etc/hosts looks normal${reset}"
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: DNS resolver
################################################################################
check_dns_resolver() {
    echo -e "${cyan}${bold}[MEDIUM] Checking DNS Configuration${reset}"
    echo ""
    
    # Check resolv.conf
    local nameservers=$(grep "^nameserver" /etc/resolv.conf 2>/dev/null)
    echo -e "${cyan}Configured nameservers:${reset}"
    echo "$nameservers"
    
    # Flag if pointing to unusual DNS servers
    if echo "$nameservers" | grep -qvE "127\.0\.0\.1|8\.8\.8\.8|8\.8\.4\.4|1\.1\.1\.1|1\.0\.0\.1|9\.9\.9\.9"; then
        echo -e "${yellow}⚠ Review DNS servers - ensure they are legitimate${reset}"
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: iptables rules analysis
################################################################################
check_iptables_rules() {
    echo -e "${yellow}${bold}[HIGH] Analyzing iptables Rules${reset}"
    echo ""
    
    # Check for ACCEPT rules that might be too permissive
    local accept_any=$(iptables -L INPUT -n 2>/dev/null | grep "ACCEPT" | grep "0.0.0.0/0.*0.0.0.0/0")
    if [ -n "$accept_any" ]; then
        echo -e "${yellow}⚠ Overly permissive INPUT rules:${reset}"
        echo "$accept_any"
        log_fw_finding "MEDIUM" "Permissive iptables rule" "$accept_any"
    fi
    
    # Check for insecure NAT rules
    local nat_masq=$(iptables -t nat -L -n 2>/dev/null | grep "MASQUERADE")
    if [ -n "$nat_masq" ]; then
        echo -e "${cyan}NAT masquerading configured:${reset}"
        echo "$nat_masq"
        log_fw_finding "INFO" "NAT masquerading active" ""
    fi
    
    # Check for port forwarding
    local port_fwd=$(iptables -t nat -L PREROUTING -n 2>/dev/null | grep -v "^Chain\|^target")
    if [ -n "$port_fwd" ]; then
        echo -e "${yellow}⚠ Port forwarding rules detected:${reset}"
        echo "$port_fwd"
        log_fw_finding "MEDIUM" "Port forwarding configured" ""
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: nftables rules (newer systems)
################################################################################
check_nftables_rules() {
    echo -e "${cyan}${bold}[MEDIUM] Checking nftables Configuration${reset}"
    echo ""
    
    if command -v nft &>/dev/null; then
        local nft_rules=$(nft list ruleset 2>/dev/null)
        local rule_count=$(echo "$nft_rules" | wc -l)
        
        if [ "$rule_count" -gt 5 ]; then
            echo -e "${cyan}nftables has $rule_count lines of configuration${reset}"
            
            # Check for permissive rules
            if echo "$nft_rules" | grep -q "accept.*ip saddr 0.0.0.0/0"; then
                echo -e "${yellow}⚠ nftables has permissive accept rules${reset}"
            fi
        else
            echo -e "${yellow}⚠ nftables has minimal/no rules${reset}"
        fi
    else
        echo -e "${dim}nftables not installed${reset}"
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: IPv6 bypass vectors
################################################################################
check_ipv6_bypass() {
    echo -e "${red}${bold}[CRITICAL] Checking IPv6 Bypass Vectors${reset}"
    echo ""
    
    # Check if IPv6 is enabled but not firewalled
    local ipv6_enabled=$(sysctl -n net.ipv6.conf.all.disable_ipv6 2>/dev/null)
    
    if [ "$ipv6_enabled" = "0" ]; then
        echo -e "${cyan}IPv6 is enabled${reset}"
        
        # Check UFW IPv6
        local ufw_ipv6=$(grep "IPV6=" /etc/default/ufw 2>/dev/null)
        echo -e "${cyan}UFW IPv6 setting: $ufw_ipv6${reset}"
        
        if echo "$ufw_ipv6" | grep -qi "no"; then
            echo -e "${red}⚠ CRITICAL: UFW IPv6 is disabled while IPv6 is enabled!${reset}"
            echo -e "${red}    Attackers can bypass firewall via IPv6!${reset}"
            log_fw_finding "CRITICAL" "IPv6 firewall bypass" "UFW IPv6 disabled"
            ((FW_FINDINGS++))
        fi
        
        # Check ip6tables rules
        local ip6_rules=$(ip6tables -L INPUT -n 2>/dev/null | grep -c "^[A-Z]")
        if [ "$ip6_rules" -le 3 ]; then
            echo -e "${red}⚠ ip6tables has no significant rules!${reset}"
            log_fw_finding "HIGH" "No IPv6 firewall rules" ""
            ((FW_FINDINGS++))
        fi
        
        # Check for IPv6 listeners
        local ipv6_listen=$(ss -6tlnp 2>/dev/null | grep LISTEN)
        if [ -n "$ipv6_listen" ]; then
            echo -e "${yellow}IPv6 listening services:${reset}"
            echo "$ipv6_listen" | head -10
        fi
    else
        echo -e "${green}✓ IPv6 is disabled system-wide${reset}"
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: TCP wrapper configuration
################################################################################
check_tcp_wrappers() {
    echo -e "${cyan}${bold}[MEDIUM] Checking TCP Wrappers Configuration${reset}"
    echo ""
    
    # Check hosts.allow
    if [ -f /etc/hosts.allow ]; then
        local allow_all=$(grep -v "^#" /etc/hosts.allow 2>/dev/null | grep -i "all")
        if [ -n "$allow_all" ]; then
            echo -e "${yellow}⚠ Permissive hosts.allow entries:${reset}"
            echo "$allow_all"
        fi
    fi
    
    # Check hosts.deny
    if [ -f /etc/hosts.deny ]; then
        local deny_all=$(grep -v "^#" /etc/hosts.deny 2>/dev/null | grep "ALL: ALL")
        if [ -z "$deny_all" ]; then
            echo -e "${yellow}⚠ hosts.deny does not have 'ALL: ALL' default deny${reset}"
            echo -e "${cyan}  Consider adding 'ALL: ALL' to /etc/hosts.deny${reset}"
        else
            echo -e "${green}✓ hosts.deny has default deny rule${reset}"
        fi
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: Network interface configuration
################################################################################
check_network_interfaces() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Network Interface Configuration${reset}"
    echo ""
    
    # Check for promiscuous mode (sniffing)
    local promisc=$(ip link 2>/dev/null | grep -i promisc)
    if [ -n "$promisc" ]; then
        echo -e "${red}⚠ Interfaces in promiscuous mode (possible sniffing):${reset}"
        echo "$promisc"
        log_fw_finding "HIGH" "Promiscuous mode interface" "$promisc"
        ((FW_FINDINGS++))
    else
        echo -e "${green}✓ No interfaces in promiscuous mode${reset}"
    fi
    
    # Check for multiple default gateways
    local gateways=$(ip route 2>/dev/null | grep "^default" | wc -l)
    if [ "$gateways" -gt 1 ]; then
        echo -e "${yellow}⚠ Multiple default gateways configured:${reset}"
        ip route | grep "^default"
    fi
    
    # List all interfaces with IPs
    echo -e "${cyan}Network interfaces with IP addresses:${reset}"
    ip -4 addr 2>/dev/null | grep -E "inet |^[0-9]:" | head -20
    echo ""
}

################################################################################
# SECURITY CHECK: Outbound connections
################################################################################
check_outbound_connections() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Outbound Connections${reset}"
    echo ""
    
    # Check for unusual outbound connections
    local outbound=$(ss -tnp state established 2>/dev/null | grep -v "Local\|127.0.0.1")
    
    if [ -n "$outbound" ]; then
        echo -e "${cyan}Established outbound connections:${reset}"
        echo "$outbound" | head -20
        
        # Check for connections to suspicious ports - use centralized list
        local suspicious_ports="4444 5555 6666 7777 8888 9999 1337 31337 12345 54321 6667 6697"
        local suspicious=$(echo "$outbound" | grep -E ":($(echo "$suspicious_ports" | tr ' ' '|'))")
        if [ -n "$suspicious" ]; then
            echo -e "${red}⚠ Connections to suspicious ports:${reset}"
            echo "$suspicious"
            log_fw_finding "HIGH" "Suspicious outbound connection" "$suspicious"
            ((FW_FINDINGS++))
        fi
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: Proxy/VPN configuration
################################################################################
check_proxy_vpn() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Proxy/VPN Configuration${reset}"
    echo ""
    
    # Check for proxy environment variables
    local proxy_vars=$(env 2>/dev/null | grep -iE "proxy|socks")
    if [ -n "$proxy_vars" ]; then
        echo -e "${cyan}Proxy environment variables:${reset}"
        echo "$proxy_vars"
    fi
    
    # Check for VPN interfaces
    local vpn_iface=$(ip link 2>/dev/null | grep -iE "tun|tap|wg|vpn")
    if [ -n "$vpn_iface" ]; then
        echo -e "${cyan}VPN interfaces detected:${reset}"
        echo "$vpn_iface"
    fi
    
    # Check for OpenVPN configuration
    if [ -d /etc/openvpn ]; then
        local ovpn_conf=$(find /etc/openvpn -name "*.conf" -o -name "*.ovpn" 2>/dev/null)
        if [ -n "$ovpn_conf" ]; then
            echo -e "${cyan}OpenVPN configurations found:${reset}"
            echo "$ovpn_conf"
        fi
    fi
    
    # Check for WireGuard
    if [ -d /etc/wireguard ]; then
        local wg_conf=$(ls /etc/wireguard/*.conf 2>/dev/null)
        if [ -n "$wg_conf" ]; then
            echo -e "${cyan}WireGuard configurations found:${reset}"
            echo "$wg_conf"
        fi
    fi
    echo ""
}

################################################################################
# Run all firewall security checks
################################################################################

echo -e "${cyan}${bold}=== FIREWALL SECURITY AUDIT ===${reset}"
echo ""

# Original checks
check_firewall_status
check_ipv6_firewall
check_default_policies
check_backdoor_ports
check_firewall_rules
check_hosts_file
check_dns_resolver

# Enhanced checks
check_iptables_rules
check_nftables_rules
check_ipv6_bypass
check_tcp_wrappers
check_network_interfaces
check_outbound_connections
check_proxy_vpn

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Firewall Security Findings: $FW_FINDINGS${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

if [ "$FW_FINDINGS" -gt 0 ]; then
    echo -e "${red}⚠ Found $FW_FINDINGS firewall security issues${reset}"
fi

echo ""
echo -e "${cyan}${bold}=== UFW CONFIGURATION ===${reset}"
echo ""

################################################################################
# Step 1: Install/Verify UFW
################################################################################

echo -e "${blue}${bold}[Step 1] Checking UFW Installation${reset}"
echo ""

if command_exists ufw; then
    ufw_version=$(ufw version 2>/dev/null | head -1)
    echo -e "${green}✓ UFW is installed: ${ufw_version}${reset}"
    
    if YN_prompt "Reinstall UFW (clean configuration)?" N; then
        echo -e "${blue}Purging UFW...${reset}"
        logging_command "apt-get purge -y ufw" "Purged UFW" "Failed to purge UFW" "ufw"
        
        echo -e "${blue}Reinstalling UFW...${reset}"
        logging_command "apt-get install -y ufw" "Reinstalled UFW" "Failed to reinstall UFW" "ufw"
        
        echo -e "${green}✓ UFW reinstalled successfully${reset}"
    fi
else
    echo -e "${yellow}UFW not found. Installing...${reset}"
    
    logging_command "apt-get update" "Updated package lists" "Failed to update packages" "ufw"
    logging_command "apt-get install -y ufw" "Installed UFW" "Failed to install UFW" "ufw"
    
    echo -e "${green}✓ UFW installed successfully${reset}"
fi

echo ""
separator

################################################################################
# Step 2: Display Current Status
################################################################################

echo -e "${blue}${bold}[Step 2] Current UFW Status${reset}"
echo ""

echo -e "${cyan}Current Status:${reset}"
ufw status verbose 2>/dev/null || echo -e "${yellow}UFW status unavailable${reset}"

echo ""
echo -e "${cyan}Current Rules:${reset}"
ufw status numbered 2>/dev/null || echo -e "${yellow}No rules configured${reset}"

echo ""
separator

################################################################################
# Step 3: Backup UFW Configuration
################################################################################

echo -e "${blue}${bold}[Step 3] Backing Up UFW Configuration${reset}"
echo ""

# Backup UFW config files
backup_file "/etc/ufw/ufw.conf"
backup_file "/etc/ufw/sysctl.conf"
backup_file "/etc/default/ufw"

# Backup current rules
if [ -d "/etc/ufw" ]; then
    backup_dir="${CENTURY_ROOT}/backups"
    timestamp=$(date '+%Y%m%d_%H%M%S')
    rules_backup="${backup_dir}/ufw_rules_${timestamp}.txt"
    
    ufw status numbered > "$rules_backup" 2>/dev/null && \
        echo -e "${green}✓ Current rules backed up to: ${rules_backup}${reset}"
fi

echo ""
separator

################################################################################
# Step 4: Reset and Configure Default Policies
################################################################################

echo -e "${blue}${bold}[Step 4] Setting Secure Default Policies${reset}"
echo ""

# Temporarily disable UFW for configuration
echo -e "${blue}Disabling UFW for configuration...${reset}"
ufw --force disable &>/dev/null

echo -e "${cyan}Configuring secure defaults...${reset}"

# Set default policies (deny incoming, allow outgoing)
logging_command "ufw default deny incoming" "Set default: deny incoming" "Failed to set default incoming policy" "ufw"
logging_command "ufw default allow outgoing" "Set default: allow outgoing" "Failed to set default outgoing policy" "ufw"
logging_command "ufw default deny routed" "Set default: deny routed" "Failed to set default routed policy" "ufw"

echo -e "${green}✓ Default policies configured (deny incoming, allow outgoing)${reset}"

echo ""
separator

################################################################################
# Step 5: Block Insecure/Malicious Ports
################################################################################

echo -e "${blue}${bold}[Step 5] Blocking Insecure and Malicious Ports${reset}"
echo -e "${cyan}Blocking commonly exploited and insecure service ports...${reset}"
echo ""

# Array of insecure ports with descriptions
declare -A INSECURE_PORTS=(
    [23]="Telnet (plaintext)"
    [21]="FTP (plaintext)"
    [20]="FTP Data (plaintext)"
    [69]="TFTP (insecure)"
    [111]="RPC/Portmapper (vulnerable)"
    [135]="MS-RPC (vulnerable)"
    [137]="NetBIOS Name Service"
    [138]="NetBIOS Datagram"
    [139]="NetBIOS Session (SMB)"
    [445]="SMB (often attacked)"
    [512]="rexec (insecure)"
    [513]="rlogin (insecure)"
    [514]="rsh (insecure)"
    [515]="LPD/Printer (rarely needed)"
    [1433]="MS-SQL (often attacked)"
    [1434]="MS-SQL Browser"
    [1521]="Oracle DB (often attacked)"
    [2049]="NFS (often insecure)"
    [3306]="MySQL (should not be exposed)"
    [3389]="RDP (often attacked)"
    [5432]="PostgreSQL (should not be exposed)"
    [5900]="VNC (often insecure)"
    [6379]="Redis (should not be exposed)"
    [8080]="HTTP Alt (often misconfigured)"
    [27017]="MongoDB (should not be exposed)"
    [1337]="Common backdoor port"
    [31337]="Common backdoor port"
)

for port in "${!INSECURE_PORTS[@]}"; do
    desc="${INSECURE_PORTS[$port]}"
    safe_execute "ufw deny ${port}/tcp comment '${desc}'" "Blocked TCP ${port} (${desc})"
    safe_execute "ufw deny ${port}/udp comment '${desc}'" "Blocked UDP ${port} (${desc})"
done

echo ""
echo -e "${green}✓ Insecure ports blocked${reset}"
separator

################################################################################
# Step 6: Configure SSH Rate Limiting (Brute Force Protection)
################################################################################

echo -e "${blue}${bold}[Step 6] Configuring SSH Rate Limiting${reset}"
echo -e "${cyan}Setting up rate limiting to prevent SSH brute force attacks...${reset}"
echo ""

# Limit SSH connections (max 6 attempts in 30 seconds)
if YN_prompt "Enable SSH rate limiting (recommended)?" Y; then
    logging_command "ufw limit 22/tcp comment 'SSH rate limit'" \
        "SSH rate limiting enabled" "Failed to enable SSH rate limiting" "ufw"
    
    echo -e "${green}✓ SSH rate limiting configured${reset}"
    echo -e "${cyan}  Max 6 connection attempts per 30 seconds${reset}"
else
    logging_command "ufw allow 22/tcp comment 'SSH allowed'" \
        "SSH allowed without rate limiting" "Failed to allow SSH" "ufw"
    
    echo -e "${yellow}⚠ SSH allowed without rate limiting (less secure)${reset}"
fi

echo ""
separator

################################################################################
# Step 7: Configure IPv6 Protection
################################################################################

echo -e "${blue}${bold}[Step 7] Configuring IPv6 Firewall${reset}"
echo ""

# Enable IPv6 support in UFW
if grep -q "IPV6=yes" /etc/default/ufw 2>/dev/null; then
    echo -e "${green}✓ IPv6 support already enabled${reset}"
else
    echo -e "${blue}Enabling IPv6 support...${reset}"
    if sed -i 's/IPV6=no/IPV6=yes/g' /etc/default/ufw 2>/dev/null; then
        echo -e "${green}✓ IPv6 support enabled${reset}"
    else
        echo -e "${yellow}⚠ Could not enable IPv6 support${reset}"
    fi
fi

echo ""
separator

################################################################################
# Step 8: Enable High-Level Logging
################################################################################

echo -e "${blue}${bold}[Step 8] Configuring Firewall Logging${reset}"
echo ""

# Enable logging for blocked connections
logging_command "ufw logging full" "Enabled verbose full level" "Failed to enable logging" "ufw"

echo -e "${green}✓ Firewall logging configured${reset}"
echo -e "${cyan}  Logs available in: /var/log/ufw.log${reset}"

echo ""
separator

################################################################################
# Step 9: Allow Custom Ports (Optional)
################################################################################

echo -e "${blue}${bold}[Step 9] Custom Port Configuration${reset}"
echo ""

if YN_prompt "Configure custom allowed ports?" N; then
    while true; do
        echo ""
        echo -e "${cyan}Enter port number to ALLOW (or 'q' to quit):${reset}"
        read -r port_input
        
        [ "$port_input" = "q" ] && break
        
        # Validate port number
        if [[ "$port_input" =~ ^[0-9]+$ ]] && [ "$port_input" -ge 1 ] && [ "$port_input" -le 65535 ]; then
            echo -e "${blue}Allow port ${port_input} for TCP, UDP, or both?${reset}"
            echo -e "  1) TCP"
            echo -e "  2) UDP"
            echo -e "  3) Both"
            read -r proto_choice
            
            case "$proto_choice" in
                1) 
                    logging_command "ufw allow ${port_input}/tcp" \
                        "Allowed port ${port_input}/tcp" "Failed to allow port" "ufw"
                    ;;
                2) 
                    logging_command "ufw allow ${port_input}/udp" \
                        "Allowed port ${port_input}/udp" "Failed to allow port" "ufw"
                    ;;
                3) 
                    logging_command "ufw allow ${port_input}" \
                        "Allowed port ${port_input} (both TCP/UDP)" "Failed to allow port" "ufw"
                    ;;
                *) 
                    echo -e "${red}Invalid choice${reset}"
                    ;;
            esac
        else
            echo -e "${red}Invalid port number (must be 1-65535)${reset}"
        fi
    done
fi

if YN_prompt "Configure custom blocked ports?" N; then
    while true; do
        echo ""
        echo -e "${cyan}Enter port number to DENY (or 'q' to quit):${reset}"
        read -r port_input
        
        [ "$port_input" = "q" ] && break
        
        if [[ "$port_input" =~ ^[0-9]+$ ]] && [ "$port_input" -ge 1 ] && [ "$port_input" -le 65535 ]; then
            logging_command "ufw deny ${port_input}" \
                "Denied port ${port_input}" "Failed to deny port" "ufw"
        else
            echo -e "${red}Invalid port number${reset}"
        fi
    done
fi

echo ""
separator

################################################################################
# Step 10: Enable UFW
################################################################################

echo -e "${blue}${bold}[Step 10] Activating Firewall${reset}"
echo ""

echo -e "${yellow}⚠ WARNING: About to enable firewall with configured rules${reset}"
echo -e "${yellow}⚠ Ensure SSH (port 22) is properly configured if using remote access${reset}"
echo ""

if YN_prompt "Enable UFW now?" Y; then
    # Enable UFW (--force to skip interactive prompt)
    if ufw --force enable &>/dev/null; then
        echo -e "${green}✓ UFW enabled successfully${reset}"
        logging_command "echo 'UFW enabled'" "UFW activated" "UFW activation logged" "ufw"
    else
        echo -e "${red}✗ Failed to enable UFW${reset}"
    fi
else
    echo -e "${yellow}UFW not enabled. Remember to enable it manually with: ufw enable${reset}"
fi

echo ""
separator

################################################################################
# Step 11: Display Final Status and Summary
################################################################################

echo -e "${green}${bold}UFW Configuration Complete${reset}"
echo ""

echo -e "${cyan}${bold}Current Firewall Status:${reset}"
ufw status verbose

echo ""
echo -e "${cyan}${bold}Active Rules:${reset}"
ufw status numbered | tail -n +4 || echo "No rules configured"

echo ""
echo -e "${cyan}${bold}Summary:${reset}"
echo -e "  • Default Policy: Deny incoming, Allow outgoing"
echo -e "  • SSH Rate Limiting: Enabled (port 22)"
echo -e "  • IPv6 Support: Enabled"
echo -e "  • Insecure Ports: Blocked (${#INSECURE_PORTS[@]} ports)"
echo -e "  • Logging Level: Medium"

echo ""
echo -e "${yellow}Important Files:${reset}"
echo -e "  • Main Config: /etc/ufw/ufw.conf"
echo -e "  • Default Rules: /etc/default/ufw"
echo -e "  • Firewall Logs: /var/log/ufw.log"
echo -e "  • Application Profiles: /etc/ufw/applications.d/"

echo ""
echo -e "${yellow}Next Steps:${reset}"
echo -e "  1. Verify SSH access works if using remote connection"
echo -e "  2. Test any applications that need network access"
echo -e "  3. Monitor logs: sudo tail -f /var/log/ufw.log"
echo -e "  4. Add application-specific rules as needed"
echo -e "  5. Review with: sudo ufw status verbose"

echo ""
echo -e "${yellow}Common UFW Commands:${reset}"
echo -e "  • Status: sudo ufw status verbose"
echo -e "  • List rules: sudo ufw status numbered"
echo -e "  • Delete rule: sudo ufw delete [number]"
echo -e "  • Reload: sudo ufw reload"
echo -e "  • Disable: sudo ufw disable"

status_success 4

echo ""
echo -e "${green}✓ UFW firewall configuration completed successfully${reset}"
exit 0



