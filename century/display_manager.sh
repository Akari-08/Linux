#!/bin/bash
# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

# Ensure running as root
if [[ $EUID -ne 0 ]]; then
    echo -e "${red}This script must be run as root.${reset}"
    exit 1
fi

# Ask which DM to harden
echo -e "${blue}Which display manager do you want to harden?${reset}"
echo "1) gdm3"
echo "2) lightdm"
read -rp "Enter 1 or 2: " dm_choice

case "$dm_choice" in
    1)
        DM="gdm3"
        ;;
    2)
        DM="lightdm"
        ;;
    *)
        echo -e "${red}Invalid choice. Exiting.${reset}"
        exit 1
        ;;
esac

echo -e "${blue}Hardening $DM...${reset}"

##########################
# Common Hardening Steps #
##########################

# 1. Lock down the login screen
echo -e "${blue}Setting idle timeout and automatic logout...${reset}"
if [ "$DM" == "gdm3" ]; then
    GDM_CONF="/etc/gdm3/greeter.dconf-defaults"
    if [ -f "$GDM_CONF" ]; then
        sudo sed -i '/# automatic-logout/d' "$GDM_CONF"
        echo "[org/gnome/login-screen]" | sudo tee -a "$GDM_CONF"
        echo "automatic-logout=true" | sudo tee -a "$GDM_CONF"
        echo "automatic-logout-delay=900" | sudo tee -a "$GDM_CONF"  # 15 minutes
    fi
elif [ "$DM" == "lightdm" ]; then
    LIGHTDM_CONF="/etc/lightdm/lightdm.conf"
    sudo mkdir -p /etc/lightdm
    echo "[Seat:*]" | sudo tee "$LIGHTDM_CONF"
    echo "autologin-user=" | sudo tee -a "$LIGHTDM_CONF"   # disable autologin
    echo "greeter-hide-users=true" | sudo tee -a "$LIGHTDM_CONF"
    echo "greeter-show-manual-login=true" | sudo tee -a "$LIGHTDM_CONF"
fi

# 2. Disable guest login
echo -e "${blue}Disabling guest login...${reset}"
if [ "$DM" == "gdm3" ]; then
    sudo mkdir -p /etc/dconf/db/gdm.d
    echo "[org/gnome/login-screen]" | sudo tee /etc/dconf/db/gdm.d/00-disable-guest
    echo "disable-guest=true" | sudo tee -a /etc/dconf/db/gdm.d/00-disable-guest
    sudo dconf update
elif [ "$DM" == "lightdm" ]; then
    sudo sed -i '/^allow-guest/d' /etc/lightdm/lightdm.conf || true
    echo "allow-guest=false" | sudo tee -a /etc/lightdm/lightdm.conf
fi

# 3. Lock down TTYs
echo -e "${blue}Locking down virtual consoles...${reset}"
for tty in {1..6}; do
    sudo chmod 600 /dev/tty$tty 2>/dev/null || true
done

# 4. Disable remote root login (if DM allows)
echo -e "${blue}Disabling root login at display manager...${reset}"
if [ "$DM" == "gdm3" ]; then
    sudo sed -i '/#AllowRoot/d' /etc/gdm3/custom.conf || true
    echo "[security]" | sudo tee -a /etc/gdm3/custom.conf
    echo "AllowRoot=false" | sudo tee -a /etc/gdm3/custom.conf
elif [ "$DM" == "lightdm" ]; then
    sudo sed -i '/^greeter-show-manual-login/d' /etc/lightdm/lightdm.conf || true
    echo "greeter-show-manual-login=true" | sudo tee -a /etc/lightdm/lightdm.conf
fi

# 5. Set secure permissions
echo -e "${blue}Setting secure permissions for config files...${reset}"
if [ "$DM" == "gdm3" ]; then
    sudo chmod 644 /etc/gdm3/custom.conf
    sudo chown root:root /etc/gdm3/custom.conf
elif [ "$DM" == "lightdm" ]; then
    sudo chmod 644 /etc/lightdm/lightdm.conf
    sudo chown root:root /etc/lightdm/lightdm.conf
