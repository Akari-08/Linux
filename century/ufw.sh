#!/bin/bash
################################################################################
# Century Scripts - UFW Firewall Configuration
# Comprehensive firewall setup for CyberPatriot competition hardening
# Includes IPv4/IPv6 support, rate limiting, and secure defaults
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century UFW Firewall Configuration${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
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
logging_command "ufw logging medium" "Enabled medium logging level" "Failed to enable logging" "ufw"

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



