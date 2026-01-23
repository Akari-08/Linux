#!/bin/bash
################################################################################
# Century Scripts - Comprehensive User Account Security
# Enhanced for CyberPatriot with full vulnerability detection
# Covers: Hidden admins, UID tricks, shell abuse, password bypass, persistence
################################################################################

source common.sh

# File paths
system_user_file="/etc/passwd"
shadow_file="/etc/shadow"
group_file="/etc/group"

green="\e[92m"
red="\e[91m"
blue="\e[34m"
yellow="\e[93m"
cyan="\e[96m"
white="\e[37m"
reset="\e[0m"
bold="\e[1m"

# Initialize findings counter
FINDINGS_CRITICAL=0
FINDINGS_HIGH=0
FINDINGS_MEDIUM=0

################################################################################
# FUNCTION: Log finding to file
################################################################################
log_finding() {
    local severity="$1"
    local category="$2"
    local description="$3"
    local details="$4"
    
    local log_file="${LOGGING_DIR}/user_audit_findings.txt"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo "[$timestamp] [$severity] [$category] $description" >> "$log_file"
    [ -n "$details" ] && echo "    Details: $details" >> "$log_file"
}

################################################################################
# FUNCTION: Check for hidden root accounts (UID 0)
################################################################################
check_hidden_root_accounts() {
    echo -e "${red}${bold}[CRITICAL] Checking for Hidden Root Accounts (UID 0)${reset}"
    
    local hidden_roots=$(awk -F: '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)
    
    if [ -n "$hidden_roots" ]; then
        echo -e "${red}⚠ CRITICAL: Found hidden root account(s):${reset}"
        echo "$hidden_roots" | while read -r user; do
            echo -e "${red}  • $user (UID=0 - FULL ROOT ACCESS)${reset}"
            log_finding "CRITICAL" "HIDDEN_ROOT" "User $user has UID 0" "Full root privileges"
            FINDINGS_CRITICAL=$((FINDINGS_CRITICAL+ 1))
        done
        
        if YN_prompt "Remove these hidden root accounts?" Y; then
            echo "$hidden_roots" | while read -r user; do
                [ -z "$user" ] && continue
                echo -e "${blue}Removing hidden root: $user${reset}"
                # Change UID first to prevent lockout
                usermod -u $((RANDOM % 50000 + 10000)) "$user" 2>/dev/null
                userdel -rf "$user" 2>/dev/null && echo -e "${green}✓ Removed $user${reset}"
            done
        fi
    else
        echo -e "${green}✓ No hidden root accounts found${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for UID/GID collisions
################################################################################
check_uid_gid_collisions() {
    echo -e "${red}${bold}[HIGH] Checking for UID/GID Collisions${reset}"
    
    # Check duplicate UIDs
    local dup_uids=$(awk -F: '{print $3}' /etc/passwd | sort -n | uniq -d)
    if [ -n "$dup_uids" ]; then
        echo -e "${red}⚠ Found duplicate UIDs:${reset}"
        for uid in $dup_uids; do
            echo -e "${red}  UID $uid used by:${reset}"
            awk -F: -v u="$uid" '$3 == u {print "    • " $1}' /etc/passwd
            log_finding "HIGH" "DUP_UID" "Duplicate UID: $uid" "$(awk -F: -v u="$uid" '$3 == u {print $1}' /etc/passwd | tr '\n' ' ')"
            FINDINGS_HIGH=$((FINDINGS_HIGH+ 1))
        done
    else
        echo -e "${green}✓ No duplicate UIDs${reset}"
    fi
    
    # Check duplicate GIDs
    local dup_gids=$(awk -F: '{print $3}' /etc/group | sort -n | uniq -d)
    if [ -n "$dup_gids" ]; then
        echo -e "${yellow}⚠ Found duplicate GIDs:${reset}"
        for gid in $dup_gids; do
            echo -e "${yellow}  GID $gid used by:${reset}"
            awk -F: -v g="$gid" '$3 == g {print "    • " $1}' /etc/group
            log_finding "MEDIUM" "DUP_GID" "Duplicate GID: $gid" ""
        done
    else
        echo -e "${green}✓ No duplicate GIDs${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for users in reserved UID range (1-999) with login shells
################################################################################
check_reserved_uid_abuse() {
    echo -e "${yellow}${bold}[MEDIUM] Checking for Reserved UID Abuse (1-999)${reset}"
    
    local suspicious=$(awk -F: '$3 > 0 && $3 < 1000 && $7 !~ /(nologin|false|sync|shutdown|halt)$/ {print $1 ":" $3 ":" $7}' /etc/passwd)
    
    if [ -n "$suspicious" ]; then
        echo -e "${yellow}⚠ Users with system UIDs (1-999) but login shells:${reset}"
        echo "$suspicious" | while IFS=: read -r user uid shell; do
            echo -e "${yellow}  • $user (UID: $uid, Shell: $shell)${reset}"
            log_finding "MEDIUM" "RESERVED_UID" "User $user has system UID with login shell" "UID=$uid Shell=$shell"
            FINDINGS_MEDIUM=$((FINDINGS_MEDIUM+ 1))
        done
        echo -e "${cyan}  Review these - legitimate service accounts should have /usr/sbin/nologin${reset}"
    else
        echo -e "${green}✓ No suspicious reserved UID usage${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for empty password fields
################################################################################
check_empty_passwords() {
    echo -e "${red}${bold}[CRITICAL] Checking for Empty Password Fields${reset}"
    
    local empty_pass
    empty_pass=$(awk -F: '$2 == "" {print $1}' /etc/shadow 2>/dev/null)
    
    if [ -n "$empty_pass" ]; then
        echo -e "${red}⚠ CRITICAL: Users with EMPTY passwords (no password required):${reset}"
        echo "$empty_pass" | while read -r user; do
            echo -e "${red}  • $user - CAN LOGIN WITHOUT PASSWORD!${reset}"
            log_finding "CRITICAL" "EMPTY_PASS" "User $user has empty password" "No authentication required"
        done

        # Prompt to lock accounts
        if YN_prompt "Lock these accounts immediately?" Y; then
            echo "$empty_pass" | while read -r user; do
                if passwd -l "$user" 2>/dev/null; then
                    echo -e "${green}✓ Locked $user${reset}"
                else
                    echo -e "${red}✗ Failed to lock $user${reset}"
                fi
            done
            # If accounts are locked, consider criticals handled
            echo -e "${green}✓ Empty password accounts handled.${reset}"
        else
            echo -e "${yellow}⚠ Users not locked. Manual review required!${reset}"
            # Increment only if unhandled
            FINDINGS_CRITICAL=$((FINDINGS_CRITICAL+ 1))
        fi
    else
        echo -e "${green}✓ No empty password fields${reset}"
    fi

    echo ""
}

################################################################################
# FUNCTION: Check for suspicious login shells
################################################################################
check_suspicious_shells() {
    echo -e "${yellow}${bold}[MEDIUM] Checking for Suspicious Login Shells${reset}"
    
    local standard_shells="/bin/bash /bin/sh /usr/bin/bash /bin/dash /usr/sbin/nologin /bin/false /usr/bin/false /sbin/nologin"
    
    # Get all unique shells
    local all_shells=$(awk -F: '{print $7}' /etc/passwd | sort -u)
    
    echo "$all_shells" | while read -r shell; do
        [ -z "$shell" ] && continue
        
        # Check if shell is non-standard
        if ! echo "$standard_shells" | grep -qw "$shell"; then
            # Get users with this shell
            local users=$(awk -F: -v s="$shell" '$7 == s {print $1}' /etc/passwd)
            echo -e "${yellow}⚠ Non-standard shell: $shell${reset}"
            echo -e "${cyan}  Used by: $(echo $users | tr '\n' ' ')${reset}"
            
            # Check if shell exists and is executable
            if [ ! -x "$shell" ]; then
                echo -e "${red}    WARNING: Shell does not exist or is not executable!${reset}"
                log_finding "HIGH" "INVALID_SHELL" "Non-existent/non-executable shell: $shell" "Users: $users"
            else
                # Check if shell is a script (potential backdoor)
                if file "$shell" 2>/dev/null | grep -qi "script\|text"; then
                    echo -e "${red}    WARNING: Shell appears to be a script - possible backdoor!${reset}"
                    log_finding "HIGH" "SCRIPT_SHELL" "Shell is a script: $shell" "Users: $users"
                fi
            fi
        fi
    done
    
    echo -e "${green}✓ Shell audit complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for home directory hijacking
################################################################################
check_home_directory_hijacking() {
    echo -e "${yellow}${bold}[MEDIUM] Checking for Home Directory Hijacking${reset}"
    
    # Users with home directories pointing to sensitive locations
    local suspicious_homes=$(awk -F: '
        $3 >= 1000 && $1 != "nobody" {
            if ($6 == "/root" || $6 == "/etc" || $6 == "/" || $6 ~ /^\/var\//) {
                print $1 ":" $6
            }
        }
    ' /etc/passwd)
    
    if [ -n "$suspicious_homes" ]; then
        echo -e "${yellow}⚠ Users with suspicious home directories:${reset}"
        echo "$suspicious_homes" | while IFS=: read -r user home; do
            echo -e "${yellow}  • $user -> $home${reset}"
            log_finding "MEDIUM" "HOME_HIJACK" "User $user has suspicious home: $home" ""
            FINDINGS_MEDIUM=$((FINDINGS_MEDIUM+ 1))
        done
    else
        echo -e "${green}✓ No home directory hijacking detected${reset}"
    fi
    
    # Check for users sharing home directories
    local shared_homes=$(awk -F: '$3 >= 1000 {print $6}' /etc/passwd | sort | uniq -d)
    if [ -n "$shared_homes" ]; then
        echo -e "${yellow}⚠ Users sharing home directories:${reset}"
        for home in $shared_homes; do
            echo -e "${yellow}  $home shared by:${reset}"
            awk -F: -v h="$home" '$6 == h {print "    • " $1}' /etc/passwd
            log_finding "MEDIUM" "SHARED_HOME" "Shared home directory: $home" ""
        done
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for GECOS field command injection
################################################################################
check_gecos_injection() {
    echo -e "${cyan}${bold}[INFO] Checking for GECOS Field Anomalies${reset}"
    
    # Check for shell metacharacters in GECOS field
    local suspicious_gecos=$(awk -F: '$5 ~ /[;|&$`]/ {print $1 ":" $5}' /etc/passwd)
    
    if [ -n "$suspicious_gecos" ]; then
        echo -e "${yellow}⚠ Users with suspicious GECOS fields:${reset}"
        echo "$suspicious_gecos" | while IFS=: read -r user gecos; do
            echo -e "${yellow}  • $user: $gecos${reset}"
            log_finding "MEDIUM" "GECOS_INJECT" "User $user has suspicious GECOS" "$gecos"
        done
    else
        echo -e "${green}✓ No GECOS anomalies${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check /etc/passwd for 'x' in password field
################################################################################
check_passwd_shadow_sync() {
    echo -e "${red}${bold}[HIGH] Checking passwd/shadow Synchronization${reset}"
    
    # Users without 'x' in password field (password not in shadow)
    local no_shadow=$(awk -F: '$2 != "x" && $2 != "*" && $2 != "!" {print $1 ":" $2}' /etc/passwd)
    
    if [ -n "$no_shadow" ]; then
        echo -e "${red}⚠ Users with password NOT in shadow file:${reset}"
        echo "$no_shadow" | while IFS=: read -r user pass; do
            if [ -z "$pass" ]; then
                echo -e "${red}  • $user - EMPTY (no password!)${reset}"
            else
                echo -e "${red}  • $user - PASSWORD IN PASSWD FILE (insecure!)${reset}"
            fi
            log_finding "HIGH" "NO_SHADOW" "User $user password not in shadow" ""
            FINDINGS_HIGH=$((FINDINGS_HIGH+ 1))
        done
        
        echo -e "${cyan}  Run 'pwconv' to move passwords to shadow file${reset}"
        if YN_prompt "Run pwconv to fix?" Y; then
            pwconv && echo -e "${green}✓ Password conversion complete${reset}"
        fi
    else
        echo -e "${green}✓ All passwords properly in shadow file${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for users with excessive group memberships
################################################################################
check_excessive_groups() {
    echo -e "${cyan}${bold}[INFO] Checking for Excessive Group Memberships${reset}"
    
    # Privileged groups to flag
    local priv_groups="sudo wheel admin root docker lxd disk shadow"
    
    while IFS=: read -r user _ uid _; do
        [ "$uid" -lt 1000 ] && continue
        [ "$user" = "nobody" ] && continue
        
        local user_groups=$(groups "$user" 2>/dev/null | cut -d: -f2)
        local priv_count=0
        local found_groups=""
        
        for grp in $priv_groups; do
            if echo "$user_groups" | grep -qw "$grp"; then
                priv_count=$((priv_count+ 1))
                found_groups="$found_groups $grp"
            fi
        done
        
        if [ "$priv_count" -gt 1 ]; then
            echo -e "${yellow}⚠ $user is in multiple privileged groups:$found_groups${reset}"
            log_finding "MEDIUM" "EXCESS_GROUPS" "User $user in multiple privileged groups" "$found_groups"
        fi
    done < /etc/passwd
    
    echo -e "${green}✓ Group membership audit complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Detect .bashrc/.profile backdoors
################################################################################
check_shell_rc_backdoors() {
    echo -e "${yellow}${bold}[HIGH] Checking for Shell RC Backdoors${reset}"
    
    local suspicious_patterns="nc |ncat |netcat |/dev/tcp|/dev/udp|curl.*\||wget.*\||python.*-c|perl.*-e|ruby.*-e|bash.*-i|mkfifo|mknod.*p"
    
    # Check all user .bashrc and .profile files
    for home in /home/* /root; do
        [ ! -d "$home" ] && continue
        
        for rc_file in "$home/.bashrc" "$home/.bash_profile" "$home/.profile" "$home/.bash_login" "$home/.bash_logout"; do
            [ ! -f "$rc_file" ] && continue
            
            local found=$(grep -En "$suspicious_patterns" "$rc_file" 2>/dev/null)
            if [ -n "$found" ]; then
                echo -e "${red}⚠ Suspicious content in $rc_file:${reset}"
                echo "$found" | while read -r line; do
                    echo -e "${red}    $line${reset}"
                done
                log_finding "HIGH" "RC_BACKDOOR" "Suspicious content in $rc_file" "$found"
                FINDINGS_HIGH=$((FINDINGS_HIGH+ 1))
            fi
            
            # Check for alias hijacking
            local alias_hijack=$(grep -E "^alias (sudo|su|ssh|passwd|login)=" "$rc_file" 2>/dev/null)
            if [ -n "$alias_hijack" ]; then
                echo -e "${red}⚠ Alias hijacking in $rc_file:${reset}"
                echo -e "${red}    $alias_hijack${reset}"
                log_finding "HIGH" "ALIAS_HIJACK" "Alias hijacking in $rc_file" "$alias_hijack"
                FINDINGS_HIGH=$((FINDINGS_HIGH+ 1))
            fi
        done
    done
    
    # Check /etc/profile.d for backdoors
    if [ -d /etc/profile.d ]; then
        for script in /etc/profile.d/*.sh; do
            [ ! -f "$script" ] && continue
            
            local found=$(grep -En "$suspicious_patterns" "$script" 2>/dev/null)
            if [ -n "$found" ]; then
                echo -e "${red}⚠ Suspicious content in $script:${reset}"
                echo "$found"
                log_finding "HIGH" "PROFILED_BACKDOOR" "Suspicious script in profile.d" "$script"
                FINDINGS_HIGH=$((FINDINGS_HIGH+ 1))
            fi
        done
    fi
    
    echo -e "${green}✓ Shell RC audit complete${reset}"
    echo ""
}

################################################################################
# MAIN EXECUTION - Run all checks
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century User Account Security Audit${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Run comprehensive checks
check_hidden_root_accounts
check_uid_gid_collisions
check_reserved_uid_abuse
check_empty_passwords
check_passwd_shadow_sync
check_suspicious_shells
check_home_directory_hijacking
check_gecos_injection
check_excessive_groups
check_shell_rc_backdoors

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        User List Management${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Get a list of users from the system with UID >= 1000 excluding "nobody"
system_users=$(awk -F: '$1 != "nobody" && $3 >= 1000 {print $1}' $system_user_file)


####################################################################################################

echo -e "${blue}Reseting permissions...${reset}"

# Read the third line of the status file
status=$(sed -n '3p' $CENTURY_ROOT/status.txt)

# Only proceed if the status is not 0
if [ "$status" -ne 0 ]; then
    echo "Resetting permissions..."
    logging_command "sudo bash permissions.sh" "Permissions set successfully" "Error: Failed to set permissions" "logging"
else
    echo "Skipping permissions reset because status is 0"
fi

# Open the user list file in a text editor
gedit user_list.txt

# Read the updated user list from the file
readarray -t user_list < user_list.txt

echo -e "${blue}Removing immutable from passwd, group, and shadow...${reset}"

# Remove immutable attribute from /etc/passwd, /etc/group, and /etc/shadow
sudo chattr -i "/etc/passwd"
sudo chattr -i "/etc/group"
sudo chattr -i "/etc/shadow"

# Check for users on the system with UID >= 1000 (excluding "nobody") not in the updated user list
for user in $system_users; do
    if ! grep -qw "$user" <<<"${user_list[*]}"; then
        read -rp "User '$user' exists on the system but is not in the updated user list. Do you want to remove it? (y/n): " choice
        case "$choice" in
            y|Y )
                # Kill all processes by the user first
                sudo pkill -9 -u "$user" 2>/dev/null || true
                sudo pkill -u "$user" 2>/dev/null || true

                # Force remove user with all files
                sudo userdel -rf "$user" 2>/dev/null || true

                # Also remove from group if exists as primary group
                sudo groupdel "$user" 2>/dev/null || true
                # sudo rm -r /home/$user   
                echo -e "${green}User '$user' removed.${reset}"
                echo -e "${green}Removed user: '$user'${reset}" >> /home/"$SUDO_USER"/Linux/century/logging/users.txt
                seperator || true
                ;;
            * )
                echo -e "${red}User '$user' not removed.${reset}"
                ;;
        esac
    fi
done

# Check if hidden users should be removed 
number_of_hidden_users=$(awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd | wc -l)
echo -e "Number of hidden users found: ${blue} $number_of_hidden_users ${reset}"
if [ "$number_of_hidden_users" -ne 0 ]; then
    read -rp "Do you want to remove hidden users? (y/n): " hidden
else
    hidden='n'
fi
if [ "$hidden" == 'y' ]; then
    number_of_hidden_users=$(awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd | wc -l)
    all_hidden_users=$(awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)
    
    if [ "$number_of_hidden_users" -gt 0 ]; then
        echo -e "${red}Number of hidden users found: $number_of_hidden_users${reset}"
        echo -e "${red}Hidden users found: $all_hidden_users${reset}"
        sudo bash "hidden_users.sh"
    else
        echo -e "${green}No hidden users found.${reset}"
    fi
fi

# Opening the passwd file
read -rp "Do you want to open the passwd file to vefify? (y/n): " open
if [ "$open" == 'y' ]; then
    sudo nano /etc/passwd
fi

read -rp "Do you want to fix the sudoers? (y/n): " sudoer
if [ "$sudoer" == 'y' ]; then 
    sudo bash sudoers.sh
fi

echo -e "${green}Unauthorized users removed.${reset}"

status_success 5

exit 0


