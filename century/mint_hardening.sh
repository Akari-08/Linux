#!/bin/bash
################################################################################
# Century Scripts - Linux Mint 21 (Vanessa) Comprehensive Hardening
# Addresses Mint-specific components, desktop persistence, and security
# Detection-first, scoring-safe, idempotent execution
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

MINT_FINDINGS=0

################################################################################
# FUNCTION: Detect Linux Mint environment
################################################################################
detect_mint() {
    echo -e "${cyan}${bold}[INFO] Detecting Linux Mint Environment${reset}"
    
    local is_mint=false
    local mint_version=""
    local mint_codename=""
    local mint_edition=""
    
    # Check /etc/linuxmint/info
    if [ -f /etc/linuxmint/info ]; then
        is_mint=true
        mint_version=$(grep "^RELEASE=" /etc/linuxmint/info 2>/dev/null | cut -d= -f2)
        mint_codename=$(grep "^CODENAME=" /etc/linuxmint/info 2>/dev/null | cut -d= -f2)
        mint_edition=$(grep "^EDITION=" /etc/linuxmint/info 2>/dev/null | cut -d= -f2 | tr -d '"')
    fi
    
    # Fallback to lsb-release
    if [ "$is_mint" = "false" ] && [ -f /etc/lsb-release ]; then
        if grep -q "LinuxMint" /etc/lsb-release 2>/dev/null; then
            is_mint=true
            mint_version=$(grep "DISTRIB_RELEASE" /etc/lsb-release | cut -d= -f2)
            mint_codename=$(grep "DISTRIB_CODENAME" /etc/lsb-release | cut -d= -f2)
        fi
    fi
    
    if [ "$is_mint" = "true" ]; then
        echo -e "${green}✓ Linux Mint detected${reset}"
        echo -e "  ${cyan}Version: ${mint_version}${reset}"
        echo -e "  ${cyan}Codename: ${mint_codename}${reset}"
        echo -e "  ${cyan}Edition: ${mint_edition}${reset}"
        
        # Log detection
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] Linux Mint $mint_version ($mint_codename) - $mint_edition detected" >> "${LOGGING_DIR}/mint_hardening.txt"
        
        # Check if this is Mint 21.x (Vanessa/Vera/Victoria/Virginia)
        if [[ "$mint_version" =~ ^21\. ]]; then
            echo -e "${green}✓ Linux Mint 21.x confirmed - proceeding with hardening${reset}"
            return 0
        else
            echo -e "${yellow}⚠ Warning: This script is optimized for Linux Mint 21.x${reset}"
            echo -e "${yellow}  Current version: $mint_version - some checks may not apply${reset}"
            return 0
        fi
    else
        echo -e "${yellow}⚠ Linux Mint not detected - some Mint-specific checks will be skipped${reset}"
        return 1
    fi
}

################################################################################
# FUNCTION: Log Mint hardening finding
################################################################################
log_mint_finding() {
    local severity="$1"
    local description="$2"
    local details="${3:-}"
    
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] $description" >> "${LOGGING_DIR}/mint_hardening.txt"
    [ -n "$details" ] && echo "    Details: $details" >> "${LOGGING_DIR}/mint_hardening.txt"
}

