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
    
    # Use 'if grep' to handle the exit code properly
    if grep -rn "pam_permit.so" /etc/pam.d/ 2>/dev/null | grep -vq "^#"; then
        local pam_permit
        pam_permit=$(grep -rn "pam_permit.so" /etc/pam.d/ 2>/dev/null | grep -v "^#")
        echo -e "${red}⚠ CRITICAL: pam_permit.so found:${reset}"
        echo "$pam_permit"
        #        log_pam_finding "CRITICAL" "pam_permit.so found" ""
        PAM_FINDINGS=$((PAM_FINDINGS + 1))
    else
        echo -e "${green}✓ No pam_permit.so bypass found${reset}"
    fi
    echo ""
    return 0
}

################################################################################
# SECURITY CHECK: nullok option (allows empty passwords)
################################################################################
check_nullok() {
    echo -e "${yellow}${bold}[HIGH] Checking for nullok Option${reset}"
    
    if grep -rn "nullok" /etc/pam.d/ 2>/dev/null | grep -vq "^#"; then
        local nullok
        nullok=$(grep -rn "nullok" /etc/pam.d/ 2>/dev/null | grep -v "^#")
        echo -e "${yellow}⚠ nullok found:${reset}"
        echo "$nullok"
        # log_pam_finding "HIGH" "nullok found" ""
        PAM_FINDINGS=$((PAM_FINDINGS + 1))
    else
        echo -e "${green}✓ No nullok option found${reset}"
    fi
    echo ""
    return 0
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
            
            local is_managed=false
            if command -v dpkg &>/dev/null; then
                dpkg -S "$mod" &>/dev/null && is_managed=true
                elif command -v rpm &>/dev/null; then
                rpm -qf "$mod" &>/dev/null && is_managed=true
            fi
            
            if [ "$is_managed" = false ]; then
                echo -e "${red}⚠ Non-package PAM module: $mod${reset}"
                # log_pam_finding "HIGH" "Non-package PAM module" "$mod"
                PAM_FINDINGS=$((PAM_FINDINGS + 1))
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
            # log_pam_finding "MEDIUM" "Network authentication sources in nsswitch.conf" ""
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
            # log_pam_finding "HIGH" "PAM file is world-writable" "$file"
            PAM_FINDINGS=$((PAM_FINDINGS+ 1))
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
    
    if [ -f /etc/pam.d/common-auth ]; then
        # Check if pam_unix is missing
        if ! grep -q "pam_unix.so" /etc/pam.d/common-auth; then
            echo -e "${red}⚠ pam_unix.so missing from common-auth!${reset}"
            PAM_FINDINGS=$((PAM_FINDINGS + 1))
        fi
        
        # Capture line numbers safely
        local sufficient_before=$(grep -n "sufficient" /etc/pam.d/common-auth | head -1 | cut -d: -f1)
        local required_first=$(grep -n "required.*pam_unix" /etc/pam.d/common-auth | head -1 | cut -d: -f1)
        
        if [[ -n "$sufficient_before" && -n "$required_first" ]]; then
            if [ "$sufficient_before" -lt "$required_first" ]; then
                echo -e "${yellow}⚠ Sufficient module before required - possible bypass${reset}"
            fi
        fi
    fi
    echo -e "${green}✓ PAM stack audit complete${reset}"
    echo ""
    return 0
}

################################################################################
# Run all PAM security checks
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century PAM Security Audit${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

check_pam_permit
check_nullok
check_pam_modules
check_nsswitch
check_pam_permissions
check_pam_stack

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
        if [ -f "/home/$SUDO_USER/Linux/century/baselining/pam.d/$i" ] && [ -f "/etc/pam.d/$i" ]; then
            if ! diff -q "/home/$SUDO_USER/Linux/century/baselining/pam.d/$i" "/etc/pam.d/$i" >/dev/null; then
                
                read -p "$i is not the same as the exemplar. Would you like to replace it? [y/n]: " response
                if [ "$response" == "y" ];then
                    echo -e "${blue}Replacing $i with the baseline...${reset}"
                    logging_command "cp /home/$SUDO_USER/Linux/century/baselining/pam.d/$i /etc/pam.d/$i" "Successfully replaced $i with the baseline." "Error: Failed to replace $i with the baseline." "logging"
                else
                    echo "Skipping replacing $i."
                fi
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
        return 1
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
        return 1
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
