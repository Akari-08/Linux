#!/bin/bash
################################################################################
# Century Scripts - PAM Hardening & Authentication Bypass Detection
# Enhanced for CyberPatriot with comprehensive PAM security audit
# Covers: pam_permit, nullok, PAM module tampering, nsswitch manipulation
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

PAM_FINDINGS=0

PAM_files=("common-account" "common-auth" "common-session" "common-password" "chpasswd" "cron" "sources.list" "sudoers" "sshd_config" "sysctl.conf")

################################################################################
# FUNCTION: Log PAM finding
################################################################################
log_pam_finding() {
    local severity="$1"
    local description="$2"
    local file="$3"
    
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] $description" >> "${LOGGING_DIR}/pam_audit.txt"
    [ -n "$file" ] && echo "    File: $file" >> "${LOGGING_DIR}/pam_audit.txt"
}

################################################################################
# SECURITY CHECK: pam_permit.so (always allows)
################################################################################
check_pam_permit() {
    echo -e "${red}${bold}[CRITICAL] Checking for pam_permit.so (Authentication Bypass)${reset}"
    
    local pam_permit=$(grep -rn "pam_permit.so" /etc/pam.d/ 2>/dev/null | grep -v "^#")
    
    if [ -n "$pam_permit" ]; then
        echo -e "${red}⚠ CRITICAL: pam_permit.so found (bypasses authentication!):${reset}"
        echo "$pam_permit" | while read -r line; do
            echo -e "${red}  $line${reset}"
        done
        log_pam_finding "CRITICAL" "pam_permit.so allows login without password" ""
        ((PAM_FINDINGS++))
    else
        echo -e "${green}✓ No pam_permit.so bypass found${reset}"
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: nullok option (allows empty passwords)
################################################################################
check_nullok() {
    echo -e "${yellow}${bold}[HIGH] Checking for nullok Option${reset}"
    
    local nullok=$(grep -rn "nullok" /etc/pam.d/ 2>/dev/null | grep -v "^#")
    
    if [ -n "$nullok" ]; then
        echo -e "${yellow}⚠ nullok found (allows empty passwords):${reset}"
        echo "$nullok" | while read -r line; do
            echo -e "${yellow}  $line${reset}"
        done
        log_pam_finding "HIGH" "nullok allows empty password authentication" ""
        ((PAM_FINDINGS++))
    else
        echo -e "${green}✓ No nullok option found${reset}"
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: Non-package PAM modules (backdoors)
################################################################################
check_pam_modules() {
    echo -e "${yellow}${bold}[HIGH] Checking for Rogue PAM Modules${reset}"
    
    # Find PAM modules not owned by packages
    local pam_dirs="/lib/*/security /lib/security /usr/lib/*/security /usr/lib/security"
    
    for dir in $pam_dirs; do
        [ ! -d "$dir" ] && continue
        
        for mod in "$dir"/*.so; do
            [ ! -f "$mod" ] && continue
            
            # Check if module is from a package
            if ! dpkg -S "$mod" &>/dev/null && ! rpm -qf "$mod" &>/dev/null 2>/dev/null; then
                echo -e "${red}⚠ Non-package PAM module: $mod${reset}"
                log_pam_finding "HIGH" "Non-package PAM module found" "$mod"
                ((PAM_FINDINGS++))
            fi
        done
    done
    
    echo -e "${green}✓ PAM module audit complete${reset}"
    echo ""
}

################################################################################
# SECURITY CHECK: nsswitch.conf manipulation
################################################################################
check_nsswitch() {
    echo -e "${cyan}${bold}[MEDIUM] Checking nsswitch.conf Configuration${reset}"
    
    if [ -f /etc/nsswitch.conf ]; then
        # Check for unusual name resolution sources
        local passwd_line=$(grep "^passwd:" /etc/nsswitch.conf 2>/dev/null)
        local shadow_line=$(grep "^shadow:" /etc/nsswitch.conf 2>/dev/null)
        
        echo -e "${cyan}$passwd_line${reset}"
        echo -e "${cyan}$shadow_line${reset}"
        
        # Flag if LDAP, NIS, or other network sources are configured
        if echo "$passwd_line $shadow_line" | grep -qiE "ldap|nis|winbind|sss"; then
            echo -e "${yellow}⚠ Network authentication sources configured - verify these are authorized${reset}"
            log_pam_finding "MEDIUM" "Network authentication sources in nsswitch.conf" ""
        fi
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: PAM file permissions
################################################################################
check_pam_permissions() {
    echo -e "${cyan}${bold}[MEDIUM] Checking PAM File Permissions${reset}"
    
    for file in /etc/pam.d/*; do
        [ ! -f "$file" ] && continue
        
        local perms=$(stat -c "%a" "$file" 2>/dev/null)
        local owner=$(stat -c "%U:%G" "$file" 2>/dev/null)
        
        # PAM files should be owned by root and not world-writable
        if [ "$owner" != "root:root" ]; then
            echo -e "${yellow}⚠ $file has wrong ownership: $owner${reset}"
        fi
        
        local world_write=$((perms % 10))
        if [ $((world_write & 2)) -ne 0 ]; then
            echo -e "${red}⚠ $file is world-writable!${reset}"
            log_pam_finding "HIGH" "PAM file is world-writable" "$file"
            ((PAM_FINDINGS++))
        fi
    done
    
    echo -e "${green}✓ PAM permissions audit complete${reset}"
    echo ""
}

################################################################################
# SECURITY CHECK: PAM authentication module order
################################################################################
check_pam_stack() {
    echo -e "${cyan}${bold}[MEDIUM] Checking PAM Stack Configuration${reset}"
    
    # Check common-auth for proper configuration
    if [ -f /etc/pam.d/common-auth ]; then
        # Check if pam_unix is present
        if ! grep -q "pam_unix.so" /etc/pam.d/common-auth; then
            echo -e "${red}⚠ pam_unix.so missing from common-auth!${reset}"
            log_pam_finding "HIGH" "pam_unix.so missing from authentication" "/etc/pam.d/common-auth"
            ((PAM_FINDINGS++))
        fi
        
        # Check for sufficient auth modules before required (bypass risk)
        local sufficient_before=$(grep -n "sufficient" /etc/pam.d/common-auth | head -1 | cut -d: -f1)
        local required_first=$(grep -n "required.*pam_unix" /etc/pam.d/common-auth | head -1 | cut -d: -f1)
        
        if [ -n "$sufficient_before" ] && [ -n "$required_first" ]; then
            if [ "$sufficient_before" -lt "$required_first" ]; then
                echo -e "${yellow}⚠ Sufficient module before required in common-auth - possible bypass${reset}"
            fi
        fi
    fi
    
    echo -e "${green}✓ PAM stack audit complete${reset}"
    echo ""
}

################################################################################
# SECURITY CHECK: PAM module library integrity
################################################################################
check_pam_library_integrity() {
    echo -e "${red}${bold}[CRITICAL] Checking PAM Library Integrity${reset}"
    
    local pam_dirs="/lib/*/security /lib/security /usr/lib/*/security /usr/lib/security"
    
    for dir in $pam_dirs; do
        [ ! -d "$dir" ] && continue
        
        for mod in "$dir"/*.so; do
            [ ! -f "$mod" ] && continue
            
            # Check if module is a script (possible trojan)
            if file "$mod" 2>/dev/null | grep -qi "script\|text"; then
                echo -e "${red}⚠ CRITICAL: PAM module is a script: $mod${reset}"
                log_pam_finding "CRITICAL" "PAM module is script (trojan)" "$mod"
                ((PAM_FINDINGS++))
            fi
            
            # Check for unusual permissions
            local perms=$(stat -c "%a" "$mod" 2>/dev/null)
            if [ $((perms % 10 & 2)) -ne 0 ]; then
                echo -e "${red}⚠ World-writable PAM module: $mod${reset}"
                log_pam_finding "CRITICAL" "World-writable PAM module" "$mod"
                ((PAM_FINDINGS++))
            fi
            
            # Check ownership
            local owner=$(stat -c "%U" "$mod" 2>/dev/null)
            if [ "$owner" != "root" ]; then
                echo -e "${yellow}⚠ PAM module not owned by root: $mod (owner: $owner)${reset}"
                log_pam_finding "HIGH" "PAM module wrong owner" "$mod"
                ((PAM_FINDINGS++))
            fi
        done
    done
    
    echo -e "${green}✓ PAM library integrity check complete${reset}"
    echo ""
}

################################################################################
# SECURITY CHECK: PAM authentication bypass via sufficient
################################################################################
check_pam_sufficient_bypass() {
    echo -e "${yellow}${bold}[HIGH] Checking for PAM Sufficient Bypass${reset}"
    
    # A 'sufficient' rule early in the stack can bypass later 'required' rules
    for pam_file in /etc/pam.d/common-auth /etc/pam.d/login /etc/pam.d/sshd /etc/pam.d/sudo; do
        [ ! -f "$pam_file" ] && continue
        
        # Get non-comment lines
        local rules=$(grep -v "^#" "$pam_file" 2>/dev/null | grep -v "^$")
        
        # Check if first auth rule is sufficient
        local first_auth=$(echo "$rules" | grep "^auth" | head -1)
        if echo "$first_auth" | grep -q "sufficient"; then
            echo -e "${yellow}⚠ First auth rule in $(basename "$pam_file") is 'sufficient':${reset}"
            echo "    $first_auth"
            
            # Check if it's pam_permit (always succeeds)
            if echo "$first_auth" | grep -q "pam_permit"; then
                echo -e "${red}    ⚠ CRITICAL: pam_permit with sufficient = no authentication!${reset}"
                log_pam_finding "CRITICAL" "pam_permit sufficient bypass" "$pam_file"
                ((PAM_FINDINGS++))
            fi
        fi
    done
    echo ""
}

################################################################################
# SECURITY CHECK: PAM access.conf restrictions
################################################################################
check_pam_access() {
    echo -e "${cyan}${bold}[MEDIUM] Checking PAM access.conf Configuration${reset}"
    
    local access_conf="/etc/security/access.conf"
    if [ -f "$access_conf" ]; then
        local rules=$(grep -v "^#" "$access_conf" 2>/dev/null | grep -v "^$")
        
        if [ -n "$rules" ]; then
            echo -e "${cyan}access.conf rules:${reset}"
            echo "$rules" | head -10
            
            # Check for overly permissive rules
            if echo "$rules" | grep -q "+:ALL:ALL"; then
                echo -e "${yellow}⚠ Overly permissive access.conf rule: +:ALL:ALL${reset}"
            fi
        else
            echo -e "${cyan}access.conf has no active rules${reset}"
        fi
        
        # Check if pam_access is actually used
        local pam_access=$(grep -rn "pam_access" /etc/pam.d/ 2>/dev/null | grep -v "^#")
        if [ -z "$pam_access" ]; then
            echo -e "${cyan}Note: pam_access is not enabled in PAM config${reset}"
        fi
    else
        echo -e "${dim}access.conf not found${reset}"
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: PAM time.conf restrictions
################################################################################
check_pam_time() {
    echo -e "${cyan}${bold}[MEDIUM] Checking PAM time.conf Configuration${reset}"
    
    local time_conf="/etc/security/time.conf"
    if [ -f "$time_conf" ]; then
        local rules=$(grep -v "^#" "$time_conf" 2>/dev/null | grep -v "^$")
        
        if [ -n "$rules" ]; then
            echo -e "${cyan}time.conf rules (login time restrictions):${reset}"
            echo "$rules"
        fi
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: PAM limits.conf
################################################################################
check_pam_limits() {
    echo -e "${cyan}${bold}[MEDIUM] Checking PAM limits.conf Configuration${reset}"
    
    local limits_conf="/etc/security/limits.conf"
    if [ -f "$limits_conf" ]; then
        local rules=$(grep -v "^#" "$limits_conf" 2>/dev/null | grep -v "^$")
        
        if [ -n "$rules" ]; then
            echo -e "${cyan}limits.conf rules:${reset}"
            echo "$rules" | head -10
            
            # Check for unlimited settings (potential abuse)
            if echo "$rules" | grep -qi "unlimited"; then
                echo -e "${yellow}⚠ Some limits set to unlimited${reset}"
            fi
        fi
    fi
    
    # Check limits.d
    if [ -d /etc/security/limits.d ]; then
        for conf in /etc/security/limits.d/*.conf; do
            [ ! -f "$conf" ] && continue
            echo -e "${cyan}Limits file: $(basename "$conf")${reset}"
        done
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: PAM environment configuration
################################################################################
check_pam_environment() {
    echo -e "${cyan}${bold}[MEDIUM] Checking PAM Environment Configuration${reset}"
    
    # Check pam_env.conf
    local env_conf="/etc/security/pam_env.conf"
    if [ -f "$env_conf" ]; then
        local vars=$(grep -v "^#" "$env_conf" 2>/dev/null | grep -v "^$")
        
        if [ -n "$vars" ]; then
            echo -e "${cyan}PAM environment variables:${reset}"
            echo "$vars" | head -10
            
            # Check for dangerous environment variables
            if echo "$vars" | grep -qiE "LD_PRELOAD|LD_LIBRARY_PATH|PATH"; then
                echo -e "${red}⚠ Dangerous environment variables in pam_env.conf!${reset}"
                log_pam_finding "HIGH" "Dangerous env in pam_env.conf" ""
                ((PAM_FINDINGS++))
            fi
        fi
    fi
    
    # Check /etc/environment
    if [ -f /etc/environment ]; then
        local env_vars=$(cat /etc/environment 2>/dev/null)
        if echo "$env_vars" | grep -qiE "LD_PRELOAD|LD_LIBRARY_PATH"; then
            echo -e "${red}⚠ Dangerous variables in /etc/environment!${reset}"
            log_pam_finding "HIGH" "Dangerous env in /etc/environment" ""
            ((PAM_FINDINGS++))
        fi
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: PAM su and sudo configuration
################################################################################
check_pam_su_sudo() {
    echo -e "${yellow}${bold}[HIGH] Checking PAM su/sudo Configuration${reset}"
    
    # Check /etc/pam.d/su
    local su_pam="/etc/pam.d/su"
    if [ -f "$su_pam" ]; then
        # Check for wheel group requirement
        local wheel_req=$(grep "pam_wheel" "$su_pam" 2>/dev/null | grep -v "^#")
        if [ -n "$wheel_req" ]; then
            if echo "$wheel_req" | grep -q "^#"; then
                echo -e "${yellow}⚠ pam_wheel is commented out in su config${reset}"
            else
                echo -e "${green}✓ su requires wheel/sudo group membership${reset}"
            fi
        else
            echo -e "${yellow}⚠ pam_wheel not configured for su${reset}"
        fi
        
        # Check for pam_rootok (allows root to su without password)
        if grep -q "^auth.*sufficient.*pam_rootok" "$su_pam" 2>/dev/null; then
            echo -e "${cyan}pam_rootok is configured (root can su without password)${reset}"
        fi
    fi
    
    # Check /etc/pam.d/sudo
    local sudo_pam="/etc/pam.d/sudo"
    if [ -f "$sudo_pam" ]; then
        # Check for pam_permit
        if grep -q "pam_permit" "$sudo_pam" 2>/dev/null; then
            echo -e "${red}⚠ CRITICAL: pam_permit in sudo PAM config!${reset}"
            log_pam_finding "CRITICAL" "pam_permit in sudo PAM" "$sudo_pam"
            ((PAM_FINDINGS++))
        fi
    fi
    echo ""
}

################################################################################
# ADVERSARIAL: pam_exec.so command execution backdoors
# Why setters use it: Legitimate PAM module that can run arbitrary commands
# Why teams miss it: pam_exec is a real PAM module, appears legitimate
################################################################################
check_pam_exec_backdoors() {
    echo -e "${red}${bold}[CRITICAL] Checking for pam_exec.so Backdoors${reset}"
    
    local pam_exec=$(grep -rn "pam_exec.so" /etc/pam.d/ 2>/dev/null | grep -v "^#")
    
    if [ -n "$pam_exec" ]; then
        echo -e "${yellow}⚠ pam_exec.so found (can execute commands on auth):${reset}"
        echo "$pam_exec" | while read -r line; do
            echo -e "  $line"
            
            # Extract the command being executed
            local cmd=$(echo "$line" | grep -oP 'pam_exec.so\s+\K.*')
            if [ -n "$cmd" ]; then
                # Check if command is suspicious
                if echo "$cmd" | grep -qE "bash|sh |python|perl|nc |curl|wget|/tmp/|/var/tmp/"; then
                    echo -e "${red}    ⚠ SUSPICIOUS command: $cmd${reset}"
                    log_pam_finding "CRITICAL" "pam_exec backdoor" "$cmd"
                    ((PAM_FINDINGS++))
                fi
            fi
        done
    fi
    echo ""
}

################################################################################
# ADVERSARIAL: PAM control flow manipulation [success=n default=ignore]
# Why setters use it: Skips security modules using control flow jumps
# Why teams miss it: Complex PAM syntax, flow control rarely understood
################################################################################
check_pam_control_flow() {
    echo -e "${red}${bold}[CRITICAL] Checking PAM Control Flow Manipulation${reset}"
    
    # Check for suspicious control flow that skips modules
    local flow=$(grep -rn "\[success=[0-9]" /etc/pam.d/ 2>/dev/null | grep -v "^#")
    
    if [ -n "$flow" ]; then
        echo -e "${yellow}PAM entries with control flow jumps:${reset}"
        echo "$flow" | while read -r line; do
            local file=$(echo "$line" | cut -d: -f1)
            local content=$(echo "$line" | cut -d: -f2-)
            
            # Extract success value
            local success_val=$(echo "$content" | grep -oP '\[success=\K[0-9]+')
            
            if [ -n "$success_val" ] && [ "$success_val" -gt 1 ]; then
                echo -e "${red}  ⚠ Skips $success_val modules on success: $(basename "$file")${reset}"
                echo -e "      $content"
                log_pam_finding "HIGH" "PAM control flow skip" "$file"
                ((PAM_FINDINGS++))
            fi
        done
    fi
    echo ""
}

################################################################################
# ADVERSARIAL: nsswitch.conf authentication redirection
# Why setters use it: Redirects passwd/shadow lookups to external sources
# Why teams miss it: nsswitch seems like system config, auth rarely audited
################################################################################
check_nsswitch_auth_redirect() {
    echo -e "${yellow}${bold}[HIGH] Checking nsswitch.conf for Auth Redirection${reset}"
    
    if [ -f /etc/nsswitch.conf ]; then
        # Check passwd line
        local passwd=$(grep "^passwd:" /etc/nsswitch.conf 2>/dev/null)
        if echo "$passwd" | grep -qE "ldap|nis|sss|winbind|mysql|pgsql"; then
            echo -e "${yellow}⚠ passwd uses external auth: $passwd${reset}"
            echo -e "    (Verify this is expected for this system)"
        fi
        
        # Check shadow line
        local shadow=$(grep "^shadow:" /etc/nsswitch.conf 2>/dev/null)
        if echo "$shadow" | grep -qE "ldap|nis|sss|winbind|mysql|pgsql"; then
            echo -e "${yellow}⚠ shadow uses external auth: $shadow${reset}"
            log_pam_finding "HIGH" "External shadow auth" "$shadow"
            ((PAM_FINDINGS++))
        fi
        
        # Check for unusual entries
        local unusual=$(grep -vE "^#|^$|^(passwd|group|shadow|hosts|networks|protocols|services|ethers|rpc|netgroup|automount|aliases|sudoers):" /etc/nsswitch.conf 2>/dev/null)
        if [ -n "$unusual" ]; then
            echo -e "${yellow}⚠ Unusual nsswitch entries:${reset}"
            echo "$unusual"
        fi
    fi
    echo ""
}

################################################################################
# ADVERSARIAL: PAM session hooks for persistence
# Why setters use it: Runs on every login, perfect for maintaining access
# Why teams miss it: Session modules seem benign, focus on auth modules
################################################################################
check_pam_session_persistence() {
    echo -e "${yellow}${bold}[HIGH] Checking PAM Session Hooks for Persistence${reset}"
    
    # Check for session modules that execute commands
    for pam_file in /etc/pam.d/*; do
        [ ! -f "$pam_file" ] && continue
        
        # Look for session entries with pam_exec or script execution
        local session_exec=$(grep -E "^session.*pam_exec|^session.*/bin/|^session.*/usr/" "$pam_file" 2>/dev/null | grep -v "^#")
        
        if [ -n "$session_exec" ]; then
            echo -e "${yellow}⚠ Session exec in $(basename "$pam_file"):${reset}"
            echo "$session_exec" | sed 's/^/    /'
            
            # Check if script exists and is suspicious (portable approach without grep -P)
            local script=$(echo "$session_exec" | sed -n 's/.*pam_exec.so[[:space:]]*//p; s/.*session[[:space:]]*[a-z]*[[:space:]]*//p' | awk '{print $1}' | grep "^/" | head -1)
            if [ -n "$script" ] && [ -f "$script" ]; then
                if grep -qE "nc |curl|wget|bash.*-i|python.*-c" "$script" 2>/dev/null; then
                    echo -e "${red}    ⚠ Script contains backdoor patterns!${reset}"
                    log_pam_finding "CRITICAL" "PAM session backdoor" "$pam_file"
                    ((PAM_FINDINGS++))
                fi
            fi
        fi
    done
    echo ""
}

################################################################################
# Run all PAM security checks
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century PAM Security Audit${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Original checks
check_pam_permit
check_nullok
check_pam_modules
check_nsswitch
check_pam_permissions
check_pam_stack

# Enhanced checks
check_pam_library_integrity
check_pam_sufficient_bypass
check_pam_access
check_pam_time
check_pam_limits
check_pam_environment
check_pam_su_sudo

# ADVERSARIAL checks (advanced setter tricks)
check_pam_exec_backdoors
check_pam_control_flow
check_nsswitch_auth_redirect
check_pam_session_persistence

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        PAM Security Findings: $PAM_FINDINGS${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

if [ "$PAM_FINDINGS" -gt 0 ]; then
    echo -e "${red}⚠ Found $PAM_FINDINGS PAM security issues${reset}"
fi

echo ""
echo -e "${cyan}${bold}=== PAM HARDENING ===${reset}"
echo ""

############################################################################################################

configure_faillock() {
    # Step 1: Create the faillock config file
    sudo touch /usr/share/pam-configs/faillock
    
    # Step 2: Write content to the faillock config file
    sudo bash -c 'cat > /usr/share/pam-configs/faillock << EOF
Name: Enforce failed login attempt counter
Default: no
Priority: 0
Auth-Type: Primary
Auth:
[default=die] pam_faillock.so authfail sufficient pam_faillock.so authsucc
EOF'
    
    echo "Configured /usr/share/pam-configs/faillock"
    
    # Step 3: Create the faillock_notify config file
    sudo touch /usr/share/pam-configs/faillock_notify
    
    # Step 4: Write content to the faillock_notify config file
    sudo bash -c 'cat > /usr/share/pam-configs/faillock_notify << EOF
Name: Notify on failed login attempts
Default: no
Priority: 1024
Auth-Type: Primary
Auth:
requisite pam_faillock.so preauth
EOF'
    
    echo "Configured /usr/share/pam-configs/faillock_notify"
    
    # Step 5: Update PAM configuration
    sudo pam-auth-update
    
    echo "Select 'Notify on failed login attempts' and 'Enforce failed login attempt counter' with the spacebar, then select <Ok> to finish."
}

############################################################################################################

echo ""
echo -e "${blue}Hardening PAM...${reset}"
echo ""

read -p "Would you like to backup all PAM files? [y/n]: " response_backup
if [[ "$response_backup" == "y" || "$response_backup" == "Y" ]]; then
    for i in "${PAM_files[@]}"
    do
        if [ -f /etc/pam.d/$i ]; then
            mkdir -p /home/$SUDO_USER/Linux/century/copies/pam.d
            echo -e "${blue}Backing up $i...${reset}"
            logging_command "cp /etc/pam.d/$i /home/$SUDO_USER/Linux/century/copies/pam.d/$i" "Successfully backed up $i." "Error: Failed to backup $i." "logging"
        else
            echo -e "${red}Error: /etc/pam.d/$i does not exist.${reset}"
        fi
    done
else
    echo "Skipping backing up all PAM files."
fi

read -p "Would you like to baseline all PAM files? [y/n]: " response_baseline
if [[ "$response_baseline" == "y" || "$response_baseline" == "Y" ]]; then
    for i in "${PAM_files[@]}"
    do
        if [ ! "$(diff -q /home/$SUDO_USER/Linux/century/baselining/pam.d/$i /etc/pam.d/$i)" ];then
            read -p "$i is not the same as the exemplar. Would you like to replace it? [y/n]: " response
            if [ "$response" == "y" ];then
                echo -e "${blue}Replacing $i with the baseline...${reset}"
                logging_command "cp /home/$SUDO_USER/Linux/century/baselining/pam.d/$i /etc/pam.d/$i" "Successfully replaced $i with the baseline." "Error: Failed to replace $i with the baseline." "logging"
            else
                echo "Skipping replacing $i."
            fi
        fi
    done
else
    echo "Skipping backing up all PAM files."
fi

echo
echo -e "${blue}############################################################################################################${reset}"
echo

read -p "Change owner to root and set proper permissions for PAM? [y/n]: " response
if [ "$response" == "y" ];then
    echo -e "${blue}Changing owner to root...${reset}"
    logging_command "chown root:root /etc/pam.d/*" "Successfully changed owner to root for all PAM files." "Error: Failed to change owner to root for all PAM files." "logging"
    echo -e "${blue}Setting proper permissions for PAM...${reset}"
    logging_command "chmod 644 /etc/pam.d/*" "Successfully set proper permissions for all PAM files." "Error: Failed to set proper permissions for all PAM files." "logging"
else
    echo "Skipping changing owner to root and setting proper permissions for PAM."
fi

echo
echo -e "${blue}############################################################################################################${reset}"
echo

read -p "Would you like to harden common-auth? (y/n) " commonauth
if [ "$commonauth" == "y" ]; then
    # Define the target file
    TARGET_FILE="/etc/pam.d/common-auth"
    WORD_TO_REMOVE="nullok"
    
    # Check if the file exists
    if [ ! -f "$TARGET_FILE" ]; then
        echo "Error: File '$TARGET_FILE' not found!"
        exit 1
    fi
    
    # Remove the specified word from the file
    sed -i "s/\b$WORD_TO_REMOVE\b//g" "$TARGET_FILE"
    
    # Optionally, you can also remove extra whitespace that may be left behind
    sed -i 's/  */ /g; s/^ //; s/ $//' "$TARGET_FILE"
    
    echo "Word '$WORD_TO_REMOVE' removed from '$TARGET_FILE'."
fi

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Prompt the user to add minlen=8 to common-password
read -p "Would you like to harden common-password? (y/n) " commonpassword

if [ "$commonpassword" == "y" ]; then
    # Define the target file for common-password
    PASSWORD_FILE="/etc/pam.d/common-password"
    SUCCESS_LINE="success=2"
    
    # Check if the common-password file exists
    if [ ! -f "$PASSWORD_FILE" ]; then
        echo "Error: File '$PASSWORD_FILE' not found!"
        exit 1
    fi
    
    # Add minlen=8 and remember=5 to the line containing success=2
    sed -i "/$SUCCESS_LINE/s/$/ minlen=8 remember=10/" "$PASSWORD_FILE"
    
    echo "'minlen=8' and 'remember=10' added to the line containing '$SUCCESS_LINE' in '$PASSWORD_FILE'."
else
    echo "No changes made to '$PASSWORD_FILE'."
fi

# Prompt for faillock configuration
read -p "Would you like to configure faillock? [y/n]: " response
if [ "$response" == "y" ]; then
    configure_faillock
else
    echo "Skipping configuring faillock."
fi

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional PAM hardening from bigBrainStrat scripts
read -p "Would you like to apply advanced password policies from bigBrainStrat? [y/n]: " apply_advanced
if [ "$apply_advanced" == "y" ]; then
    echo -e "${blue}Applying advanced password policies...${reset}"
    
    # Check if pam_cracklib or pam_pwquality is available
    if dpkg -l | grep -q libpam-pwquality; then
        echo -e "${blue}Using pam_pwquality for password policies...${reset}"
        
        # Add comprehensive password requirements (from bigBrainStrat CyberPatriot scripts)
        # minlen=8: minimum password length
        # difok=3: number of characters that must be different from old password
        # reject_username: reject passwords containing username
        # minclass=3: minimum character classes (upper, lower, digit, other)
        # maxrepeat=2: maximum consecutive repeated characters
        # dcredit=1, ucredit=1, lcredit=1, ocredit=1: require at least one digit, upper, lower, other
        
        if ! grep -q "pam_pwquality.so" /etc/pam.d/common-password; then
            echo -e "${blue}Adding pam_pwquality configuration...${reset}"
            sudo sed -i '/pam_unix.so/i password requisite pam_pwquality.so retry=3 minlen=8 difok=3 reject_username minclass=3 maxrepeat=2 dcredit=-1 ucredit=-1 lcredit=-1 ocredit=-1' /etc/pam.d/common-password
        fi
        
        # Add password history (remember last 24 passwords)
        if ! grep -q "pam_pwhistory.so" /etc/pam.d/common-password; then
            echo -e "${blue}Adding password history configuration...${reset}"
            sudo sed -i '/pam_unix.so/i password requisite pam_pwhistory.so use_authtok remember=24 enforce_for_root' /etc/pam.d/common-password
        fi
        
        echo -e "${green}Advanced password policies applied successfully${reset}"
    elif dpkg -l | grep -q libpam-cracklib; then
        echo -e "${blue}Using pam_cracklib for password policies...${reset}"
        
        if ! grep -q "pam_cracklib.so" /etc/pam.d/common-password; then
            echo -e "${blue}Adding pam_cracklib configuration...${reset}"
            sudo sed -i '/pam_unix.so/i password requisite pam_cracklib.so retry=3 minlen=8 difok=3 reject_username minclass=3 maxrepeat=2 dcredit=1 ucredit=1 lcredit=1 ocredit=1' /etc/pam.d/common-password
        fi
        
        if ! grep -q "pam_pwhistory.so" /etc/pam.d/common-password; then
            echo -e "${blue}Adding password history configuration...${reset}"
            sudo sed -i '/pam_unix.so/i password requisite pam_pwhistory.so use_authtok remember=24 enforce_for_root' /etc/pam.d/common-password
        fi
        
        echo -e "${green}Advanced password policies applied successfully${reset}"
    else
        echo -e "${red}Neither pam_pwquality nor pam_cracklib is installed. Skipping advanced policies.${reset}"
        echo -e "${blue}Consider installing: sudo apt install libpam-pwquality${reset}"
    fi
else
    echo "Skipping advanced password policies."
fi

status_success 12

exit 0
