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
            ((FINDINGS_CRITICAL++))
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
            ((FINDINGS_HIGH++))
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
            ((FINDINGS_MEDIUM++))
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
    
    # Truly empty passwords (can login without password)
    local empty_pass=$(awk -F: '$2 == "" {print $1}' /etc/shadow 2>/dev/null)
    
    if [ -n "$empty_pass" ]; then
        echo -e "${red}⚠ CRITICAL: Users with EMPTY passwords (no password required):${reset}"
        echo "$empty_pass" | while read -r user; do
            echo -e "${red}  • $user - CAN LOGIN WITHOUT PASSWORD!${reset}"
            log_finding "CRITICAL" "EMPTY_PASS" "User $user has empty password" "No authentication required"
            ((FINDINGS_CRITICAL++))
        done
        
        if YN_prompt "Lock these accounts immediately?" Y; then
            echo "$empty_pass" | while read -r user; do
                passwd -l "$user" 2>/dev/null && echo -e "${green}✓ Locked $user${reset}"
            done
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
            ((FINDINGS_MEDIUM++))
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
            ((FINDINGS_HIGH++))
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
                ((priv_count++))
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
                ((FINDINGS_HIGH++))
            fi
            
            # Check for alias hijacking
            local alias_hijack=$(grep -E "^alias (sudo|su|ssh|passwd|login)=" "$rc_file" 2>/dev/null)
            if [ -n "$alias_hijack" ]; then
                echo -e "${red}⚠ Alias hijacking in $rc_file:${reset}"
                echo -e "${red}    $alias_hijack${reset}"
                log_finding "HIGH" "ALIAS_HIJACK" "Alias hijacking in $rc_file" "$alias_hijack"
                ((FINDINGS_HIGH++))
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
                ((FINDINGS_HIGH++))
            fi
        done
    fi
    
    echo -e "${green}✓ Shell RC audit complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for password hash manipulation in shadow file
