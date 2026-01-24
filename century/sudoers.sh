#!/bin/bash
################################################################################
# Century Scripts - Comprehensive Sudo Security Hardening
# Enhanced for CyberPatriot with full privilege escalation detection
# Covers: NOPASSWD, wildcards, shell escapes, env abuse, indirect escalation
################################################################################

source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
yellow="\e[93m"
cyan="\e[96m"
white="\e[37m"
reset="\e[0m"
bold="\e[1m"

primary_user="$SUDO_USER"

# Initialize findings
SUDO_FINDINGS_CRITICAL=0
SUDO_FINDINGS_HIGH=0

################################################################################
# FUNCTION: Log sudo finding
################################################################################
log_sudo_finding() {
    local severity="$1"
    local description="$2"
    local file="$3"
    local line="$4"
    
    local log_file="${LOGGING_DIR}/sudo_audit_findings.txt"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] $description" >> "$log_file"
    [ -n "$file" ] && echo "    File: $file" >> "$log_file"
    [ -n "$line" ] && echo "    Line: $line" >> "$log_file"
}

################################################################################
# FUNCTION: Check for NOPASSWD entries
################################################################################
check_nopasswd_entries() {
    echo -e "${red}${bold}[CRITICAL] Checking for NOPASSWD Entries${reset}"
    
    # We use 'if grep' directly. It's the standard, proper way to check for patterns.
    # It handles the exit codes internally without crashing.
    if grep -r "NOPASSWD" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" | grep -vq ":.*#"; then
        
        # Only if we found something do we assign it to the variable
        local nopasswd
        echo "12"
        nopasswd=$(grep -rn "NOPASSWD" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" | grep -v ":.*#")
        echo "123"
        echo -e "${red}⚠ CRITICAL: Found NOPASSWD entries (password-less sudo):${reset}"
        echo "$nopasswd" | while read -r line; do
            echo -e "${red}  $line${reset}"
            log_sudo_finding "CRITICAL" "NOPASSWD entry found" "" "$line"
        done
        
        # Save to log
        echo "$nopasswd" > "${LOGGING_DIR}/sudoers_nopasswd.txt"
        
        read -p "Do you want to review and fix these NOPASSWD entries manually? [y/n]: " fix_nopasswd
        if [[ "$fix_nopasswd" =~ ^[Yy]$ ]]; then
            sudo visudo
        fi
    else
        echo -e "${green}✓ No NOPASSWD entries found${reset}"
    fi
}

################################################################################
# FUNCTION: Check for !authenticate entries
################################################################################
check_noauth_entries() {
    echo -e "${red}${bold}[CRITICAL] Checking for !authenticate Entries${reset}"
    
    local noauth=$(grep -rn "!authenticate" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#")
    
    if [ -n "$noauth" ]; then
        echo -e "${red}⚠ CRITICAL: Found !authenticate entries:${reset}"
        echo "$noauth"
        log_sudo_finding "CRITICAL" "!authenticate bypasses all password checks" "" "$noauth"
        SUDO_FINDINGS_CRITICAL=$((SUDO_FINDINGS_CRITICAL+ 1))
    else
        echo -e "${green}✓ No !authenticate entries found${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for dangerous shell escape commands
################################################################################
check_shell_escape_commands() {
    echo -e "${yellow}${bold}[HIGH] Checking for Shell Escape Vulnerable Commands${reset}"
    
    # Commands known to allow shell escapes (GTFOBins)
    local dangerous_cmds="vim vi nano emacs less more man awk gawk nawk mawk sed perl python python3 ruby php lua node ftp sftp scp rsync tar zip unzip gzip gunzip find env flock git journalctl mysql psql sqlite3 apache2 nginx cpan pip npm gem irb pry tclsh expect ash bash zsh ksh csh dash screen tmux"
    
    for cmd in $dangerous_cmds; do
        local found=$(grep -rn "\b${cmd}\b" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" | grep -v "NOEXEC")
        if [ -n "$found" ]; then
            echo -e "${yellow}⚠ Potentially dangerous command '$cmd' in sudoers:${reset}"
            echo "$found" | while read -r line; do
                echo -e "${yellow}    $line${reset}"
            done
            log_sudo_finding "HIGH" "Shell escape vulnerable command: $cmd" "" "$found"
            SUDO_FINDINGS_HIGH=$((SUDO_FINDINGS_HIGH+ 1))
        fi
    done
    
    echo -e "${cyan}  Tip: Use NOEXEC tag or avoid these commands in sudoers${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for wildcard abuse
################################################################################
check_wildcard_abuse() {
    echo -e "${yellow}${bold}[HIGH] Checking for Wildcard Abuse in Sudoers${reset}"
    
    # Check for dangerous wildcard patterns
    local wildcards=$(grep -rn "\*" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" | grep -E "(ALL|/\*|/usr/\*|/bin/\*|/sbin/\*)")
    
    if [ -n "$wildcards" ]; then
        echo -e "${yellow}⚠ Found potentially dangerous wildcards:${reset}"
        echo "$wildcards" | while read -r line; do
            echo -e "${yellow}  $line${reset}"
            log_sudo_finding "HIGH" "Wildcard in sudoers path" "" "$line"
        done
        SUDO_FINDINGS_HIGH=$((SUDO_FINDINGS_HIGH+ 1))
    else
        echo -e "${green}✓ No dangerous wildcards found${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for env_keep abuse
################################################################################
check_env_keep_abuse() {
    echo -e "${yellow}${bold}[HIGH] Checking for Dangerous env_keep Settings${reset}"
    
    # Dangerous environment variables
    local dangerous_env="LD_PRELOAD LD_LIBRARY_PATH PYTHONPATH PERL5LIB PERL5OPT RUBYLIB CLASSPATH"
    
    for env_var in $dangerous_env; do
        local found=$(grep -rn "env_keep.*${env_var}" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "!env_keep")
        if [ -n "$found" ]; then
            echo -e "${red}⚠ CRITICAL: Dangerous env_keep for $env_var:${reset}"
            echo "$found"
            log_sudo_finding "CRITICAL" "Dangerous env_keep: $env_var allows code injection" "" "$found"
            SUDO_FINDINGS_CRITICAL=$((SUDO_FINDINGS_CRITICAL+ 1))
        fi
    done
    
    echo -e "${green}✓ env_keep audit complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for SETENV tag abuse
################################################################################
check_setenv_abuse() {
    echo -e "${yellow}${bold}[HIGH] Checking for SETENV Tag Abuse${reset}"
    
    local setenv=$(grep -rn "SETENV" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" | grep -v "NOSETENV")
    
    if [ -n "$setenv" ]; then
        echo -e "${yellow}⚠ Found SETENV tags (can inject environment variables):${reset}"
        echo "$setenv"
        log_sudo_finding "HIGH" "SETENV allows environment injection" "" "$setenv"
        SUDO_FINDINGS_HIGH=$((SUDO_FINDINGS_HIGH+ 1))
    else
        echo -e "${green}✓ No SETENV abuse found${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for sudoers.d hidden files
################################################################################
check_sudoers_d_hidden() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for Hidden sudoers.d Files${reset}"
    
    # Look for dot files and unusual extensions
    local hidden=$(find /etc/sudoers.d/ -name ".*" -o -name "*~" -o -name "*.bak" -o -name "*.old" 2>/dev/null)
    
    if [ -n "$hidden" ]; then
        echo -e "${yellow}⚠ Found hidden/backup files in sudoers.d:${reset}"
        echo "$hidden" | while read -r f; do
            echo -e "${yellow}  • $f${reset}"
            log_sudo_finding "MEDIUM" "Hidden file in sudoers.d" "$f" ""
        done
    fi
    
    # List all sudoers.d files for review
    echo -e "${cyan}All files in /etc/sudoers.d/:${reset}"
    ls -la /etc/sudoers.d/ 2>/dev/null | grep -v "^total"
    echo ""
}

################################################################################
# FUNCTION: Check sudoers file permissions
################################################################################
check_sudoers_permissions() {
    echo -e "${cyan}${bold}[HIGH] Checking Sudoers File Permissions${reset}"
    
    # Main sudoers should be 440 or 0440
    local sudoers_perms=$(stat -c "%a" /etc/sudoers 2>/dev/null)
    local sudoers_owner=$(stat -c "%U:%G" /etc/sudoers 2>/dev/null)
    
    if [ "$sudoers_perms" != "440" ] && [ "$sudoers_perms" != "400" ]; then
        echo -e "${red}⚠ /etc/sudoers has insecure permissions: $sudoers_perms (should be 440)${reset}"
        log_sudo_finding "HIGH" "Insecure sudoers permissions" "/etc/sudoers" "Permissions: $sudoers_perms"
        SUDO_FINDINGS_HIGH=$((SUDO_FINDINGS_HIGH+ 1))
        
        if YN_prompt "Fix sudoers permissions?" Y; then
            chmod 440 /etc/sudoers && echo -e "${green}✓ Fixed${reset}"
        fi
    else
        echo -e "${green}✓ /etc/sudoers permissions OK ($sudoers_perms)${reset}"
    fi
    
    if [ "$sudoers_owner" != "root:root" ]; then
        echo -e "${red}⚠ /etc/sudoers has wrong ownership: $sudoers_owner${reset}"
        chown root:root /etc/sudoers
    fi
    
    # Check sudoers.d files
    for file in /etc/sudoers.d/*; do
        [ ! -f "$file" ] && continue
        local perms=$(stat -c "%a" "$file" 2>/dev/null)
        if [ "$perms" != "440" ] && [ "$perms" != "400" ]; then
            echo -e "${yellow}⚠ $file has permissions: $perms${reset}"
            chmod 440 "$file"
        fi
    done
    echo ""
}

################################################################################
# FUNCTION: Check for timestamp_timeout abuse
################################################################################
check_timestamp_timeout() {
    echo -e "${cyan}${bold}[MEDIUM] Checking sudo Timestamp Timeout${reset}"
    
    local timeout=$(grep -rn "timestamp_timeout" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#")
    
    if [ -n "$timeout" ]; then
        echo "$timeout" | while read -r line; do
            if echo "$line" | grep -q "timestamp_timeout.*-1\|timestamp_timeout.*=.*-"; then
                echo -e "${red}⚠ CRITICAL: sudo timeout disabled (-1 = never expire):${reset}"
                echo -e "${red}  $line${reset}"
                log_sudo_finding "CRITICAL" "sudo timestamp never expires" "" "$line"
                SUDO_FINDINGS_CRITICAL=$((SUDO_FINDINGS_CRITICAL+ 1))
            elif echo "$line" | grep -qE "timestamp_timeout.*[0-9]{2,}"; then
                echo -e "${yellow}⚠ Long sudo timeout found:${reset}"
                echo -e "${yellow}  $line${reset}"
            else
                echo -e "${green}Timestamp timeout configured: $line${reset}"
            fi
        done
    else
        echo -e "${cyan}No timestamp_timeout configured (default: 5-15 minutes)${reset}"
        echo -e "${cyan}Consider adding: Defaults timestamp_timeout=5${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for runas abuse
################################################################################
check_runas_abuse() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for RUNAS Directive Abuse${reset}"
    
    # Check for ability to run as users other than root
    local runas=$(grep -rn "(" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" | grep -v "(root)" | grep -v "(ALL)")
    
    if [ -n "$runas" ]; then
        echo -e "${yellow}⚠ Found RUNAS directives (can run as other users):${reset}"
        echo "$runas" | while read -r line; do
            echo -e "${yellow}  $line${reset}"
        done
        echo -e "${cyan}  Review if these are necessary - may allow indirect escalation${reset}"
    else
        echo -e "${green}✓ No unusual RUNAS directives${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check polkit rules
################################################################################
check_polkit_rules() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Polkit Rules for Privilege Escalation${reset}"
    
    if [ -d /etc/polkit-1/rules.d ]; then
        local rules=$(ls /etc/polkit-1/rules.d/*.rules 2>/dev/null)
        if [ -n "$rules" ]; then
            echo -e "${cyan}Found polkit rules files:${reset}"
            for rule in $rules; do
                echo -e "  • $rule"
                # Check for overly permissive rules
                if grep -q "return polkit.Result.YES" "$rule" 2>/dev/null; then
                    echo -e "${yellow}    ⚠ Contains 'return polkit.Result.YES' - review for escalation${reset}"
                    log_sudo_finding "MEDIUM" "Permissive polkit rule" "$rule" ""
                fi
            done
        else
            echo -e "${green}✓ No custom polkit rules${reset}"
        fi
    fi
    
    if [ -d /etc/polkit-1/localauthority ]; then
        local pkla=$(find /etc/polkit-1/localauthority -name "*.pkla" 2>/dev/null)
        if [ -n "$pkla" ]; then
            echo -e "${cyan}Found .pkla files:${reset}"
            echo "$pkla"
        fi
    fi
    echo ""
}

################################################################################
# MAIN: Run all sudo security checks
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Sudo Security Audit${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Run all checks
check_nopasswd_entries
check_noauth_entries
check_shell_escape_commands
check_wildcard_abuse
check_env_keep_abuse
check_setenv_abuse
check_sudoers_d_hidden
check_sudoers_permissions
check_timestamp_timeout
check_runas_abuse
check_polkit_rules

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Sudoers Group Management${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

####################################################################################################

function list_sudoers {
    echo " "
    echo "##############################################"
    echo " "
    
    sudo awk -F: '$1 == "sudo" {print}' /etc/group
    
    echo " "
    echo "##############################################"
    echo " "
}

####################################################################################################

manage_sudoers() {
    local file="$1"
    
    if [[ ! -f "$file" ]]; then
        echo "File not found: $file"
        return 1
    fi

    # Read users from file, strip empty lines and whitespace
    mapfile -t users < <(sed '/^\s*$/d; s/^[ \t]*//; s/[ \t]*$//' "$file")

    # Add users to sudo group if not already there
    for user in "${users[@]}"; do
        if id "$user" &>/dev/null; then
            if ! groups "$user" | grep -qw sudo; then
                echo "Adding $user to sudo group."
                logging_command "sudo usermod -aG sudo $user" \
                                "Added $user to sudo group." \
                                "Error adding $user to sudo group." \
                                "logging"
            fi
        else
            echo "User not found: $user"
        fi
    done

    # Remove users from sudo group who are not in the list
    IFS=',' read -r -a current_users_array <<< "$(getent group sudo | cut -d: -f4)"
    protected_users=("root" "$primary_user")  # never remove these

    for current_user in "${current_users_array[@]}"; do
        keep_user=false
        for u in "${users[@]}"; do
            if [[ "$u" == "$current_user" ]]; then
                keep_user=true
                break
            fi
        done
        for p in "${protected_users[@]}"; do
            if [[ "$current_user" == "$p" ]]; then
                keep_user=true
                break
            fi
        done

        if ! $keep_user; then
            echo "Removing $current_user from sudo group."
            logging_command "sudo gpasswd -d $current_user sudo" \
                            "Removed $current_user from sudo group." \
                            "Error removing $current_user from sudo group." \
                            "logging" || true
        fi
    done
}

####################################################################################################

# List current sudoers
list_sudoers

# Edit sudoers list
gedit sudoers_list.txt

# Apply changes
manage_sudoers sudoers_list.txt

# List updated sudoers
list_sudoers

echo ""
echo -e "${green}Sudoers update completed${reset}"
echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional hardening checks
echo -e "${blue}Checking for NOPASSWD entries in sudoers...${reset}"
nopasswd_entries=$(sudo grep -r "NOPASSWD" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" || true)

if [ -n "$nopasswd_entries" ]; then
    echo -e "${red}WARNING: Found NOPASSWD entries:${reset}"
    echo "$nopasswd_entries"
    echo "$nopasswd_entries" > /home/$SUDO_USER/Linux/century/logging/sudoers_nopasswd.txt
    echo -e "${blue}List saved to logging/sudoers_nopasswd.txt${reset}"
    read -p "Do you want to review sudoers file to fix this? [y/n]: " review_sudoers
    if [[ "$review_sudoers" =~ ^[Yy]$ ]]; then
        sudo visudo
    fi
else
    echo -e "${green}No NOPASSWD entries found${reset}"
fi

echo -e "${blue}Checking for !authenticate entries in sudoers...${reset}"
noauth_entries=$(sudo grep -r "!authenticate" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" || true)
if [ -n "$noauth_entries" ]; then
    echo -e "${red}WARNING: Found !authenticate entries:${reset}"
    echo "$noauth_entries"
    echo "$noauth_entries" > /home/$SUDO_USER/Linux/century/logging/sudoers_noauth.txt
    echo -e "${blue}List saved to logging/sudoers_noauth.txt${reset}"
    echo -e "${red}Consider removing !authenticate entries${reset}"
else
    echo -e "${green}No !authenticate entries found${reset}"
fi

# Set proper permissions
echo -e "${blue}Setting secure permissions for sudoers files...${reset}"
if [ -f "/etc/sudoers" ]; then
    current_perm=$(stat -c "%a" /etc/sudoers)
    if [ "$current_perm" != "440" ]; then
        logging_command "sudo chmod 440 /etc/sudoers && sudo chown root:root /etc/sudoers" \
                        "Set secure permissions for /etc/sudoers" \
                        "Error setting permissions for /etc/sudoers" \
                        "logging"
    else
        echo -e "${green}/etc/sudoers already has correct permissions${reset}"
    fi
fi

if [ -d "/etc/sudoers.d" ]; then
    echo -e "${blue}Setting permissions for /etc/sudoers.d...${reset}"
    sudo chmod 750 /etc/sudoers.d
    sudo chown root:root /etc/sudoers.d
    for file in /etc/sudoers.d/*; do
        if [ -f "$file" ]; then
            sudo chmod 440 "$file"
            sudo chown root:root "$file"
        fi
    done
    echo -e "${green}Permissions set for sudoers.d directory and files${reset}"
fi

# Check for non-root UID 0 users
echo -e "${blue}Checking for non-root users with UID 0...${reset}"
uid_zero_users=$(awk -F: '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)
if [ -n "$uid_zero_users" ]; then
    echo -e "${red}CRITICAL: Found non-root UID 0 users:${reset}"
    echo "$uid_zero_users"
else
    echo -e "${green}No non-root UID 0 users found${reset}"
fi

# Sudo timeout suggestion
echo -e "${blue}Checking sudo timeout configuration...${reset}"
if sudo grep -q "timestamp_timeout" /etc/sudoers /etc/sudoers.d/* 2>/dev/null; then
    echo -e "${green}Sudo timeout is configured${reset}"
else
    echo -e "${blue}Consider adding 'Defaults timestamp_timeout=5' to /etc/sudoers${reset}"
    read -p "Add timeout of 5 minutes to sudoers? [y/n]: " add_timeout
    if [[ "$add_timeout" =~ ^[Yy]$ ]]; then
        echo "Defaults timestamp_timeout=5" | sudo tee -a /etc/sudoers.d/timeout
        sudo chmod 440 /etc/sudoers.d/timeout
        echo -e "${green}Added sudo timeout configuration${reset}"
    fi
fi

echo -e "${blue}Harden sudo for environment and core dumps?${reset}"
read -rp "Apply LD_PRELOAD protection and disable sudo core dumps? [y/n]: " harden_sudo
if [[ "$harden_sudo" =~ ^[Yy]$ ]]; then
    sudoers_file="/etc/sudoers"
    
    # Backup sudoers first
    sudo cp "$sudoers_file" "${sudoers_file}.bak.$(date +%F_%T)"
    
    # Disable LD_PRELOAD preservation
    if ! sudo grep -q '^Defaults\s\+!env_keep\+=LD_PRELOAD' "$sudoers_file"; then
        echo 'Defaults        !env_keep+=LD_PRELOAD' | sudo tee -a "$sudoers_file" >/dev/null
        echo -e "${green}LD_PRELOAD protection added to sudoers.${reset}"
    else
        echo -e "${green}LD_PRELOAD protection already set.${reset}"
    fi

    # Disable core dumps for sudo
    if ! sudo grep -q '^Defaults\s\+!coredump' "$sudoers_file"; then
        echo 'Defaults        !coredump' | sudo tee -a "$sudoers_file" >/dev/null
        echo -e "${green}Core dumps disabled for sudo.${reset}"
    else
        echo -e "${green}Core dumps already disabled for sudo.${reset}"
    fi
fi


status_success 6
echo -e "${green}Sudoers hardening complete${reset}"
exit 0
