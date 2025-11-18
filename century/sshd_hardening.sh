#!/bin/bash
################################################################################
# Century Scripts - SSH Hardening
# Comprehensive SSH security configuration for CyberPatriot competitions
# Implements CIS benchmarks and modern SSH best practices
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

SSHD_CONFIG="/etc/ssh/sshd_config"

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century SSH Hardening${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

################################################################################
# Step 1: Backup Current Configuration
################################################################################

echo -e "${blue}${bold}[Step 1] Backing Up SSH Configuration${reset}"
echo ""

backup_file "$SSHD_CONFIG"
backup_file "/etc/ssh/ssh_config"

# Backup SSH keys
for key in /etc/ssh/ssh_host_*_key*; do
    [ -f "$key" ] && backup_file "$key"
done

echo -e "${green}✓ SSH configuration backed up${reset}"
echo ""
separator

################################################################################
# Step 2: Apply Hardened Configuration Template (if exists)
################################################################################

echo -e "${blue}${bold}[Step 2] Checking for Hardened Config Template${reset}"
echo ""

hardened_config="${CENTURY_ROOT}/hardened/sshd_config"

if [ -f "$hardened_config" ]; then
    echo -e "${cyan}Found hardened template: ${hardened_config}${reset}"
    
    if YN_prompt "Apply hardened SSH configuration template?" Y; then
        cp "$hardened_config" "$SSHD_CONFIG"
        echo -e "${green}✓ Hardened template applied${reset}"
    else
        echo -e "${yellow}Skipped template - will apply individual hardening rules${reset}"
    fi
else
    echo -e "${yellow}No hardened template found - applying individual rules${reset}"
fi

echo ""
separator

################################################################################
# Step 3: Core SSH Security Settings
################################################################################

echo -e "${red}${bold}[CRITICAL] Applying Core Security Settings${reset}"
echo ""

# Function to set or update SSH config parameter
set_ssh_param() {
    local param="$1"
    local value="$2"
    local description="$3"
    
    echo -e "${blue}Setting ${param}...${reset}"
    
    # Remove any existing settings (commented or not)
    sed -i "/^#\?${param}/d" "$SSHD_CONFIG"
    
    # Add the new setting
    echo "${param} ${value}" >> "$SSHD_CONFIG"
    
    echo -e "${green}  ✓ ${param} ${value}${reset} ${dim}(${description})${reset}"
}

# Disable root login
set_ssh_param "PermitRootLogin" "no" "Prevent direct root SSH access"

# Use Protocol 2 only (Protocol 1 is deprecated and insecure)
set_ssh_param "Protocol" "2" "Use only SSH Protocol 2"

# Disable empty passwords
set_ssh_param "PermitEmptyPasswords" "no" "Require passwords to be set"

# Disable password authentication (if key-based auth is preferred)
if YN_prompt "Disable password authentication (requires SSH keys)?" N; then
    set_ssh_param "PasswordAuthentication" "no" "Require SSH key authentication"
    set_ssh_param "ChallengeResponseAuthentication" "no" "Disable challenge-response"
    echo -e "${yellow}  ⚠ Ensure SSH keys are configured before disconnecting!${reset}"
else
    set_ssh_param "PasswordAuthentication" "yes" "Allow password authentication"
fi

# Disable X11 forwarding
set_ssh_param "X11Forwarding" "no" "Disable X11 forwarding"

# Disable TCP forwarding
if YN_prompt "Disable TCP forwarding (more secure but may break some workflows)?" N; then
    set_ssh_param "AllowTcpForwarding" "no" "Disable TCP forwarding"
else
    set_ssh_param "AllowTcpForwarding" "yes" "Allow TCP forwarding"
fi

# Set login grace time (time to authenticate)
set_ssh_param "LoginGraceTime" "60" "60 second login timeout"

# Maximum authentication attempts
set_ssh_param "MaxAuthTries" "3" "Max 3 authentication attempts"

# Maximum sessions
set_ssh_param "MaxSessions" "3" "Max 3 concurrent sessions"

# Disable host-based authentication
set_ssh_param "HostbasedAuthentication" "no" "Disable host-based auth"

# Ignore user known hosts
set_ssh_param "IgnoreUserKnownHosts" "yes" "Ignore user known_hosts"

# Disable rhosts authentication
set_ssh_param "IgnoreRhosts" "yes" "Ignore .rhosts files"

echo ""
echo -e "${green}✓ Core security settings applied${reset}"
separator

################################################################################
# Step 4: Cryptographic Hardening
################################################################################

echo -e "${yellow}${bold}[HIGH] Applying Cryptographic Hardening${reset}"
echo ""

# Use strong ciphers only
echo -e "${blue}Configuring strong ciphers...${reset}"
set_ssh_param "Ciphers" "chacha20-poly1305@openssh.com,aes256-gcm@openssh.com,aes128-gcm@openssh.com,aes256-ctr,aes192-ctr,aes128-ctr" "Strong encryption ciphers"

# Use strong MACs (Message Authentication Codes)
echo -e "${blue}Configuring strong MACs...${reset}"
set_ssh_param "MACs" "hmac-sha2-512-etm@openssh.com,hmac-sha2-256-etm@openssh.com,hmac-sha2-512,hmac-sha2-256" "Strong MAC algorithms"

# Use strong Key Exchange algorithms
echo -e "${blue}Configuring strong key exchange algorithms...${reset}"
set_ssh_param "KexAlgorithms" "curve25519-sha256,curve25519-sha256@libssh.org,diffie-hellman-group16-sha512,diffie-hellman-group18-sha512,diffie-hellman-group-exchange-sha256" "Strong KEX algorithms"

# Specify allowed host key algorithms
echo -e "${blue}Configuring host key algorithms...${reset}"
set_ssh_param "HostKeyAlgorithms" "ssh-ed25519,rsa-sha2-512,rsa-sha2-256" "Strong host key algorithms"

echo ""
echo -e "${green}✓ Cryptographic hardening applied${reset}"
separator

################################################################################
# Step 5: Access Control and Logging
################################################################################

echo -e "${yellow}${bold}[MEDIUM] Configuring Access Control and Logging${reset}"
echo ""

# Use privilege separation
set_ssh_param "UsePrivilegeSeparation" "sandbox" "Use sandboxed privilege separation"

# Enable strict mode
set_ssh_param "StrictModes" "yes" "Check file permissions"

# Set log level
set_ssh_param "LogLevel" "VERBOSE" "Verbose logging for security"

# Set syslog facility
set_ssh_param "SyslogFacility" "AUTH" "Log to AUTH facility"

# Disable agent forwarding
set_ssh_param "AllowAgentForwarding" "no" "Disable agent forwarding"

# Disable gateway ports
set_ssh_param "GatewayPorts" "no" "Disable gateway ports"

# Enable PAM
set_ssh_param "UsePAM" "yes" "Use PAM for authentication"

# Print last log
set_ssh_param "PrintLastLog" "yes" "Show last login info"

# Print MOTD
set_ssh_param "PrintMotd" "no" "Disable MOTD (use PAM instead)"

# Client alive interval (detect dead connections)
set_ssh_param "ClientAliveInterval" "300" "Check client every 5 minutes"
set_ssh_param "ClientAliveCountMax" "2" "Disconnect after 2 failed checks"

echo ""
echo -e "${green}✓ Access control and logging configured${reset}"
separator

################################################################################
# Step 6: User and Group Restrictions (Optional)
################################################################################

echo -e "${cyan}${bold}[INFO] User/Group Access Restrictions${reset}"
echo ""

echo -e "${yellow}You can restrict SSH access to specific users or groups.${reset}"
echo -e "${yellow}Examples:${reset}"
echo -e "  • AllowUsers: user1 user2 admin@10.0.0.*"
echo -e "  • AllowGroups: sshusers admin"
echo -e "  • DenyUsers: guest test"
echo -e "  • DenyGroups: noremote"
echo ""

if YN_prompt "Configure user/group restrictions?" N; then
    echo ""
    echo -e "${cyan}Enter allowed users (space-separated, or press Enter to skip):${reset}"
    read -r allowed_users
    if [ -n "$allowed_users" ]; then
        set_ssh_param "AllowUsers" "$allowed_users" "Restrict to specific users"
    fi
    
    echo -e "${cyan}Enter allowed groups (space-separated, or press Enter to skip):${reset}"
    read -r allowed_groups
    if [ -n "$allowed_groups" ]; then
        set_ssh_param "AllowGroups" "$allowed_groups" "Restrict to specific groups"
    fi
fi

echo ""
separator

################################################################################
# Step 7: File Permission Hardening
################################################################################

echo -e "${yellow}${bold}[HIGH] Setting Secure File Permissions${reset}"
echo ""

# SSH config file permissions
echo -e "${blue}Setting SSH configuration file permissions...${reset}"
chmod 644 "$SSHD_CONFIG" 2>/dev/null && \
    echo -e "${green}  ✓ ${SSHD_CONFIG}: 644${reset}"

chmod 644 /etc/ssh/ssh_config 2>/dev/null && \
    echo -e "${green}  ✓ /etc/ssh/ssh_config: 644${reset}"

chmod 644 /etc/ssh/moduli 2>/dev/null && \
    echo -e "${green}  ✓ /etc/ssh/moduli: 644${reset}"

# SSH host private keys - must be 600
echo ""
echo -e "${blue}Setting SSH host key permissions...${reset}"
for key_file in /etc/ssh/ssh_host_*_key; do
    if [ -f "$key_file" ]; then
        current_perm=$(stat -c "%a" "$key_file")
        
        if [ "$current_perm" != "600" ]; then
            chmod 600 "$key_file"
            echo -e "${green}  ✓ ${key_file}: 600 (was ${current_perm})${reset}"
        else
            echo -e "${dim}  ✓ ${key_file}: 600${reset}"
        fi
    fi
done

# SSH host public keys - should be 644
for key_file in /etc/ssh/ssh_host_*_key.pub; do
    if [ -f "$key_file" ]; then
        chmod 644 "$key_file" 2>/dev/null && \
            echo -e "${dim}  ✓ ${key_file}: 644${reset}"
    fi
done

echo ""
echo -e "${green}✓ File permissions secured${reset}"
separator

################################################################################
# Step 8: Validate Configuration
################################################################################

echo -e "${blue}${bold}[Step 8] Validating SSH Configuration${reset}"
echo ""

echo -e "${cyan}Testing configuration syntax...${reset}"
if sshd -t 2>&1; then
    echo -e "${green}✓ SSH configuration is valid${reset}"
else
    echo -e "${red}✗ SSH configuration has errors!${reset}"
    echo -e "${yellow}Please review the errors above and fix manually${reset}"
    exit 1
fi

echo ""
separator

################################################################################
# Step 9: Restart SSH Service
################################################################################

echo -e "${red}${bold}[Step 9] Restarting SSH Service${reset}"
echo ""

echo -e "${yellow}⚠ WARNING: About to restart SSH service${reset}"
echo -e "${yellow}⚠ If using remote SSH, ensure you have another way to access the system!${reset}"
echo ""

if YN_prompt "Restart SSH service now?" Y; then
    # Try both service names (sshd on some systems, ssh on others)
    if systemctl restart sshd 2>/dev/null || systemctl restart ssh 2>/dev/null; then
        echo -e "${green}✓ SSH service restarted successfully${reset}"
        
        # Check if service is running
        if systemctl is-active --quiet sshd || systemctl is-active --quiet ssh; then
            echo -e "${green}✓ SSH service is active${reset}"
        else
            echo -e "${red}✗ SSH service may not be running!${reset}"
        fi
    else
        echo -e "${red}✗ Failed to restart SSH service${reset}"
        exit 1
    fi
else
    echo -e "${yellow}SSH service not restarted. Changes will take effect after manual restart.${reset}"
    echo -e "${yellow}Restart with: sudo systemctl restart sshd${reset}"
fi

echo ""
separator

################################################################################
# Step 10: Summary and Verification
################################################################################

echo -e "${green}${bold}SSH Hardening Complete${reset}"
echo ""

echo -e "${cyan}${bold}Applied Settings Summary:${reset}"
echo -e "  ✓ Root login disabled"
echo -e "  ✓ Protocol 2 enforced"
echo -e "  ✓ Empty passwords disabled"
echo -e "  ✓ Strong ciphers configured"
echo -e "  ✓ Strong MACs configured"
echo -e "  ✓ Strong KEX algorithms configured"
echo -e "  ✓ File permissions secured"
echo -e "  ✓ Login timeout: 60 seconds"
echo -e "  ✓ Max auth attempts: 3"
echo -e "  ✓ Verbose logging enabled"

echo ""
echo -e "${cyan}${bold}Configuration File:${reset}"
echo -e "  • Main config: $SSHD_CONFIG"
echo -e "  • Backup: ${CENTURY_ROOT}/backups/sshd_config.*.bak"

echo ""
echo -e "${yellow}${bold}Next Steps:${reset}"
echo -e "  1. Test SSH access from another terminal (DO NOT close current session)"
echo -e "  2. Review logs: sudo tail -f /var/log/auth.log"
echo -e "  3. Check SSH status: sudo systemctl status sshd"
echo -e "  4. View active settings: sudo sshd -T"
echo -e "  5. Consider setting up fail2ban for brute-force protection"

echo ""
echo -e "${yellow}${bold}Verify with these commands:${reset}"
echo -e "  • sudo sshd -t                  # Test configuration"
echo -e "  • sudo sshd -T                  # Show effective config"
echo -e "  • sudo systemctl status sshd    # Check service status"
echo -e "  • sudo ss -tlnp | grep :22      # Verify SSH is listening"

echo ""
echo -e "${cyan}${bold}Security Recommendations:${reset}"
echo -e "  • Set up SSH key authentication and disable password auth"
echo -e "  • Install and configure fail2ban: sudo apt install fail2ban"
echo -e "  • Monitor /var/log/auth.log for suspicious activity"
echo -e "  • Use strong passwords or SSH keys for all accounts"
echo -e "  • Consider changing SSH port from 22 to non-standard port"
echo -e "  • Regularly review authorized_keys files"

status_success 13

echo ""
echo -e "${green}✓ SSH hardening completed successfully${reset}"
exit 0