fi

# 6. Optionally restart the service
read -rp "Do you want to restart $DM now to apply changes? [y/n]: " restart_choice
if [[ "$restart_choice" =~ ^[Yy]$ ]]; then
    echo -e "${blue}Restarting $DM...${reset}"
    sudo systemctl restart "$DM"
    echo -e "${green}$DM restarted successfully.${reset}"
else
    echo -e "${green}Remember to restart $DM later to apply changes.${reset}"
fi

echo -e "${green}$DM hardening complete.${reset}"

################################################################################
# PHASE III: Linux Mint 21 Specific Display Manager Checks
# Detects Mint/Cinnamon-specific backdoors in display manager layer
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Phase III: Mint-Specific Display Manager Security${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

DM_FINDINGS=0

# Check if running on Linux Mint
if is_linux_mint 2>/dev/null || [ -f /etc/linuxmint/info ]; then
    echo -e "${cyan}Detected: Linux Mint $(get_mint_version 2>/dev/null || grep RELEASE /etc/linuxmint/info 2>/dev/null | cut -d= -f2)${reset}"
    echo ""
    
    ############################################################################
    # PHASE III: LightDM Backdoor Detection (Mint default)
    # Why setters use it: LightDM hooks run as root before user session
    # Why teams miss it: Focus on GDM3, LightDM configs look like customization
    ############################################################################
    echo -e "${red}${bold}[CRITICAL] Checking LightDM for Mint-Specific Backdoors${reset}"
    
    # Check for display-setup-script (runs as root before X starts)
    if [ -f /etc/lightdm/lightdm.conf ]; then
        local setup_script=$(grep "^display-setup-script=" /etc/lightdm/lightdm.conf 2>/dev/null)
        if [ -n "$setup_script" ]; then
            echo -e "${red}⚠ display-setup-script configured (runs as root):${reset}"
            echo "    $setup_script"
            local script_path=$(echo "$setup_script" | cut -d= -f2)
            if [ -f "$script_path" ]; then
                if grep -qE "nc |netcat|curl|wget|python.*-c|bash.*-i|/dev/tcp" "$script_path" 2>/dev/null; then
                    echo -e "${red}    ⚠ SUSPICIOUS CONTENT IN SETUP SCRIPT!${reset}"
                    ((DM_FINDINGS++))
                fi
            fi
        fi
        
        # Check for session-setup-script (runs as user)
        local session_script=$(grep "^session-setup-script=" /etc/lightdm/lightdm.conf 2>/dev/null)
        if [ -n "$session_script" ]; then
            echo -e "${yellow}⚠ session-setup-script configured:${reset}"
            echo "    $session_script"
        fi
        
        # Check for greeter-setup-script
        local greeter_script=$(grep "^greeter-setup-script=" /etc/lightdm/lightdm.conf 2>/dev/null)
        if [ -n "$greeter_script" ]; then
            echo -e "${yellow}⚠ greeter-setup-script configured:${reset}"
            echo "    $greeter_script"
        fi
    fi
    
    # Check lightdm.conf.d drop-ins (often overlooked)
    if [ -d /etc/lightdm/lightdm.conf.d ]; then
        echo -e "${cyan}Checking LightDM drop-in configs...${reset}"
        for conf in /etc/lightdm/lightdm.conf.d/*.conf; do
            [ ! -f "$conf" ] && continue
            
            # Check for script configurations
            local scripts=$(grep -E "script=|wrapper=" "$conf" 2>/dev/null | grep -v "^#")
            if [ -n "$scripts" ]; then
                echo -e "${yellow}⚠ Scripts in $(basename "$conf"):${reset}"
                echo "$scripts" | sed 's/^/    /'
                ((DM_FINDINGS++))
            fi
            
            # Check for autologin
            if grep -q "^autologin-user=" "$conf" 2>/dev/null; then
                local autologin_user=$(grep "^autologin-user=" "$conf" | cut -d= -f2)
                echo -e "${yellow}⚠ Autologin enabled for: $autologin_user${reset}"
            fi
        done
    fi
    echo ""
    
    ############################################################################
    # PHASE III: Slick-Greeter Backdoors (Mint's default greeter)
    # Why setters use it: Can inject scripts via greeter theming
    # Why teams miss it: Greeter customization seems cosmetic
    ############################################################################
    echo -e "${yellow}${bold}[HIGH] Checking Slick-Greeter Configuration${reset}"
    
    if [ -f /etc/lightdm/slick-greeter.conf ]; then
        # Check for theme-based script injection
        local theme=$(grep "^theme-name=" /etc/lightdm/slick-greeter.conf 2>/dev/null | cut -d= -f2)
        if [ -n "$theme" ]; then
            local theme_dir="/usr/share/themes/$theme"
            if [ -d "$theme_dir" ]; then
                # Check for scripts in theme directory
                local theme_scripts=$(find "$theme_dir" -type f \( -name "*.sh" -o -name "*.py" \) 2>/dev/null)
                if [ -n "$theme_scripts" ]; then
                    echo -e "${yellow}⚠ Scripts in theme directory:${reset}"
                    echo "$theme_scripts" | sed 's/^/    /'
                fi
            fi
        fi
        
        # Check for logo/background that might be scripts
        local logo=$(grep "^logo=" /etc/lightdm/slick-greeter.conf 2>/dev/null | cut -d= -f2)
        if [ -n "$logo" ]; then
            if file "$logo" 2>/dev/null | grep -qi "script\|executable\|text"; then
                echo -e "${red}⚠ Logo file is not an image: $logo${reset}"
                ((DM_FINDINGS++))
            fi
        fi
    fi
    echo ""
    
    ############################################################################
    # PHASE III: Cinnamon Session Backdoors
    # Why setters use it: Cinnamon extensions run in user context with GUI access
    # Why teams miss it: Extensions look like personalization
    ############################################################################
    echo -e "${yellow}${bold}[HIGH] Checking Cinnamon Session Configuration${reset}"
    
    # Check system-wide Cinnamon extensions
    if [ -d /usr/share/cinnamon/extensions ]; then
        echo -e "${cyan}System Cinnamon extensions:${reset}"
        for ext in /usr/share/cinnamon/extensions/*; do
            [ ! -d "$ext" ] && continue
            local ext_name=$(basename "$ext")
            
            # Check extension.js for suspicious code
            if [ -f "$ext/extension.js" ]; then
                if grep -qE "GLib\.spawn|Gio\.Subprocess|eval\(|child_process" "$ext/extension.js" 2>/dev/null; then
                    if grep -qE "bash|sh |python|curl|wget|nc " "$ext/extension.js" 2>/dev/null; then
                        echo -e "${red}    ⚠ Suspicious extension: $ext_name${reset}"
                        ((DM_FINDINGS++))
                    fi
                fi
            fi
        done
    fi
    
    # Check user Cinnamon configurations
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user=$(basename "$home")
        local cinnamon_dir="$home/.local/share/cinnamon"
        
        if [ -d "$cinnamon_dir/extensions" ]; then
            local user_exts=$(ls "$cinnamon_dir/extensions" 2>/dev/null)
            if [ -n "$user_exts" ]; then
                echo -e "${cyan}User $user has Cinnamon extensions:${reset}"
                for ext in $cinnamon_dir/extensions/*; do
                    [ ! -d "$ext" ] && continue
                    echo "    • $(basename "$ext")"
                    
                    # Check for suspicious code
                    if [ -f "$ext/extension.js" ]; then
                        if grep -qE "spawn|exec|eval\(" "$ext/extension.js" 2>/dev/null; then
                            echo -e "${yellow}      Contains spawn/exec calls${reset}"
                        fi
                    fi
                done
            fi
        fi
        
        # Check Cinnamon applets
        if [ -d "$cinnamon_dir/applets" ]; then
            for applet in "$cinnamon_dir/applets"/*; do
                [ ! -d "$applet" ] && continue
                if [ -f "$applet/applet.js" ]; then
                    if grep -qE "GLib\.spawn|Gio\.Subprocess" "$applet/applet.js" 2>/dev/null; then
                        echo -e "${yellow}⚠ User applet with spawn: $(basename "$applet")${reset}"
                    fi
                fi
            done
        fi
    done
    echo ""
    
    ############################################################################
    # PHASE III: Mint Session File Tampering
    # Why setters use it: Session files control what runs at login
    # Why teams miss it: .desktop session files rarely manually checked
    ############################################################################
    echo -e "${yellow}${bold}[HIGH] Checking Mint Session Files${reset}"
    
    # Check cinnamon session files
    for session in /usr/share/xsessions/cinnamon*.desktop /usr/share/xsessions/mint*.desktop; do
        [ ! -f "$session" ] && continue
        
        local exec=$(grep "^Exec=" "$session" 2>/dev/null | cut -d= -f2-)
        local tryexec=$(grep "^TryExec=" "$session" 2>/dev/null | cut -d= -f2-)
        
        # Check if Exec has been modified to add wrapper
        if echo "$exec" | grep -qE "bash.*-c|wrapper|\.sh"; then
            echo -e "${yellow}⚠ Modified session Exec: $(basename "$session")${reset}"
            echo "    $exec"
        fi
        
        # Check TryExec points to actual binary
        if [ -n "$tryexec" ] && [ ! -x "$tryexec" ]; then
            echo -e "${red}⚠ TryExec binary missing: $tryexec${reset}"
            ((DM_FINDINGS++))
        fi
    done
    
    # Check for session wrapper scripts
    if [ -d /etc/X11/Xsession.d ]; then
        echo -e "${cyan}X session scripts:${reset}"
        for script in /etc/X11/Xsession.d/*; do
            [ ! -f "$script" ] && continue
            
            # Check for suspicious patterns
            if grep -qE "curl|wget|nc |netcat|python.*-c|base64" "$script" 2>/dev/null; then
                echo -e "${red}⚠ Suspicious Xsession script: $(basename "$script")${reset}"
                ((DM_FINDINGS++))
            fi
        done
    fi
    echo ""
    
    ############################################################################
    # PHASE III: XDG Autostart Masquerading as Mint Apps
    # Why setters use it: Fake "mint" named autostart entries trust
    # Why teams miss it: Entries named like legit Mint apps
    ############################################################################
    echo -e "${cyan}${bold}[MEDIUM] Checking for Fake Mint Autostart Entries${reset}"
    
    # Check system autostart
    if [ -d /etc/xdg/autostart ]; then
        for entry in /etc/xdg/autostart/mint*.desktop /etc/xdg/autostart/cinnamon*.desktop; do
            [ ! -f "$entry" ] && continue
            
            local exec=$(grep "^Exec=" "$entry" 2>/dev/null | cut -d= -f2-)
            local name=$(grep "^Name=" "$entry" 2>/dev/null | cut -d= -f2-)
            
            # Check if exec is suspicious
            if echo "$exec" | grep -qE "bash.*-c|python.*-c|perl.*-e|sh .*-c"; then
                echo -e "${yellow}⚠ Script-based Mint autostart: $name${reset}"
                echo "    $exec"
            fi
            
            # Check if NoDisplay=true (hidden from GUI)
            if grep -q "^NoDisplay=true" "$entry" 2>/dev/null; then
                echo -e "${cyan}Hidden autostart: $(basename "$entry")${reset}"
            fi
        done
    fi
    
    # Check user autostart for masquerading entries
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local autostart="$home/.config/autostart"
        
        if [ -d "$autostart" ]; then
            for entry in "$autostart"/*mint*.desktop "$autostart"/*cinnamon*.desktop "$autostart"/*Mint*.desktop; do
                [ ! -f "$entry" ] && continue
                echo -e "${yellow}⚠ User has Mint-named autostart: $(basename "$entry")${reset}"
                local exec=$(grep "^Exec=" "$entry" 2>/dev/null | cut -d= -f2-)
                echo "    Exec: $exec"
            done
        fi
    done
    echo ""

else
    echo -e "${cyan}Not running on Linux Mint - skipping Mint-specific checks${reset}"
fi

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Display Manager Security Findings: $DM_FINDINGS${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""