################################################################################
# SECTION: Cinnamon Desktop Environment Hardening
################################################################################
harden_cinnamon() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        Cinnamon Desktop Hardening${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    # Check if Cinnamon is installed
    if ! command_exists cinnamon; then
        echo -e "${yellow}Cinnamon not installed - skipping Cinnamon hardening${reset}"
        return 0
    fi
    
    echo -e "${cyan}[INFO] Checking Cinnamon security settings...${reset}"
    
    # 1. Disable screen lock bypass via dconf
    echo -e "${cyan}Checking screen lock settings...${reset}"
    
    # Create system-wide dconf profile for Cinnamon if needed
    local dconf_profile_dir="/etc/dconf/profile"
    local dconf_db_dir="/etc/dconf/db/local.d"
    
    mkdir -p "$dconf_profile_dir" "$dconf_db_dir" 2>/dev/null
    
    # Check for dangerous Cinnamon settings
    if [ -d "/home" ]; then
        for user_home in /home/*; do
            [ ! -d "$user_home" ] && continue
            local username=$(basename "$user_home")
            
            # Check Cinnamon screensaver settings
            local cinnamon_settings="$user_home/.config/dconf/user"
            if [ -f "$cinnamon_settings" ]; then
                # Using dconf to check settings would require user context
                # Instead, check for known dangerous config files
                :
            fi
            
            # Check for disabled screen lock in Cinnamon
            local screensaver_conf="$user_home/.cinnamon/configs/screensaver"
            if [ -d "$screensaver_conf" ]; then
                local lock_disabled=$(grep -r '"lock-enabled".*false' "$screensaver_conf" 2>/dev/null)
                if [ -n "$lock_disabled" ]; then
                    echo -e "${yellow}⚠ User $username has screen lock disabled in Cinnamon${reset}"
                    log_mint_finding "MEDIUM" "Screen lock disabled" "User: $username"
                    MINT_FINDINGS=$((MINT_FINDINGS+ 1))
                fi
            fi
        done
    fi
    
    # 2. Check for dangerous extensions/spices
    echo -e "${cyan}Checking Cinnamon extensions (spices)...${reset}"
    
    # System-wide extensions
    local sys_extensions="/usr/share/cinnamon/extensions"
    if [ -d "$sys_extensions" ]; then
        echo -e "${dim}System extensions directory: $sys_extensions${reset}"
    fi
    
    # User extensions - check for suspicious ones
    for user_home in /home/*; do
        [ ! -d "$user_home" ] && continue
        local username=$(basename "$user_home")
        local user_extensions="$user_home/.local/share/cinnamon/extensions"
        
        if [ -d "$user_extensions" ]; then
            local ext_count=$(find "$user_extensions" -maxdepth 1 -type d 2>/dev/null | wc -l)
            if [ "$ext_count" -gt 1 ]; then
                echo -e "${cyan}User $username has $((ext_count - 1)) Cinnamon extension(s):${reset}"
                find "$user_extensions" -maxdepth 1 -type d -printf "  • %f\n" 2>/dev/null | tail -n +2
                
                # Check extension metadata for suspicious exec commands
                find "$user_extensions" -name "*.js" -exec grep -l "Gio.Subprocess\|GLib.spawn" {} \; 2>/dev/null | while read -r js_file; do
                    echo -e "${yellow}  ⚠ Extension with subprocess capability: $(dirname "$js_file" | xargs basename)${reset}"
                    log_mint_finding "LOW" "Extension with subprocess capability" "$js_file"
                done
            fi
        fi
    done
    
    # 3. Check Cinnamon autostart via desklets/applets
    echo -e "${cyan}Checking Cinnamon desklets and applets...${reset}"
    
    for user_home in /home/*; do
        [ ! -d "$user_home" ] && continue
        local username=$(basename "$user_home")
        
        # Check desklets
        local user_desklets="$user_home/.local/share/cinnamon/desklets"
        if [ -d "$user_desklets" ] && [ "$(ls -A "$user_desklets" 2>/dev/null)" ]; then
            echo -e "${cyan}User $username desklets:${reset}"
            ls "$user_desklets" 2>/dev/null | while read -r desklet; do
                echo -e "  • $desklet"
            done
        fi
        
        # Check applets
        local user_applets="$user_home/.local/share/cinnamon/applets"
        if [ -d "$user_applets" ] && [ "$(ls -A "$user_applets" 2>/dev/null)" ]; then
            echo -e "${cyan}User $username applets:${reset}"
            ls "$user_applets" 2>/dev/null | while read -r applet; do
                echo -e "  • $applet"
            done
        fi
    done
    
    echo -e "${green}✓ Cinnamon desktop audit complete${reset}"
}

################################################################################
# SECTION: LightDM/Slick-Greeter Hardening
################################################################################
harden_lightdm_mint() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        LightDM / Slick-Greeter Hardening${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    local lightdm_conf="/etc/lightdm/lightdm.conf"
    local lightdm_conf_d="/etc/lightdm/lightdm.conf.d"
    local slick_conf="/etc/lightdm/slick-greeter.conf"
    
    # Check if LightDM is in use
    if [ ! -f /etc/X11/default-display-manager ] || ! grep -q lightdm /etc/X11/default-display-manager 2>/dev/null; then
        echo -e "${yellow}LightDM not the default display manager - checking anyway${reset}"
    fi
    
    # 1. Check for autologin (CRITICAL for CyberPatriot)
    echo -e "${cyan}Checking for autologin configuration...${reset}"
    
    local autologin_found=false
    
    # Check main config
    if [ -f "$lightdm_conf" ]; then
        local autologin_user=$(grep -E "^autologin-user=" "$lightdm_conf" 2>/dev/null | cut -d= -f2)
        if [ -n "$autologin_user" ] && [ "$autologin_user" != "" ]; then
            echo -e "${red}⚠ CRITICAL: Autologin enabled for user: $autologin_user${reset}"
            log_mint_finding "CRITICAL" "Autologin enabled in lightdm.conf" "User: $autologin_user"
            autologin_found=true
            MINT_FINDINGS=$((MINT_FINDINGS+ 1))
            
            if YN_prompt "Disable autologin for $autologin_user?" Y; then
                backup_file "$lightdm_conf"
                sed -i 's/^autologin-user=.*/autologin-user=/' "$lightdm_conf"
                echo -e "${green}✓ Autologin disabled${reset}"
            fi
        fi
    fi
    
    # Check conf.d directory
    if [ -d "$lightdm_conf_d" ]; then
        for conf in "$lightdm_conf_d"/*.conf; do
            [ ! -f "$conf" ] && continue
            
            local autologin_user=$(grep -E "^autologin-user=" "$conf" 2>/dev/null | cut -d= -f2)
            if [ -n "$autologin_user" ] && [ "$autologin_user" != "" ]; then
                echo -e "${red}⚠ CRITICAL: Autologin in $conf for user: $autologin_user${reset}"
                log_mint_finding "CRITICAL" "Autologin enabled" "File: $conf, User: $autologin_user"
                autologin_found=true
                MINT_FINDINGS=$((MINT_FINDINGS+ 1))
                
                if YN_prompt "Disable autologin in $conf?" Y; then
                    backup_file "$conf"
                    sed -i 's/^autologin-user=.*/autologin-user=/' "$conf"
                    echo -e "${green}✓ Autologin disabled in $conf${reset}"
                fi
            fi
        done
    fi
    
    if [ "$autologin_found" = "false" ]; then
        echo -e "${green}✓ No autologin configured${reset}"
    fi
    
    # 2. Check guest session (should be disabled)
    echo -e "${cyan}Checking guest session settings...${reset}"
    
    local guest_enabled=true
    if [ -f "$lightdm_conf" ]; then
        if grep -q "^allow-guest=false" "$lightdm_conf" 2>/dev/null; then
            guest_enabled=false
        fi
    fi
    
    if [ "$guest_enabled" = "true" ]; then
        echo -e "${yellow}⚠ Guest session may be enabled${reset}"
        log_mint_finding "MEDIUM" "Guest session not explicitly disabled"
        MINT_FINDINGS=$((MINT_FINDINGS+ 1))
        
        if YN_prompt "Disable guest session?" Y; then
            mkdir -p /etc/lightdm
            if [ -f "$lightdm_conf" ]; then
                backup_file "$lightdm_conf"
                # Remove existing allow-guest line and add new one
                sed -i '/^allow-guest=/d' "$lightdm_conf"
                # Add under [Seat:*] section or create it
                if grep -q "^\[Seat:\*\]" "$lightdm_conf"; then
                    sed -i '/^\[Seat:\*\]/a allow-guest=false' "$lightdm_conf"
                else
                    echo -e "\n[Seat:*]\nallow-guest=false" >> "$lightdm_conf"
                fi
            else
                echo -e "[Seat:*]\nallow-guest=false" > "$lightdm_conf"
            fi
            echo -e "${green}✓ Guest session disabled${reset}"
        fi
    else
        echo -e "${green}✓ Guest session disabled${reset}"
    fi
    
    # 3. Hide user list (recommended)
    echo -e "${cyan}Checking user list visibility...${reset}"
    
    local users_hidden=false
    if [ -f "$lightdm_conf" ] && grep -q "^greeter-hide-users=true" "$lightdm_conf" 2>/dev/null; then
        users_hidden=true
    fi
    
    if [ "$users_hidden" = "false" ]; then
        echo -e "${yellow}⚠ User list visible on login screen${reset}"
        
        if YN_prompt "Hide user list on login screen?" Y; then
            mkdir -p /etc/lightdm
            if [ -f "$lightdm_conf" ]; then
                backup_file "$lightdm_conf"
                sed -i '/^greeter-hide-users=/d' "$lightdm_conf"
                if grep -q "^\[Seat:\*\]" "$lightdm_conf"; then
                    sed -i '/^\[Seat:\*\]/a greeter-hide-users=true' "$lightdm_conf"
                else
                    echo -e "\n[Seat:*]\ngreeter-hide-users=true" >> "$lightdm_conf"
                fi
            else
                echo -e "[Seat:*]\ngreeter-hide-users=true" > "$lightdm_conf"
            fi
            echo -e "${green}✓ User list hidden${reset}"
        fi
    else
        echo -e "${green}✓ User list already hidden${reset}"
    fi
    
    # 4. Slick-greeter specific settings
    if [ -f "$slick_conf" ] || command_exists slick-greeter; then
        echo -e "${cyan}Checking Slick-Greeter settings...${reset}"
        
        if [ -f "$slick_conf" ]; then
            # Check for insecure settings
            if grep -q "^draw-grid=false" "$slick_conf" 2>/dev/null; then
                echo -e "${dim}Slick-greeter grid drawing disabled${reset}"
            fi
        fi
        
        echo -e "${green}✓ Slick-greeter configuration checked${reset}"
    fi
    
    # 5. Set secure permissions
    echo -e "${cyan}Setting secure permissions on LightDM configs...${reset}"
    
    if [ -f "$lightdm_conf" ]; then
        chmod 644 "$lightdm_conf"
        chown root:root "$lightdm_conf"
    fi
    
    if [ -d "$lightdm_conf_d" ]; then
        chmod 755 "$lightdm_conf_d"
        find "$lightdm_conf_d" -type f -exec chmod 644 {} \;
        find "$lightdm_conf_d" -type f -exec chown root:root {} \;
    fi
    
    echo -e "${green}✓ LightDM/Slick-greeter hardening complete${reset}"
}