################################################################################
check_shadow_hash_manipulation() {
    echo -e "${red}${bold}[CRITICAL] Checking for Password Hash Manipulation${reset}"
    
    # Check for weak/known hash prefixes that indicate weak algorithms
    # $1$ = MD5 (weak), $5$ = SHA-256 (acceptable), $6$ = SHA-512 (good), $y$ = yescrypt (good)
    # Note: $2a$/$2b$/$2y$ = bcrypt is STRONG, only $1$ (MD5) is weak
    # DES hashes are 13 chars with no $ prefix - very rare on modern systems
    local weak_hashes=$(awk -F: '$2 ~ /^\$1\$/ {print $1}' /etc/shadow 2>/dev/null)
    
    if [ -n "$weak_hashes" ]; then
        echo -e "${yellow}⚠ Users with weak MD5 password hashes:${reset}"
        echo "$weak_hashes" | while read -r user; do
            echo -e "${yellow}  • $user (uses MD5 - consider upgrading to SHA-512)${reset}"
        done
        log_finding "MEDIUM" "WEAK_HASH" "Weak MD5 password hashes found" "$weak_hashes"
    else
        echo -e "${green}✓ No weak MD5 hashes found${reset}"
    fi
    
    # Check for users with very short hash fields (possible manipulation)
    # Modern hashes are 40+ characters. Exclude locked accounts (!,*,!!) and empty fields
    local short_hashes=$(awk -F: 'length($2) > 2 && length($2) < 30 && $2 !~ /^[!*]/ && $2 !~ /^!!/ {print $1 ":" length($2)}' /etc/shadow 2>/dev/null)
    if [ -n "$short_hashes" ]; then
        echo -e "${yellow}⚠ Users with unusually short password fields (review manually):${reset}"
        echo "$short_hashes" | while IFS=: read -r user len; do
            echo -e "${yellow}  • $user (length: $len)${reset}"
        done
        log_finding "MEDIUM" "SHORT_HASH" "Unusual password field length" "$short_hashes"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for .ssh directory backdoors
################################################################################
check_ssh_directory_backdoors() {
    echo -e "${red}${bold}[CRITICAL] Checking for SSH Directory Backdoors${reset}"
    
    for home in /home/* /root; do
        [ ! -d "$home" ] && continue
        local user=$(basename "$home")
        local ssh_dir="$home/.ssh"
        
        if [ -d "$ssh_dir" ]; then
            # Check for unusual files in .ssh
            local unusual_files=$(find "$ssh_dir" -type f ! -name "authorized_keys" ! -name "authorized_keys2" ! -name "id_*" ! -name "known_hosts" ! -name "config" 2>/dev/null)
            if [ -n "$unusual_files" ]; then
                echo -e "${yellow}⚠ Unusual files in $ssh_dir:${reset}"
                echo "$unusual_files" | while read -r f; do
                    echo -e "${yellow}    • $f${reset}"
                done
            fi
            
            # Check for overly permissive authorized_keys
            for keyfile in "$ssh_dir/authorized_keys" "$ssh_dir/authorized_keys2"; do
                [ ! -f "$keyfile" ] && continue
                local perms=$(stat -c "%a" "$keyfile" 2>/dev/null)
                if [ "$perms" != "600" ] && [ "$perms" != "644" ]; then
                    echo -e "${yellow}⚠ $keyfile has unusual permissions: $perms${reset}"
                fi
                
                # Check for no-* options that weaken security
                local weak_opts=$(grep -E "no-agent-forwarding|no-port-forwarding|no-pty|no-user-rc|no-X11-forwarding" "$keyfile" 2>/dev/null | wc -l)
                local key_count=$(grep -c "^ssh-" "$keyfile" 2>/dev/null || echo 0)
                
                if [ "$key_count" -gt 0 ] && [ "$weak_opts" -eq 0 ]; then
                    echo -e "${cyan}  $user has $key_count SSH key(s) without restrictions${reset}"
                fi
            done
            
            # Check ssh_config for ProxyCommand abuse
            if [ -f "$ssh_dir/config" ]; then
                local proxy=$(grep -i "ProxyCommand" "$ssh_dir/config" 2>/dev/null | grep -v "^#")
                if [ -n "$proxy" ]; then
                    echo -e "${yellow}⚠ ProxyCommand in $user SSH config:${reset}"
                    echo -e "${yellow}    $proxy${reset}"
                    log_finding "MEDIUM" "SSH_PROXY" "ProxyCommand in user SSH config" "$user: $proxy"
                fi
            fi
        fi
    done
    
    echo -e "${green}✓ SSH directory audit complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for cron persistence per user
################################################################################
check_user_cron_persistence() {
    echo -e "${yellow}${bold}[HIGH] Checking for User Cron Persistence${reset}"
    
    local crontab_dir="/var/spool/cron/crontabs"
    
    if [ -d "$crontab_dir" ]; then
        for crontab in "$crontab_dir"/*; do
            [ ! -f "$crontab" ] && continue
            local user=$(basename "$crontab")
            
            # Skip if crontab is empty
            local entries=$(grep -v "^#" "$crontab" 2>/dev/null | grep -v "^$")
            [ -z "$entries" ] && continue
            
            # Check for backdoor patterns
            local suspicious=$(echo "$entries" | grep -E "$SUSPICIOUS_CMD_PATTERNS" 2>/dev/null)
            if [ -n "$suspicious" ]; then
                echo -e "${red}⚠ SUSPICIOUS cron entry for $user:${reset}"
                echo -e "${red}    $suspicious${reset}"
                log_finding "CRITICAL" "CRON_BACKDOOR" "Suspicious user cron" "$user: $suspicious"
                ((FINDINGS_CRITICAL++))
            fi
            
            # Check for unusual scheduling (every minute = suspicious)
            local every_min=$(echo "$entries" | grep "^\*[[:space:]]\+\*" 2>/dev/null)
            if [ -n "$every_min" ]; then
                echo -e "${yellow}⚠ $user has cron job running every minute:${reset}"
                echo -e "${yellow}    $every_min${reset}"
            fi
        done
    fi
    
    echo -e "${green}✓ User cron persistence check complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for suspicious environment files
################################################################################
check_environment_persistence() {
    echo -e "${yellow}${bold}[HIGH] Checking for Environment Variable Persistence${reset}"
    
    # System-wide environment files
    local env_files="/etc/environment /etc/profile /etc/bash.bashrc /etc/zsh/zshrc"
    
    for file in $env_files; do
        [ ! -f "$file" ] && continue
        
        # Check for LD_PRELOAD, LD_LIBRARY_PATH manipulation
        local ld_manip=$(grep -E "^(export\s+)?(LD_PRELOAD|LD_LIBRARY_PATH)=" "$file" 2>/dev/null | grep -v "^#")
        if [ -n "$ld_manip" ]; then
            echo -e "${red}⚠ CRITICAL: Library path manipulation in $file:${reset}"
            echo -e "${red}    $ld_manip${reset}"
            log_finding "CRITICAL" "LD_INJECT" "Library injection in environment" "$file: $ld_manip"
            ((FINDINGS_CRITICAL++))
        fi
        
        # Check for PATH manipulation that adds /tmp or unusual directories
        local path_manip=$(grep -E "^(export\s+)?PATH=.*(/tmp|/var/tmp|/dev/shm)" "$file" 2>/dev/null | grep -v "^#")
        if [ -n "$path_manip" ]; then
            echo -e "${red}⚠ Suspicious PATH modification in $file:${reset}"
            echo -e "${red}    $path_manip${reset}"
            log_finding "HIGH" "PATH_HIJACK" "PATH includes temp directories" "$file"
            ((FINDINGS_HIGH++))
        fi
    done
    
    # Check /etc/profile.d for backdoors
    if [ -d /etc/profile.d ]; then
        for script in /etc/profile.d/*.sh; do
            [ ! -f "$script" ] && continue
            
            local backdoor=$(grep -E "$SUSPICIOUS_CMD_PATTERNS" "$script" 2>/dev/null | grep -v "^#")
            if [ -n "$backdoor" ]; then
                echo -e "${red}⚠ BACKDOOR in profile.d script: $script${reset}"
                echo -e "${red}    $backdoor${reset}"
                log_finding "CRITICAL" "PROFILE_BACKDOOR" "Backdoor in profile.d" "$script"
                ((FINDINGS_CRITICAL++))
            fi
        done
    fi
    
    echo -e "${green}✓ Environment persistence check complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for login bypass via PAM
################################################################################
check_pam_login_bypass() {
    echo -e "${yellow}${bold}[HIGH] Checking for PAM Login Bypass${reset}"
    
    # Check for pam_permit anywhere in critical PAM files
    local critical_pam="common-auth login sshd sudo su"
    
    for pam_file in $critical_pam; do
        local full_path="/etc/pam.d/$pam_file"
        [ ! -f "$full_path" ] && continue
        
        local permit=$(grep "pam_permit.so" "$full_path" 2>/dev/null | grep -v "^#")
        if [ -n "$permit" ]; then
            echo -e "${red}⚠ CRITICAL: pam_permit in $pam_file (authentication bypass!)${reset}"
            echo -e "${red}    $permit${reset}"
            log_finding "CRITICAL" "PAM_BYPASS" "pam_permit allows login without password" "$pam_file"
            ((FINDINGS_CRITICAL++))
        fi
        
        # Check for nullok in critical places
        local nullok=$(grep "nullok" "$full_path" 2>/dev/null | grep -v "^#")
        if [ -n "$nullok" ]; then
            echo -e "${yellow}⚠ nullok in $pam_file (allows empty passwords)${reset}"
            log_finding "HIGH" "PAM_NULLOK" "nullok allows empty password" "$pam_file"
        fi
    done
    
    echo -e "${green}✓ PAM login bypass check complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for users with valid shells but locked in shadow
################################################################################
check_shell_shadow_mismatch() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for Shell/Shadow Mismatches${reset}"
    
    # Users with login shells but locked passwords (might be intentional)
    local mismatch=$(awk -F: '
        NR==FNR {shadow[$1]=$2; next}
        $7 !~ /(nologin|false)$/ && $3 >= 1000 && $1 != "nobody" {
            if (shadow[$1] ~ /^[!*]/) {
                print $1 " has login shell but locked password"
            }
        }
    ' /etc/shadow /etc/passwd 2>/dev/null)
    
    if [ -n "$mismatch" ]; then
        echo -e "${cyan}Users with login shells but locked passwords:${reset}"
        echo "$mismatch" | while read -r line; do
            echo -e "${cyan}  • $line${reset}"
        done
        echo -e "${cyan}  (This may be intentional for key-only authentication)${reset}"
    else
        echo -e "${green}✓ No shell/shadow mismatches found${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for systemd user services
################################################################################
check_systemd_user_services() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for Systemd User Services${reset}"
    
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user=$(basename "$home")
        local systemd_user="$home/.config/systemd/user"
        
        if [ -d "$systemd_user" ]; then
            local services=$(find "$systemd_user" -name "*.service" -o -name "*.timer" 2>/dev/null)
            if [ -n "$services" ]; then
                echo -e "${yellow}⚠ User $user has systemd user services:${reset}"
                echo "$services" | while read -r svc; do
                    echo -e "    • $svc"
                    
                    # Check for suspicious ExecStart
                    local execstart=$(grep "^ExecStart" "$svc" 2>/dev/null)
                    if echo "$execstart" | grep -qE "$SUSPICIOUS_CMD_PATTERNS"; then
                        echo -e "${red}      ⚠ SUSPICIOUS: $execstart${reset}"
                        log_finding "HIGH" "SYSTEMD_USER" "Suspicious user service" "$user: $svc"
                        ((FINDINGS_HIGH++))
                    fi
                done
            fi
        fi
    done
    
    echo -e "${green}✓ Systemd user services check complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for XDG autostart persistence
################################################################################
check_xdg_autostart() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for XDG Autostart Persistence${reset}"
    
    # Check system-wide autostart
    if [ -d /etc/xdg/autostart ]; then
        for desktop in /etc/xdg/autostart/*.desktop; do
            [ ! -f "$desktop" ] && continue
            
            local exec=$(grep "^Exec=" "$desktop" 2>/dev/null | cut -d= -f2-)
            if echo "$exec" | grep -qE "$SUSPICIOUS_CMD_PATTERNS"; then
                echo -e "${red}⚠ Suspicious autostart: $desktop${reset}"
                echo -e "${red}    Exec: $exec${reset}"
                log_finding "HIGH" "XDG_AUTOSTART" "Suspicious autostart entry" "$desktop"
                ((FINDINGS_HIGH++))
            fi
        done
    fi
    
    # Check user autostart directories
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user=$(basename "$home")
        local autostart="$home/.config/autostart"
        
        if [ -d "$autostart" ]; then
            for desktop in "$autostart"/*.desktop; do
                [ ! -f "$desktop" ] && continue
                
                local exec=$(grep "^Exec=" "$desktop" 2>/dev/null | cut -d= -f2-)
                echo -e "${cyan}  $user autostart: $(basename "$desktop")${reset}"
                
                if echo "$exec" | grep -qE "$SUSPICIOUS_CMD_PATTERNS"; then
                    echo -e "${red}    ⚠ SUSPICIOUS: $exec${reset}"
                    log_finding "HIGH" "USER_AUTOSTART" "Suspicious user autostart" "$user: $desktop"
                    ((FINDINGS_HIGH++))
                fi
            done
        fi
    done
    
    echo -e "${green}✓ XDG autostart check complete${reset}"
    echo ""
}

# Suspicious command patterns
SUSPICIOUS_CMD_PATTERNS="nc |ncat |netcat |/dev/tcp|/dev/udp|curl.*\||wget.*\||python.*-c|perl.*-e|ruby.*-e|bash.*-i|mkfifo|mknod.*p|socat|telnet.*\||base64.*-d|openssl.*s_client"

################################################################################
# MAIN EXECUTION - Run all checks
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century User Account Security Audit${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Run comprehensive checks - Original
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

# Run enhanced checks - New
check_shadow_hash_manipulation
check_ssh_directory_backdoors
check_user_cron_persistence
check_environment_persistence
check_pam_login_bypass
check_shell_shadow_mismatch
check_systemd_user_services
check_xdg_autostart

################################################################################
# PHASE III: Linux Mint 21 Specific User Persistence Detection
# Detects Mint-specific user session and desktop backdoors
################################################################################

check_mint_user_persistence() {
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        Phase III: Mint User Persistence Detection${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    # Check if running on Linux Mint
    if [ ! -f /etc/linuxmint/info ] && ! grep -qi "mint" /etc/os-release 2>/dev/null; then
        echo -e "${cyan}Not running on Linux Mint - skipping Mint user checks${reset}"
        return
    fi
    
    echo -e "${cyan}Detected: Linux Mint - Running Mint-specific user persistence checks${reset}"
    echo ""
    
    # Declare loop variables before loops for efficiency
    local user home cinnamon_dir cinnamon_share script exec name desktop_file
    local user_actions nemo_scripts gtk_bookmarks desktop keybindings startup
    local mintinstall_conf custom_repos
    
    ############################################################################
    # PHASE III: Cinnamon User Session Files
    # Why setters use it: Session scripts run at every login
    # Why teams miss it: Session configs look like desktop preferences
    ############################################################################
    echo -e "${yellow}${bold}[HIGH] Checking Cinnamon User Session Files${reset}"
    
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        user=$(basename "$home")
        # Validate username (alphanumeric, underscore, hyphen only)
        if ! echo "$user" | grep -qE '^[a-zA-Z0-9_-]+$'; then
            continue
        fi
        
        # Check .cinnamon directory
        cinnamon_dir="$home/.cinnamon"
        if [ -d "$cinnamon_dir" ]; then
            # Check for startup scripts
            if [ -d "$cinnamon_dir/scripts" ]; then
                echo -e "${cyan}$user has Cinnamon scripts:${reset}"
                for script in "$cinnamon_dir/scripts"/*; do
                    [ ! -f "$script" ] && continue
                    echo "  • $(basename "$script")"
                    
                    if grep -qE "nc |netcat|curl|wget|python.*-c|bash.*-i" "$script" 2>/dev/null; then
                        echo -e "${red}    ⚠ SUSPICIOUS CONTENT${reset}"
                        ((FINDINGS_HIGH++))
                    fi
                done
            fi
            
            # Check for session data modifications
            if [ -f "$cinnamon_dir/configs/menu.json" ]; then
                # Could contain malicious app entries
                if grep -qE "bash.*-c|python.*-c|nc |curl " "$cinnamon_dir/configs/menu.json" 2>/dev/null; then
                    echo -e "${yellow}⚠ $user has suspicious Cinnamon menu entries${reset}"
                fi
            fi
        fi
        
        # Check .local/share/cinnamon
        cinnamon_share="$home/.local/share/cinnamon"
        if [ -d "$cinnamon_share" ]; then
            # Check favorites/quicklauncher for suspicious apps
            if [ -f "$cinnamon_share/favorites.json" ]; then
                if grep -qE "/tmp/|/var/tmp/|/dev/shm/|\.sh|bash|python" "$cinnamon_share/favorites.json" 2>/dev/null; then
                    echo -e "${yellow}⚠ $user has suspicious Cinnamon favorites${reset}"
                fi
            fi
        fi
    done
    echo ""
    
    ############################################################################
    # PHASE III: Nemo (File Manager) Bookmarks/Scripts
    # Why setters use it: Bookmarks can point to scripts
    # Why teams miss it: Bookmarks seem like user preferences
    ############################################################################
    echo -e "${yellow}${bold}[HIGH] Checking Nemo User Configuration${reset}"
    
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        user=$(basename "$home")
        # Validate username
        if ! echo "$user" | grep -qE '^[a-zA-Z0-9_-]+$'; then
            continue
        fi
        
        # Check Nemo scripts directory (runs when right-clicking)
        nemo_scripts="$home/.local/share/nemo/scripts"
        if [ -d "$nemo_scripts" ]; then
            echo -e "${cyan}$user has Nemo scripts:${reset}"
            for script in "$nemo_scripts"/*; do
                [ ! -f "$script" ] && continue
                echo "  • $(basename "$script")"
                
                # Check for suspicious content
                if grep -qE "nc |netcat|curl|wget|python.*-c|/dev/tcp|base64" "$script" 2>/dev/null; then
                    echo -e "${red}    ⚠ SUSPICIOUS SCRIPT${reset}"
                    ((FINDINGS_HIGH++))
                fi
            done
        fi
        
        # Check GTK bookmarks for suspicious locations
        gtk_bookmarks="$home/.config/gtk-3.0/bookmarks"
        if [ -f "$gtk_bookmarks" ]; then
            # Check for bookmarks to sensitive/temp locations
            if grep -qE "file:///tmp/|file:///var/tmp/|file:///dev/shm/|file:///root/" "$gtk_bookmarks" 2>/dev/null; then
                echo -e "${yellow}⚠ $user has bookmarks to sensitive locations${reset}"
                grep -E "file:///tmp/|file:///var/tmp/|file:///root/" "$gtk_bookmarks" 2>/dev/null | sed 's/^/    /'
            fi
        fi
    done
    echo ""
    
    ############################################################################
    # PHASE III: Mint User Desktop Files Tampering
    # Why setters use it: Desktop files control app launching
    # Why teams miss it: Desktop files look like shortcuts
    ############################################################################
    echo -e "${cyan}${bold}[MEDIUM] Checking User Desktop Files${reset}"
    
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        user=$(basename "$home")
        # Validate username
        if ! echo "$user" | grep -qE '^[a-zA-Z0-9_-]+$'; then
            continue
        fi
        desktop="$home/Desktop"
        
        if [ -d "$desktop" ]; then
            for desktop_file in "$desktop"/*.desktop; do
                [ ! -f "$desktop_file" ] && continue
                
                exec=$(grep "^Exec=" "$desktop_file" 2>/dev/null | cut -d= -f2-)
                name=$(grep "^Name=" "$desktop_file" 2>/dev/null | cut -d= -f2-)
                
                # Check for script execution
                if echo "$exec" | grep -qE "bash.*-c|python.*-c|sh .*-c|perl.*-e"; then
                    echo -e "${yellow}⚠ $user desktop file runs script: $name${reset}"
                    echo "    $exec"
                fi
                
                # Check for terminal=true with hidden execution
                if grep -q "^Terminal=false" "$desktop_file" && echo "$exec" | grep -qE "nc |curl|wget"; then
                    echo -e "${red}⚠ Hidden network command in: $name${reset}"
                    ((FINDINGS_HIGH++))
                fi
            done
        fi
    done
    echo ""
    
    ############################################################################
    # PHASE III: Mint User dconf/gsettings Backdoors
    # Why setters use it: dconf stores desktop settings, can run commands
    # Why teams miss it: dconf is binary database, hard to inspect
    ############################################################################
    echo -e "${cyan}${bold}[MEDIUM] Checking User dconf Settings${reset}"
    
    if command -v dconf &>/dev/null; then
        for home in /home/*; do
            [ ! -d "$home" ] && continue
            user=$(basename "$home")
            # Validate username for safe sudo usage
            if ! echo "$user" | grep -qE '^[a-zA-Z0-9_-]+$'; then
                continue
            fi
            # Verify user exists in system
            if ! id "$user" &>/dev/null; then
                continue
            fi
            
            # Check for custom keybindings that run commands
            keybindings=$(sudo -u "$user" dconf dump /org/cinnamon/desktop/keybindings/ 2>/dev/null | grep -E "command=|binding=")
            if [ -n "$keybindings" ]; then
                # Check for suspicious commands in keybindings
                if echo "$keybindings" | grep -qE "bash|python|nc |curl|wget|/tmp/"; then
                    echo -e "${yellow}⚠ $user has suspicious keybindings${reset}"
                    echo "$keybindings" | grep -E "bash|python|nc |curl|wget|/tmp/" | head -3 | sed 's/^/    /'
                fi
            fi
            
            # Check for startup applications in dconf
            startup=$(sudo -u "$user" dconf dump /org/cinnamon/desktop/session/autostart/ 2>/dev/null)
            if [ -n "$startup" ]; then
                echo -e "${cyan}$user dconf autostart entries found${reset}"
            fi
        done
    fi
    echo ""
    
    ############################################################################
    # PHASE III: mintinstall User Configuration
    # Why setters use it: Can add malicious package sources
    # Why teams miss it: Package manager settings seem legitimate
    ############################################################################
    echo -e "${cyan}${bold}[MEDIUM] Checking Mint Software Manager User Settings${reset}"
    
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        user=$(basename "$home")
        # Validate username
        if ! echo "$user" | grep -qE '^[a-zA-Z0-9_-]+$'; then
            continue
        fi
        
        # Check mintinstall user config
        mintinstall_conf="$home/.config/mintinstall"
        if [ -d "$mintinstall_conf" ]; then
            # Check for custom repositories
            if [ -f "$mintinstall_conf/sources.list" ]; then
                custom_repos=$(grep -v "^#" "$mintinstall_conf/sources.list" 2>/dev/null | grep -v "linuxmint\|ubuntu\|canonical")
                if [ -n "$custom_repos" ]; then
                    echo -e "${yellow}⚠ $user has custom mintinstall repos:${reset}"
                    echo "$custom_repos" | sed 's/^/    /'
                fi
            fi
        fi
    done
    echo ""
}

# Run Phase III Mint user checks
check_mint_user_persistence

################################################################################
# PHASE IV: Scoring Engine Awareness for User Management
# These catch over-hardening mistakes and scoring traps
################################################################################
check_user_scoring_traps() {
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        Phase IV: User Scoring Engine Awareness${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    ############################################################################
    # Check for potential scoring admin accounts
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Identifying Potential Required Admin Accounts${reset}"
    
    local admin_users=$(getent group sudo 2>/dev/null | cut -d: -f4 | tr ',' '\n')
    local wheel_users=$(getent group admin 2>/dev/null | cut -d: -f4 | tr ',' '\n')
    
    echo -e "${cyan}Users in sudo/admin groups (may be required):${reset}"
    for user in $admin_users $wheel_users; do
        [ -z "$user" ] && continue
        
        # Check if this looks like a scoring-related account
        if echo "$user" | grep -qiE "cyberpatriot|cpad|admin|sysadmin|operator"; then
            echo -e "${yellow}  ⚠ $user - LIKELY REQUIRED ADMIN${reset}"
            log_scoring_warning "REQUIRED_USER" "$user appears to be a required admin" "Do NOT remove without checking README"
        else
            echo -e "  • $user"
        fi
    done
    echo ""
    
    ############################################################################
    # Warn about users that should NOT be removed
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] System Users That Should Not Be Removed${reset}"
    
    local protected_users="root daemon bin sys sync games man lp mail news uucp proxy www-data backup list irc gnats nobody systemd-network systemd-resolve messagebus syslog _apt lightdm gdm"
    
    echo -e "${cyan}These users are required for system operation:${reset}"
    echo -e "  ${protected_users}" | fold -s -w 60 | sed 's/^/  /'
    echo ""
    
    ############################################################################
    # Check for locked admin accounts (could lose points)
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Checking for Improperly Locked Admin Accounts${reset}"
    
    for user in $admin_users $wheel_users; do
        [ -z "$user" ] && continue
        
        # Check if account is locked in shadow
        local shadow_entry=$(getent shadow "$user" 2>/dev/null)
        if echo "$shadow_entry" | grep -qE "^[^:]+:[\!\*]"; then
            # Account is locked
            echo -e "${yellow}⚠ Admin account '$user' is LOCKED${reset}"
            echo -e "    This may cause point loss if they need to be usable"
            log_scoring_warning "LOCKED_ADMIN" "Admin account $user is locked" "Verify with README if this should be unlocked"
        fi
    done
    echo ""
    
    ############################################################################
    # Check password policy values for scoring compliance
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Checking Password Policy Values${reset}"
    
    if [ -f /etc/login.defs ]; then
        local pass_max=$(grep "^PASS_MAX_DAYS" /etc/login.defs 2>/dev/null | awk '{print $2}')
        local pass_min=$(grep "^PASS_MIN_DAYS" /etc/login.defs 2>/dev/null | awk '{print $2}')
        local pass_warn=$(grep "^PASS_WARN_AGE" /etc/login.defs 2>/dev/null | awk '{print $2}')
        local pass_minlen=$(grep "^PASS_MIN_LEN" /etc/login.defs 2>/dev/null | awk '{print $2}')
        
        echo -e "${cyan}Current settings:${reset}"
        echo "  PASS_MAX_DAYS: ${pass_max:-not set}"
        echo "  PASS_MIN_DAYS: ${pass_min:-not set}"
        echo "  PASS_WARN_AGE: ${pass_warn:-not set}"
        echo "  PASS_MIN_LEN: ${pass_minlen:-not set}"
        
        # Common scoring requirements
        if [ -n "$pass_max" ] && [ "$pass_max" -gt 90 ]; then
            echo -e "${yellow}⚠ PASS_MAX_DAYS > 90 may not score (typical: 30-90)${reset}"
        fi
        if [ -n "$pass_min" ] && [ "$pass_min" -lt 1 ]; then
            echo -e "${yellow}⚠ PASS_MIN_DAYS < 1 may not score (typical: 1-7)${reset}"
        fi
        if [ -n "$pass_warn" ] && [ "$pass_warn" -lt 7 ]; then
            echo -e "${yellow}⚠ PASS_WARN_AGE < 7 may not score (typical: 7-14)${reset}"
        fi
    fi
    echo ""
    
    ############################################################################
    # Check for users in multiple privileged groups (may need some)
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Checking Privileged Group Memberships${reset}"
    
    local priv_groups="sudo wheel admin docker lxd"
    
    for user in $(awk -F: '$3 >= 1000 && $1 != "nobody" {print $1}' /etc/passwd); do
        local user_groups=$(groups "$user" 2>/dev/null)
        local priv_count=0
        local found_groups=""
        
        for grp in $priv_groups; do
            if echo "$user_groups" | grep -qw "$grp"; then
                ((priv_count++))
                found_groups="${found_groups}${grp} "
            fi
        done
        
        if [ "$priv_count" -gt 0 ]; then
            echo -e "  $user is in: ${found_groups}"
            
            # Warn if removing from groups might lose points
            if echo "$user" | grep -qiE "admin|sysadmin"; then
                echo -e "${yellow}    ⚠ Removing from privileged groups may lose points${reset}"
            fi
        fi
    done
    echo ""
}

# Run Phase IV scoring checks
check_user_scoring_traps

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


