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
    
    local nopasswd=$(grep -rn "NOPASSWD" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" | grep -v ":.*#")
    
    if [ -n "$nopasswd" ]; then
        echo -e "${red}⚠ CRITICAL: Found NOPASSWD entries (password-less sudo):${reset}"
        echo "$nopasswd" | while read -r line; do
            echo -e "${red}  $line${reset}"
            log_sudo_finding "CRITICAL" "NOPASSWD entry found" "" "$line"
            ((SUDO_FINDINGS_CRITICAL++))
        done
        echo "$nopasswd" > "${LOGGING_DIR}/sudoers_nopasswd.txt"
    else
        echo -e "${green}✓ No NOPASSWD entries found${reset}"
    fi
    echo ""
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
        ((SUDO_FINDINGS_CRITICAL++))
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
            ((SUDO_FINDINGS_HIGH++))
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
        ((SUDO_FINDINGS_HIGH++))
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
            ((SUDO_FINDINGS_CRITICAL++))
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
        ((SUDO_FINDINGS_HIGH++))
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
        ((SUDO_FINDINGS_HIGH++))
        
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
                ((SUDO_FINDINGS_CRITICAL++))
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
# FUNCTION: Check for sudo via group membership abuse
################################################################################
check_sudo_group_abuse() {
    echo -e "${yellow}${bold}[HIGH] Checking for Sudo Group Membership Abuse${reset}"
    
    # Get all users in sudo/wheel/admin groups
    local sudo_users=""
    for grp in sudo wheel admin; do
        local members=$(getent group "$grp" 2>/dev/null | cut -d: -f4)
        [ -n "$members" ] && sudo_users="$sudo_users $members"
    done
    
    # Check each sudo user for anomalies
    for user in $(echo "$sudo_users" | tr ',' ' ' | tr ' ' '\n' | sort -u); do
        [ -z "$user" ] && continue
        
        # Check if user exists
        if ! id "$user" &>/dev/null; then
            echo -e "${red}⚠ Non-existent user in sudo group: $user${reset}"
            log_sudo_finding "HIGH" "Ghost user in sudo group" "" "$user"
            ((SUDO_FINDINGS_HIGH++))
            continue
        fi
        
        # Check for unusual UID
        local uid=$(id -u "$user" 2>/dev/null)
        if [ "$uid" -lt 1000 ] && [ "$user" != "root" ]; then
            echo -e "${yellow}⚠ System user in sudo group: $user (UID: $uid)${reset}"
            log_sudo_finding "MEDIUM" "System user in sudo group" "" "$user"
        fi
    done
    
    echo -e "${green}✓ Sudo group membership check complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for doas configuration (sudo alternative)
################################################################################
check_doas_config() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for doas Configuration${reset}"
    
    local doas_conf="/etc/doas.conf"
    if [ -f "$doas_conf" ]; then
        echo -e "${cyan}Found doas configuration:${reset}"
        
        # Check for nopass
        local nopass=$(grep -n "nopass" "$doas_conf" 2>/dev/null | grep -v "^#")
        if [ -n "$nopass" ]; then
            echo -e "${yellow}⚠ nopass entries in doas.conf:${reset}"
            echo "$nopass"
            log_sudo_finding "HIGH" "doas nopass entry" "$doas_conf" "$nopass"
            ((SUDO_FINDINGS_HIGH++))
        fi
        
        # Check for keepenv (can allow env injection)
        local keepenv=$(grep -n "keepenv" "$doas_conf" 2>/dev/null | grep -v "^#")
        if [ -n "$keepenv" ]; then
            echo -e "${yellow}⚠ keepenv entries in doas.conf:${reset}"
            echo "$keepenv"
        fi
        
        # Check permissions
        local perms=$(stat -c "%a" "$doas_conf" 2>/dev/null)
        if [ "$perms" != "600" ] && [ "$perms" != "644" ]; then
            echo -e "${yellow}⚠ doas.conf has unusual permissions: $perms${reset}"
        fi
    else
        echo -e "${dim}doas not configured${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for pkexec/polkit privilege escalation
################################################################################
check_pkexec_abuse() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for pkexec/Polkit Abuse${reset}"
    
    # Check if pkexec is SUID
    local pkexec_path=$(which pkexec 2>/dev/null)
    if [ -n "$pkexec_path" ] && [ -u "$pkexec_path" ]; then
        echo -e "${cyan}pkexec is SUID (normal for desktop systems)${reset}"
        
        # Check for CVE-2021-4034 mitigation
        local pkexec_version=$(pkexec --version 2>/dev/null | head -1)
        echo -e "${cyan}Version: $pkexec_version${reset}"
    fi
    
    # Check polkit rules for overly permissive policies
    if [ -d /etc/polkit-1/rules.d ]; then
        for rule in /etc/polkit-1/rules.d/*.rules; do
            [ ! -f "$rule" ] && continue
            
            # Check for "return polkit.Result.YES" without proper checks
            if grep -q "return polkit.Result.YES" "$rule" 2>/dev/null; then
                local yes_count=$(grep -c "return polkit.Result.YES" "$rule")
                echo -e "${yellow}⚠ $rule has $yes_count auto-approval rule(s)${reset}"
                
                # Check if rule applies to all users
                if ! grep -q "subject.isInGroup\|subject.user" "$rule"; then
                    echo -e "${red}    ⚠ Rule may apply to ALL users!${reset}"
                    log_sudo_finding "HIGH" "Overly permissive polkit rule" "$rule" ""
                    ((SUDO_FINDINGS_HIGH++))
                fi
            fi
        done
    fi
    
    # Check for .pkla files (legacy)
    if [ -d /etc/polkit-1/localauthority ]; then
        local pkla_files=$(find /etc/polkit-1/localauthority -name "*.pkla" 2>/dev/null)
        if [ -n "$pkla_files" ]; then
            echo -e "${cyan}Found .pkla files (legacy polkit):${reset}"
            echo "$pkla_files" | while read -r pkla; do
                echo -e "  • $pkla"
                if grep -q "ResultAny=yes\|ResultActive=yes" "$pkla" 2>/dev/null; then
                    echo -e "${yellow}    ⚠ Contains permissive settings${reset}"
                fi
            done
        fi
    fi
    
    echo -e "${green}✓ pkexec/Polkit check complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for sudoedit/visudo vulnerabilities
################################################################################
check_sudoedit_abuse() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for sudoedit Abuse${reset}"
    
    # Check for sudoedit entries that could allow arbitrary file editing
    local sudoedit_entries=$(grep -rn "sudoedit\|EDITOR\|VISUAL" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#")
    
    if [ -n "$sudoedit_entries" ]; then
        echo -e "${cyan}sudoedit entries found:${reset}"
        echo "$sudoedit_entries"
        
        # Check for entries that edit files in sensitive locations
        if echo "$sudoedit_entries" | grep -qE "/etc/|/root/|/var/"; then
            echo -e "${yellow}⚠ sudoedit can modify sensitive system files${reset}"
        fi
    else
        echo -e "${green}✓ No sudoedit entries found${reset}"
    fi
    
    # Check for env_keep with EDITOR/VISUAL
    local editor_env=$(grep -rn "env_keep.*EDITOR\|env_keep.*VISUAL" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#")
    if [ -n "$editor_env" ]; then
        echo -e "${yellow}⚠ EDITOR/VISUAL preserved in sudo environment:${reset}"
        echo "$editor_env"
        echo -e "${yellow}    This could allow shell escape via editor${reset}"
    fi
    
    echo ""
}

################################################################################
# FUNCTION: Check for sudo binary tampering
################################################################################
check_sudo_binary_integrity() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Sudo Binary Integrity${reset}"
    
    local sudo_path=$(which sudo 2>/dev/null)
    if [ -n "$sudo_path" ]; then
        # Check if sudo is where it should be
        if [ "$sudo_path" != "/usr/bin/sudo" ]; then
            echo -e "${red}⚠ sudo is not in expected location: $sudo_path${reset}"
            log_sudo_finding "HIGH" "sudo in unexpected location" "$sudo_path" ""
            ((SUDO_FINDINGS_HIGH++))
        fi
        
        # Verify sudo is SUID root
        local sudo_perms=$(stat -c "%a" "$sudo_path" 2>/dev/null)
        local sudo_owner=$(stat -c "%U" "$sudo_path" 2>/dev/null)
        
        if [ "$sudo_owner" != "root" ]; then
            echo -e "${red}⚠ sudo is not owned by root: $sudo_owner${reset}"
            log_sudo_finding "CRITICAL" "sudo not owned by root" "$sudo_path" ""
            ((SUDO_FINDINGS_CRITICAL++))
        fi
        
        if ! echo "$sudo_perms" | grep -q "^4"; then
            echo -e "${red}⚠ sudo is not SUID: $sudo_perms${reset}"
            log_sudo_finding "HIGH" "sudo not SUID" "$sudo_path" ""
            ((SUDO_FINDINGS_HIGH++))
        fi
        
        # Check if sudo is a script (possible trojan)
        if file "$sudo_path" 2>/dev/null | grep -qi "script\|text"; then
            echo -e "${red}⚠ CRITICAL: sudo appears to be a script!${reset}"
            log_sudo_finding "CRITICAL" "sudo is a script (possible trojan)" "$sudo_path" ""
            ((SUDO_FINDINGS_CRITICAL++))
        else
            echo -e "${green}✓ sudo binary appears legitimate${reset}"
        fi
        
        # Check with debsums if available
        if command -v debsums &>/dev/null; then
            if ! debsums -c 2>/dev/null | grep -q "^/usr/bin/sudo"; then
                echo -e "${green}✓ sudo binary matches package checksum${reset}"
            else
                echo -e "${red}⚠ sudo binary has been modified!${reset}"
                log_sudo_finding "CRITICAL" "sudo binary modified" "$sudo_path" ""
                ((SUDO_FINDINGS_CRITICAL++))
            fi
        fi
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for sudo logging bypass
################################################################################
check_sudo_logging() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Sudo Logging Configuration${reset}"
    
    # Check for log_input/log_output
    local logging=$(grep -rn "log_input\|log_output\|logfile\|syslog" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#")
    
    if [ -n "$logging" ]; then
        echo -e "${cyan}Sudo logging configuration found:${reset}"
        echo "$logging"
    else
        echo -e "${yellow}⚠ No explicit sudo logging configuration${reset}"
        echo -e "${cyan}  Consider adding: Defaults logfile=\"/var/log/sudo.log\"${reset}"
    fi
    
    # Check if /var/log/sudo.log exists and has appropriate permissions
    if [ -f /var/log/sudo.log ]; then
        local log_perms=$(stat -c "%a" /var/log/sudo.log 2>/dev/null)
        if [ "$log_perms" != "600" ] && [ "$log_perms" != "640" ]; then
            echo -e "${yellow}⚠ sudo.log has permissions: $log_perms (should be 600 or 640)${reset}"
        fi
    fi
    
    # Check for !syslog (disables syslog)
    local no_syslog=$(grep -rn "!syslog" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#")
    if [ -n "$no_syslog" ]; then
        echo -e "${red}⚠ Sudo syslog logging disabled:${reset}"
        echo "$no_syslog"
        log_sudo_finding "HIGH" "sudo syslog disabled" "" "$no_syslog"
        ((SUDO_FINDINGS_HIGH++))
    fi
    
    echo ""
}

################################################################################
# ADVERSARIAL: Environment injection without NOPASSWD
# Why setters use it: SETENV allows injecting LD_PRELOAD even with password
# Why teams miss it: Focus on NOPASSWD, ignore SETENV which is equally dangerous
################################################################################
check_setenv_injection() {
    echo -e "${red}${bold}[CRITICAL] Checking for SETENV-based Privilege Escalation${reset}"
    
    # SETENV allows passing environment variables, enabling LD_PRELOAD injection
    local setenv=$(grep -rn "SETENV" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" | grep -v "!SETENV")
    
    if [ -n "$setenv" ]; then
        echo -e "${red}⚠ SETENV allows environment injection (LD_PRELOAD escalation):${reset}"
        echo "$setenv" | while read -r line; do
            echo -e "  $line"
        done
        log_sudo_finding "CRITICAL" "SETENV enables environment injection" "" "$setenv"
        ((SUDO_FINDINGS_CRITICAL++))
    fi
    
    # Check for env_reset being disabled
    local no_reset=$(grep -rn "!env_reset\|env_reset=false" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#")
    if [ -n "$no_reset" ]; then
        echo -e "${red}⚠ env_reset disabled (inherits dangerous environment):${reset}"
        echo "$no_reset"
        log_sudo_finding "CRITICAL" "env_reset disabled" "" "$no_reset"
        ((SUDO_FINDINGS_CRITICAL++))
    fi
    echo ""
}

################################################################################
# ADVERSARIAL: Polkit JavaScript rules for privilege escalation
# Why setters use it: Complex JS rules can hide backdoors, evaluated at runtime
# Why teams miss it: polkit rules are JavaScript, rarely audited properly
################################################################################
check_polkit_js_backdoors() {
    echo -e "${red}${bold}[CRITICAL] Checking Polkit JavaScript Rules for Backdoors${reset}"
    
    local polkit_dirs="/etc/polkit-1/rules.d /usr/share/polkit-1/rules.d"
    
    for dir in $polkit_dirs; do
        [ ! -d "$dir" ] && continue
        
        for rule in "$dir"/*.rules; do
            [ ! -f "$rule" ] && continue
            
            # Check for overly permissive rules
            local content=$(cat "$rule" 2>/dev/null)
            
            # Check for "return polkit.Result.YES" without proper checks
            if echo "$content" | grep -q "return polkit.Result.YES"; then
                # Check if it's conditional or blanket
                local yes_count=$(echo "$content" | grep -c "return polkit.Result.YES")
                local if_count=$(echo "$content" | grep -c "if.*subject")
                
                if [ "$yes_count" -gt "$if_count" ]; then
                    echo -e "${red}⚠ Potentially overpermissive polkit rule: $(basename "$rule")${reset}"
                    echo -e "    (More YES returns than conditional checks)"
                    log_sudo_finding "HIGH" "Overpermissive polkit rule" "$rule" ""
                    ((SUDO_FINDINGS_HIGH++))
                fi
            fi
            
            # Check for rules that match all users (corrected precedence)
            if echo "$content" | grep -qE 'subject.user\s*[!=]=\s*"[^"]*"'; then
                : # Has user check, OK
            elif echo "$content" | grep -q "return polkit.Result.YES"; then
                if ! echo "$content" | grep -qE "subject.isInGroup|subject.user"; then
                    echo -e "${yellow}⚠ polkit rule may apply to all users: $(basename "$rule")${reset}"
                fi
            fi
        done
    done
    echo ""
}

################################################################################
# ADVERSARIAL: update-alternatives binary redirection
# Why setters use it: Redirects standard commands to malicious versions
# Why teams miss it: update-alternatives is trusted system tool, rarely checked
################################################################################
check_alternatives_hijacking() {
    echo -e "${yellow}${bold}[HIGH] Checking update-alternatives for Binary Hijacking${reset}"
    
    if ! command -v update-alternatives &>/dev/null; then
        echo -e "${dim}update-alternatives not available${reset}"
        return
    fi
    
    # List all alternatives
    local alternatives=$(update-alternatives --get-selections 2>/dev/null)
    
    # Check critical commands
    local critical_cmds="editor vi vim python python3 awk pager"
    
    for cmd in $critical_cmds; do
        local current=$(update-alternatives --query "$cmd" 2>/dev/null | grep "^Value:" | cut -d: -f2 | tr -d ' ')
        [ -z "$current" ] && continue
        
        # Check if pointing to unusual location (anchored pattern)
        if echo "$current" | grep -qE "^/(tmp|var/tmp|dev/shm)/|^/home/"; then
            echo -e "${red}⚠ CRITICAL: $cmd alternative points to suspicious location:${reset}"
            echo -e "    $current"
            log_sudo_finding "CRITICAL" "Alternative hijacking" "$cmd" "$current"
            ((SUDO_FINDINGS_CRITICAL++))
        fi
        
        # Check if it's a script when binary expected
        if [ -f "$current" ] && file "$current" 2>/dev/null | grep -qi "script\|text"; then
            local expected_type=$(file "/usr/bin/$cmd" 2>/dev/null)
            if echo "$expected_type" | grep -qi "ELF"; then
                echo -e "${yellow}⚠ $cmd alternative is a script (expected binary):${reset}"
                echo -e "    $current"
            fi
        fi
    done
    echo ""
}

################################################################################
# ADVERSARIAL: Capability-based privilege escalation (instead of SUID)
# Why setters use it: Capabilities are subtle, don't show in find -perm searches
# Why teams miss it: Teams search for SUID, forget about capabilities
################################################################################
check_capability_escalation() {
    echo -e "${red}${bold}[CRITICAL] Checking for Capability-based Privilege Escalation${reset}"
    
    if ! command -v getcap &>/dev/null; then
        echo -e "${yellow}getcap not available - install libcap2-bin${reset}"
        return
    fi
    
    # Dangerous capabilities that allow escalation
    local dangerous_caps="cap_setuid cap_setgid cap_dac_override cap_dac_read_search cap_sys_admin cap_sys_ptrace cap_net_bind_service cap_net_raw"
    
    # Find all files with capabilities
    local caps=$(getcap -r / 2>/dev/null | grep -v "^$")
    
    if [ -n "$caps" ]; then
        echo -e "${cyan}Files with capabilities:${reset}"
        echo "$caps" | while read -r line; do
            local file=$(echo "$line" | awk '{print $1}')
            local cap=$(echo "$line" | awk '{print $2}')
            
            # Check for dangerous capabilities
            for dcap in $dangerous_caps; do
                if echo "$cap" | grep -qi "$dcap"; then
                    echo -e "${red}  ⚠ $file has dangerous capability: $cap${reset}"
                    
                    # Extra check for interpreters
                    local fname=$(basename "$file")
                    case "$fname" in
                        python*|perl*|ruby*|php*|node*)
                            echo -e "${red}    CRITICAL: Interpreter with $dcap = root shell!${reset}"
                            log_sudo_finding "CRITICAL" "Interpreter with dangerous capability" "$file" "$cap"
                            ((SUDO_FINDINGS_CRITICAL++))
                            ;;
                    esac
                    break
                fi
            done
        done
    fi
    echo ""
}

################################################################################
# PHASE IV: Scoring Engine Awareness for Sudo/Privilege Management
# These catch over-hardening mistakes and sudoers scoring traps
################################################################################
check_sudo_scoring_traps() {
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        Phase IV: Sudo Scoring Engine Awareness${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    ############################################################################
    # Validate sudoers syntax BEFORE any changes
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Validating Sudoers Syntax${reset}"
    
    if command -v visudo &>/dev/null; then
        if visudo -c &>/dev/null; then
            echo -e "${green}✓ Sudoers syntax is valid${reset}"
        else
            echo -e "${red}⚠ SUDOERS HAS SYNTAX ERRORS - sudo may be broken!${reset}"
            visudo -c 2>&1 | head -5
            log_scoring_warning "SUDOERS_SYNTAX" "sudoers has syntax errors" "Run 'visudo' to fix"
        fi
    fi
    echo ""
    
    ############################################################################
    # Check for users/groups that MUST have sudo access
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Checking Required Sudo Access${reset}"
    
    local sudo_users=$(getent group sudo 2>/dev/null | cut -d: -f4)
    local admin_users=$(getent group admin 2>/dev/null | cut -d: -f4)
    
    echo -e "${cyan}Users with sudo access:${reset}"
    echo "  sudo group: ${sudo_users:-none}"
    echo "  admin group: ${admin_users:-none}"
    
    # Check if primary user has sudo access
    if [ -n "$SUDO_USER" ]; then
        if ! echo "$sudo_users,$admin_users" | grep -q "$SUDO_USER"; then
            echo -e "${red}⚠ Current user '$SUDO_USER' may lose sudo access!${reset}"
            log_scoring_warning "SUDO_ACCESS" "Running user may lose sudo access" "Ensure required admin has sudo"
        fi
    fi
    
    # Warn about removing ALL sudoers entries
    local sudoers_entries=$(grep -E "^\s*[^#%].*ALL=" /etc/sudoers /etc/sudoers.d/* 2>/dev/null | wc -l)
    if [ "$sudoers_entries" -lt 2 ]; then
        echo -e "${yellow}⚠ Very few sudoers entries - verify required admins have access${reset}"
    fi
    echo ""
    
    ############################################################################
    # Check for duplicate entries in sudoers.d that might conflict
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Checking for Sudoers Conflicts${reset}"
    
    if [ -d /etc/sudoers.d ]; then
        # Check for same user in multiple files
        for user in $(grep -hE "^[a-zA-Z]" /etc/sudoers.d/* 2>/dev/null | awk '{print $1}' | sort -u); do
            local files=$(grep -l "^$user " /etc/sudoers.d/* 2>/dev/null | wc -l)
            if [ "$files" -gt 1 ]; then
                echo -e "${yellow}⚠ User '$user' appears in multiple sudoers.d files${reset}"
                grep -l "^$user " /etc/sudoers.d/* 2>/dev/null | sed 's/^/    /'
            fi
        done
    fi
    echo ""
    
    ############################################################################
    # Check for common scoring requirements
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Checking Common Sudo Scoring Items${reset}"
    
    # Check if root has direct sudo entry (usually should)
    if grep -qE "^root\s+ALL" /etc/sudoers 2>/dev/null; then
        echo -e "${green}✓ root has sudo entry${reset}"
    else
        echo -e "${yellow}⚠ root may be missing from sudoers${reset}"
    fi
    
    # Check if %sudo or %admin group is configured
    if grep -qE "^%sudo|^%admin" /etc/sudoers 2>/dev/null; then
        echo -e "${green}✓ sudo/admin group is configured${reset}"
    else
        echo -e "${yellow}⚠ No sudo/admin group in sudoers - group members can't sudo${reset}"
    fi
    
    # Check for secure_path (common scoring item)
    if grep -qE "^Defaults\s+secure_path" /etc/sudoers 2>/dev/null; then
        echo -e "${green}✓ secure_path is set${reset}"
    else
        echo -e "${yellow}⚠ secure_path not set - may be a scoring item${reset}"
    fi
    echo ""
}

# Run Phase IV scoring checks
check_sudo_scoring_traps

################################################################################
# MAIN: Run all sudo security checks
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Sudo Security Audit${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Run original checks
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

# Run enhanced checks
check_sudo_group_abuse
check_doas_config
check_pkexec_abuse
check_sudoedit_abuse
check_sudo_binary_integrity
check_sudo_logging

# Run ADVERSARIAL checks (advanced setter tricks)
check_setenv_injection
check_polkit_js_backdoors
check_alternatives_hijacking
check_capability_escalation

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