################################################################################
# SECTION: Mint System Tools Hardening
################################################################################
harden_mint_tools() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        Mint System Tools Hardening${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    # 1. Check mintupdate sudoers entries
    echo -e "${cyan}Checking mintupdate sudoers configuration...${reset}"
    
    local mintupdate_sudoers="/etc/sudoers.d/mintupdate"
    if [ -f "$mintupdate_sudoers" ]; then
        echo -e "${dim}mintupdate sudoers file exists${reset}"
        
        # Check for overly permissive entries
        if grep -q "NOPASSWD: ALL" "$mintupdate_sudoers" 2>/dev/null; then
            echo -e "${red}⚠ CRITICAL: mintupdate sudoers has NOPASSWD: ALL${reset}"
            log_mint_finding "CRITICAL" "Overly permissive mintupdate sudoers"
            MINT_FINDINGS=$((MINT_FINDINGS+ 1))
            
            if YN_prompt "Review/fix mintupdate sudoers?" Y; then
                cat "$mintupdate_sudoers"
            fi
        else
            echo -e "${green}✓ mintupdate sudoers appears properly scoped${reset}"
        fi
    fi
    
    # 2. Check mintsources sudoers
    local mintsources_sudoers="/etc/sudoers.d/mintsources"
    if [ -f "$mintsources_sudoers" ]; then
        if grep -q "NOPASSWD: ALL" "$mintsources_sudoers" 2>/dev/null; then
            echo -e "${yellow}⚠ mintsources sudoers may be overly permissive${reset}"
            log_mint_finding "MEDIUM" "Review mintsources sudoers"
            MINT_FINDINGS=$((MINT_FINDINGS+ 1))
        fi
    fi
    
    # 3. Check mintdrivers sudoers
    local mintdrivers_sudoers="/etc/sudoers.d/mintdrivers"
    if [ -f "$mintdrivers_sudoers" ]; then
        echo -e "${dim}mintdrivers sudoers file exists${reset}"
    fi
    
    # 4. Check for casper live session sudoers (SHOULD NOT exist on installed system)
    local casper_sudoers="/etc/sudoers.d/casper"
    if [ -f "$casper_sudoers" ]; then
        echo -e "${red}⚠ CRITICAL: Live session sudoers file exists!${reset}"
        cat "$casper_sudoers"
        log_mint_finding "CRITICAL" "Casper live session sudoers present" "$casper_sudoers"
        MINT_FINDINGS=$((MINT_FINDINGS+ 1))
        
        if YN_prompt "Remove live session sudoers file?" Y; then
            backup_file "$casper_sudoers"
            rm -f "$casper_sudoers"
            echo -e "${green}✓ Removed casper sudoers${reset}"
        fi
    fi
    
    # 5. Check for live session user "mint"
    echo -e "${cyan}Checking for live session user...${reset}"
    
    if id "mint" &>/dev/null; then
        local mint_uid=$(id -u mint)
        if [ "$mint_uid" = "999" ]; then
            echo -e "${red}⚠ CRITICAL: Live session user 'mint' exists with UID 999${reset}"
            log_mint_finding "CRITICAL" "Live session user 'mint' present"
            MINT_FINDINGS=$((MINT_FINDINGS+ 1))
            
            echo -e "${yellow}This user should typically be removed on an installed system${reset}"
            if YN_prompt "Lock the 'mint' user account?" N; then
                usermod -L mint
                echo -e "${green}✓ User 'mint' locked${reset}"
            fi
        fi
    fi
    
    # 6. Check mintinstall configuration
    echo -e "${cyan}Checking mintinstall configuration...${reset}"
    
    local mintinstall_conf="/etc/mintinstall.conf"
    if [ -f "$mintinstall_conf" ]; then
        echo -e "${dim}mintinstall configuration exists${reset}"
    fi
    
    # 7. Check mintwelcome autostart
    echo -e "${cyan}Checking mintwelcome autostart...${reset}"
    
    local mintwelcome_autostart="/etc/xdg/autostart/mintwelcome.desktop"
    if [ -f "$mintwelcome_autostart" ]; then
        echo -e "${dim}mintwelcome autostart present (normal)${reset}"
    fi
    
    # 8. Check mintreport autostart
    local mintreport_autostart="/etc/xdg/autostart/mintreport.desktop"
    if [ -f "$mintreport_autostart" ]; then
        echo -e "${dim}mintreport autostart present (normal)${reset}"
    fi
    
    echo -e "${green}✓ Mint system tools audit complete${reset}"
}

################################################################################
# SECTION: Nemo File Manager Hardening
################################################################################
harden_nemo() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        Nemo File Manager Hardening${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    # Check if Nemo is installed
    if ! command_exists nemo; then
        echo -e "${yellow}Nemo not installed - skipping${reset}"
        return 0
    fi
    
    # 1. Check Nemo actions (potential persistence mechanism)
    echo -e "${cyan}Checking Nemo actions for suspicious entries...${reset}"
    
    local sys_actions="/usr/share/nemo/actions"
    local found_suspicious=false
    
    if [ -d "$sys_actions" ]; then
        # Look for actions that execute scripts
        for action in "$sys_actions"/*.nemo_action; do
            [ ! -f "$action" ] && continue
            
            local exec_cmd=$(grep "^Exec=" "$action" 2>/dev/null | cut -d= -f2-)
            if echo "$exec_cmd" | grep -qiE "nc |ncat|netcat|python|perl|bash.*-|curl|wget"; then
                echo -e "${yellow}⚠ Suspicious Nemo action: $(basename "$action")${reset}"
                echo -e "  ${dim}Exec: $exec_cmd${reset}"
                log_mint_finding "MEDIUM" "Suspicious Nemo action" "$action: $exec_cmd"
                found_suspicious=true
                MINT_FINDINGS=$((MINT_FINDINGS+ 1))
            fi
        done
    fi
    
    # Check user actions
    for user_home in /home/*; do
        [ ! -d "$user_home" ] && continue
        local username=$(basename "$user_home")
        local user_actions="$user_home/.local/share/nemo/actions"
        
        if [ -d "$user_actions" ]; then
            for action in "$user_actions"/*.nemo_action; do
                [ ! -f "$action" ] && continue
                
                local exec_cmd=$(grep "^Exec=" "$action" 2>/dev/null | cut -d= -f2-)
                echo -e "${cyan}User $username Nemo action: $(basename "$action")${reset}"
                echo -e "  ${dim}Exec: $exec_cmd${reset}"
                
                if echo "$exec_cmd" | grep -qiE "nc |ncat|netcat|python.*-c|perl.*-e|bash.*-i|curl|wget|/tmp/|/dev/shm"; then
                    echo -e "${red}⚠ SUSPICIOUS command in Nemo action!${reset}"
                    log_mint_finding "HIGH" "Suspicious user Nemo action" "$action: $exec_cmd"
                    found_suspicious=true
                    MINT_FINDINGS=$((MINT_FINDINGS+ 1))
                fi
            done
        fi
    done
    
    if [ "$found_suspicious" = "false" ]; then
        echo -e "${green}✓ No suspicious Nemo actions found${reset}"
    fi
    
    # 2. Check Nemo scripts directory
    echo -e "${cyan}Checking Nemo scripts directories...${reset}"
    
    for user_home in /home/*; do
        [ ! -d "$user_home" ] && continue
        local username=$(basename "$user_home")
        local nemo_scripts="$user_home/.local/share/nemo/scripts"
        
        if [ -d "$nemo_scripts" ] && [ "$(ls -A "$nemo_scripts" 2>/dev/null)" ]; then
            echo -e "${cyan}User $username has Nemo scripts:${reset}"
            find "$nemo_scripts" -type f -executable 2>/dev/null | while read -r script; do
                echo -e "  • $(basename "$script")"
                
                # Check for suspicious content
                if grep -lqiE "nc |ncat|netcat|/dev/tcp|curl.*\||wget.*\|" "$script" 2>/dev/null; then
                    echo -e "${red}    ⚠ Contains suspicious commands!${reset}"
                    log_mint_finding "HIGH" "Suspicious Nemo script" "$script"
                    MINT_FINDINGS=$((MINT_FINDINGS+ 1))
                fi
            done
        fi
    done
    
    # 3. Check Nemo extensions
    echo -e "${cyan}Checking Nemo extensions...${reset}"
    
    local sys_extensions="/usr/share/nemo-python/extensions"
    if [ -d "$sys_extensions" ] && [ "$(ls -A "$sys_extensions" 2>/dev/null)" ]; then
        echo -e "${dim}System Nemo extensions:${reset}"
        ls "$sys_extensions" 2>/dev/null | while read -r ext; do
            echo -e "  • $ext"
        done
    fi
    
    for user_home in /home/*; do
        [ ! -d "$user_home" ] && continue
        local username=$(basename "$user_home")
        local user_extensions="$user_home/.local/share/nemo-python/extensions"
        
        if [ -d "$user_extensions" ] && [ "$(ls -A "$user_extensions" 2>/dev/null)" ]; then
            echo -e "${yellow}User $username Nemo extensions:${reset}"
            ls "$user_extensions" 2>/dev/null | while read -r ext; do
                echo -e "  • $ext"
            done
        fi
    done
    
    echo -e "${green}✓ Nemo file manager audit complete${reset}"
}

################################################################################
# SECTION: Mint-specific Services and Timers
################################################################################
harden_mint_services() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        Mint Services & Timers Audit${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    # Mint-specific services that may need review
    local MINT_SERVICES=(
        "mintsystem"
    )
    
    # Check status of Mint services
    echo -e "${cyan}Checking Mint-specific services...${reset}"
    
    for service in "${MINT_SERVICES[@]}"; do
        local status="not found"
        if systemctl list-unit-files "${service}.service" &>/dev/null 2>&1; then
            if systemctl is-active --quiet "${service}.service" 2>/dev/null; then
                status="active"
                elif systemctl is-enabled --quiet "${service}.service" 2>/dev/null; then
                status="enabled"
            else
                status="disabled"
            fi
        fi
        echo -e "  ${cyan}${service}: ${status}${reset}"
    done
    
    # Check for suspicious user-created services
    echo -e "${cyan}Checking user systemd services...${reset}"
    
    for user_home in /home/*; do
        [ ! -d "$user_home" ] && continue
        local username=$(basename "$user_home")
        local user_systemd="$user_home/.config/systemd/user"
        
        if [ -d "$user_systemd" ]; then
            local user_services=$(find "$user_systemd" -name "*.service" 2>/dev/null)
            if [ -n "$user_services" ]; then
                echo -e "${yellow}User $username has custom systemd services:${reset}"
                echo "$user_services" | while read -r svc; do
                    echo -e "  • $(basename "$svc")"
                    
                    # Check for suspicious exec commands
                    if grep -qiE "ExecStart=.*(nc |ncat|python|perl|bash.*-|curl|wget|/tmp/)" "$svc" 2>/dev/null; then
                        echo -e "${red}    ⚠ Suspicious ExecStart command!${reset}"
                        log_mint_finding "HIGH" "Suspicious user service" "$svc"
                        MINT_FINDINGS=$((MINT_FINDINGS+ 1))
                    fi
                done
            fi
        fi
    done
    
    # Check systemd timers
    echo -e "${cyan}Checking systemd timers...${reset}"
    
    local suspicious_timers=$(systemctl list-timers --all --no-pager 2>/dev/null | grep -vE "^NEXT|^$|timers listed" | head -20)
    if [ -n "$suspicious_timers" ]; then
        echo -e "${dim}Active timers:${reset}"
        echo "$suspicious_timers" | head -10
    fi
    
    echo -e "${green}✓ Mint services audit complete${reset}"
}

################################################################################
# SECTION: Mint Autostart and Persistence Vectors
################################################################################
harden_mint_autostart() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        Mint Autostart & Persistence Vectors${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    # 1. Check XDG autostart directories
    echo -e "${cyan}Checking XDG autostart directories...${reset}"
    
    # System autostart
    local sys_autostart="/etc/xdg/autostart"
    if [ -d "$sys_autostart" ]; then
        echo -e "${dim}System autostart entries:${reset}"
        local suspicious_autostart=false
        
        for desktop in "$sys_autostart"/*.desktop; do
            [ ! -f "$desktop" ] && continue
            
            local name=$(grep -m1 "^Name=" "$desktop" 2>/dev/null | cut -d= -f2)
            local exec_cmd=$(grep -m1 "^Exec=" "$desktop" 2>/dev/null | cut -d= -f2-)
            
            # Flag non-standard autostart entries
            if echo "$exec_cmd" | grep -qiE "nc |ncat|netcat|python.*-c|perl.*-e|bash.*-i|curl.*\||wget.*\||/tmp/|/dev/shm"; then
                echo -e "${red}⚠ SUSPICIOUS: $name${reset}"
                echo -e "  ${red}Exec: $exec_cmd${reset}"
                log_mint_finding "CRITICAL" "Suspicious system autostart" "$desktop: $exec_cmd"
                suspicious_autostart=true
                MINT_FINDINGS=$((MINT_FINDINGS+ 1))
            fi
        done
        
        if [ "$suspicious_autostart" = "false" ]; then
            echo -e "${green}✓ No suspicious system autostart entries${reset}"
        fi
    fi
    
    # User autostart
    for user_home in /home/*; do
        [ ! -d "$user_home" ] && continue
        local username=$(basename "$user_home")
        local user_autostart="$user_home/.config/autostart"
        
        if [ -d "$user_autostart" ] && [ "$(ls -A "$user_autostart" 2>/dev/null)" ]; then
            echo -e "${cyan}User $username autostart entries:${reset}"
            
            for desktop in "$user_autostart"/*.desktop; do
                [ ! -f "$desktop" ] && continue
                
                local name=$(grep -m1 "^Name=" "$desktop" 2>/dev/null | cut -d= -f2)
                local exec_cmd=$(grep -m1 "^Exec=" "$desktop" 2>/dev/null | cut -d= -f2-)
                
                echo -e "  • $name"
                echo -e "    ${dim}Exec: $exec_cmd${reset}"
                
                # Check for suspicious patterns
                if echo "$exec_cmd" | grep -qiE "nc |ncat|netcat|python.*-c|perl.*-e|bash.*-i|curl|wget|/tmp/|/dev/shm|/dev/tcp"; then
                    echo -e "${red}    ⚠ SUSPICIOUS COMMAND!${reset}"
                    log_mint_finding "CRITICAL" "Suspicious user autostart" "$desktop: $exec_cmd"
                    MINT_FINDINGS=$((MINT_FINDINGS+ 1))
                    
                    if YN_prompt "    Remove this autostart entry?" N; then
                        rm -f "$desktop"
                        echo -e "${green}    ✓ Removed${reset}"
                    fi
                fi
            done
        fi
    done
    
    # 2. Check Cinnamon-specific autostart
    echo -e "${cyan}Checking Cinnamon session autostart...${reset}"
    
    for user_home in /home/*; do
        [ ! -d "$user_home" ] && continue
        local username=$(basename "$user_home")
        
        # Cinnamon spices autostart
        local cinnamon_autostart="$user_home/.cinnamon/configs"
        if [ -d "$cinnamon_autostart" ]; then
            # Check for startup applications configured in Cinnamon
            local startup_apps=$(find "$cinnamon_autostart" -name "*.json" -exec grep -l "autostart\|startup" {} \; 2>/dev/null)
            if [ -n "$startup_apps" ]; then
                echo -e "${dim}User $username has Cinnamon startup configs${reset}"
            fi
        fi
    done
    
    # 3. Check for bashrc/profile persistence
    echo -e "${cyan}Checking shell profile persistence...${reset}"
    
    for user_home in /home/*; do
        [ ! -d "$user_home" ] && continue
        local username=$(basename "$user_home")
        
        for profile in "$user_home/.bashrc" "$user_home/.bash_profile" "$user_home/.profile" "$user_home/.bash_login"; do
            [ ! -f "$profile" ] && continue
            
            # Check for suspicious commands
            local suspicious=$(grep -nE "(nc |ncat |netcat |/dev/tcp|curl.*\||wget.*\||python.*-c|perl.*-e|base64.*-d)" "$profile" 2>/dev/null | grep -v "^#")
            if [ -n "$suspicious" ]; then
                echo -e "${red}⚠ Suspicious commands in $profile:${reset}"
                echo "$suspicious"
                log_mint_finding "HIGH" "Suspicious shell profile" "$profile"
                MINT_FINDINGS=$((MINT_FINDINGS+ 1))
            fi
        done
    done
    
    # 4. Check for .xsession/.xinitrc persistence
    echo -e "${cyan}Checking X session initialization...${reset}"
    
    for user_home in /home/*; do
        [ ! -d "$user_home" ] && continue
        local username=$(basename "$user_home")
        
        for xfile in "$user_home/.xsession" "$user_home/.xinitrc" "$user_home/.xprofile"; do
            if [ -f "$xfile" ]; then
                echo -e "${yellow}User $username has $xfile${reset}"
                
                local suspicious=$(grep -nE "(nc |ncat |netcat |/dev/tcp|curl|wget|python|perl)" "$xfile" 2>/dev/null | grep -v "^#")
                if [ -n "$suspicious" ]; then
                    echo -e "${red}  ⚠ Contains suspicious commands:${reset}"
                    echo "$suspicious"
                    log_mint_finding "HIGH" "Suspicious X session file" "$xfile"
                    MINT_FINDINGS=$((MINT_FINDINGS+ 1))
                fi
            fi
        done
    done
    
    echo -e "${green}✓ Autostart and persistence audit complete${reset}"
}

################################################################################
# SECTION: NetworkManager Mint Defaults
################################################################################
harden_networkmanager_mint() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        NetworkManager Configuration${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    local nm_conf="/etc/NetworkManager/NetworkManager.conf"
    local nm_conf_d="/etc/NetworkManager/conf.d"
    
    # Check if NetworkManager is in use
    if ! systemctl is-active --quiet NetworkManager 2>/dev/null; then
        echo -e "${yellow}NetworkManager not active - skipping${reset}"
        return 0
    fi
    
    echo -e "${cyan}Checking NetworkManager configuration...${reset}"
    
    # 1. Check for dispatcher scripts
    local nm_dispatcher="/etc/NetworkManager/dispatcher.d"
    if [ -d "$nm_dispatcher" ]; then
        echo -e "${cyan}NetworkManager dispatcher scripts:${reset}"
        
        for script in "$nm_dispatcher"/*; do
            [ ! -f "$script" ] && continue
            
            echo -e "  • $(basename "$script")"
            
            # Check for suspicious content
            if grep -qiE "nc |ncat|netcat|curl.*\||wget.*\||/dev/tcp" "$script" 2>/dev/null; then
                echo -e "${red}    ⚠ Contains suspicious commands!${reset}"
                log_mint_finding "HIGH" "Suspicious NM dispatcher script" "$script"
                MINT_FINDINGS=$((MINT_FINDINGS+ 1))
            fi
        done
    fi
    
    # 2. Check connectivity check settings
    echo -e "${cyan}Checking connectivity check settings...${reset}"
    
    if [ -f "$nm_conf" ]; then
        local connectivity_uri=$(grep "^uri=" "$nm_conf" 2>/dev/null | cut -d= -f2)
        if [ -n "$connectivity_uri" ]; then
            echo -e "${dim}Connectivity check URI: $connectivity_uri${reset}"
        fi
    fi
    
    # 3. Check for saved connections with sensitive data
    local nm_connections="/etc/NetworkManager/system-connections"
    if [ -d "$nm_connections" ]; then
        local conn_count=$(find "$nm_connections" -type f 2>/dev/null | wc -l)
        echo -e "${dim}Saved network connections: $conn_count${reset}"
        
        # Check permissions
        local bad_perms=$(find "$nm_connections" -type f ! -perm 600 2>/dev/null)
        if [ -n "$bad_perms" ]; then
            echo -e "${yellow}⚠ Some connection files have insecure permissions${reset}"
            log_mint_finding "MEDIUM" "Insecure NM connection permissions"
            
            if YN_prompt "Fix permissions on connection files?" Y; then
                chmod 600 "$nm_connections"/* 2>/dev/null
                echo -e "${green}✓ Permissions fixed${reset}"
            fi
        fi
    fi
    
    echo -e "${green}✓ NetworkManager audit complete${reset}"
}

################################################################################
# MAIN EXECUTION
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century - Linux Mint 21 Hardening${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Initialize log file
mkdir -p "$LOGGING_DIR"
echo "=== Linux Mint Hardening Started $(date) ===" >> "${LOGGING_DIR}/mint_hardening.txt"

# Detect environment
if ! detect_mint; then
    echo -e "${yellow}Continuing with Mint-specific checks anyway...${reset}"
fi

echo ""

# Run all hardening sections
harden_cinnamon
harden_lightdm_mint
harden_mint_tools
harden_nemo
harden_mint_services
harden_mint_autostart
harden_networkmanager_mint

################################################################################
# Summary
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Linux Mint Hardening Summary${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

if [ $MINT_FINDINGS -eq 0 ]; then
    echo -e "${green}✓ No security findings detected${reset}"
else
    echo -e "${yellow}⚠ Total findings: $MINT_FINDINGS${reset}"
fi

echo ""
echo -e "${cyan}Detailed log: ${LOGGING_DIR}/mint_hardening.txt${reset}"
echo ""

echo "=== Linux Mint Hardening Completed $(date) ===" >> "${LOGGING_DIR}/mint_hardening.txt"
echo "Total findings: $MINT_FINDINGS" >> "${LOGGING_DIR}/mint_hardening.txt"

exit 0
