#!/bin/bash
################################################################################
# Century Scripts - Display Manager Hardening
# Supports GDM3, LightDM, and Slick-Greeter (Linux Mint)
################################################################################

source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
yellow="\e[93m"
cyan="\e[96m"
white="\e[37m"
dim="\e[2m"
reset="\e[0m"

# Ensure running as root
if [[ $EUID -ne 0 ]]; then
    echo -e "${red}This script must be run as root.${reset}"
    exit 1
fi

################################################################################
# Detect Linux Mint environment
################################################################################
IS_MINT=false
MINT_VERSION=""
if [ -f /etc/linuxmint/info ]; then
    IS_MINT=true
    MINT_VERSION=$(grep "^RELEASE=" /etc/linuxmint/info 2>/dev/null | cut -d= -f2)
fi

################################################################################
# Auto-detect display manager if possible
################################################################################
detect_dm() {
    if [ -f /etc/X11/default-display-manager ]; then
        local default_dm=$(cat /etc/X11/default-display-manager)
        if echo "$default_dm" | grep -q "gdm"; then
            echo "gdm3"
        elif echo "$default_dm" | grep -q "lightdm"; then
            echo "lightdm"
        fi
    fi
}

DETECTED_DM=$(detect_dm)

# Ask which DM to harden
echo -e "${blue}Which display manager do you want to harden?${reset}"
echo "1) gdm3 (GNOME Display Manager)"
echo "2) lightdm (Light Display Manager)"
if [ "$IS_MINT" = "true" ]; then
    echo "3) lightdm with slick-greeter (Linux Mint default)"
fi

if [ -n "$DETECTED_DM" ]; then
    echo -e "${dim}Detected: $DETECTED_DM${reset}"
fi

if [ "$IS_MINT" = "true" ]; then
    read -rp "Enter 1, 2, or 3 [default: 3]: " dm_choice
    dm_choice=${dm_choice:-3}
else
    read -rp "Enter 1 or 2: " dm_choice
fi

case "$dm_choice" in
    1)
        DM="gdm3"
        GREETER=""
        ;;
    2)
        DM="lightdm"
        GREETER=""
        ;;
    3)
        if [ "$IS_MINT" = "true" ]; then
            DM="lightdm"
            GREETER="slick-greeter"
        else
            echo -e "${red}Invalid choice. Exiting.${reset}"
            exit 1
        fi
        ;;
    *)
        echo -e "${red}Invalid choice. Exiting.${reset}"
        exit 1
        ;;
esac

echo -e "${blue}Hardening $DM${GREETER:+ with $GREETER}...${reset}"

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
    LIGHTDM_CONF_D="/etc/lightdm/lightdm.conf.d"
    sudo mkdir -p /etc/lightdm
    
    # Check if config exists, preserve existing settings
    if [ -f "$LIGHTDM_CONF" ]; then
        # Backup existing config
        backup_file "$LIGHTDM_CONF"
        
        # Remove existing autologin and guest settings
        sudo sed -i '/^autologin-user=/d' "$LIGHTDM_CONF"
        sudo sed -i '/^greeter-hide-users=/d' "$LIGHTDM_CONF"
        sudo sed -i '/^greeter-show-manual-login=/d' "$LIGHTDM_CONF"
        sudo sed -i '/^allow-guest=/d' "$LIGHTDM_CONF"
        
        # Add secure settings under [Seat:*] if it exists, else add section
        if grep -q "^\[Seat:\*\]" "$LIGHTDM_CONF"; then
            sudo sed -i '/^\[Seat:\*\]/a autologin-user=' "$LIGHTDM_CONF"
            sudo sed -i '/^\[Seat:\*\]/a greeter-hide-users=true' "$LIGHTDM_CONF"
            sudo sed -i '/^\[Seat:\*\]/a greeter-show-manual-login=true' "$LIGHTDM_CONF"
            sudo sed -i '/^\[Seat:\*\]/a allow-guest=false' "$LIGHTDM_CONF"
        else
            echo "" | sudo tee -a "$LIGHTDM_CONF"
            echo "[Seat:*]" | sudo tee -a "$LIGHTDM_CONF"
            echo "autologin-user=" | sudo tee -a "$LIGHTDM_CONF"
            echo "greeter-hide-users=true" | sudo tee -a "$LIGHTDM_CONF"
            echo "greeter-show-manual-login=true" | sudo tee -a "$LIGHTDM_CONF"
            echo "allow-guest=false" | sudo tee -a "$LIGHTDM_CONF"
        fi
    else
        # Create new config
        echo "[Seat:*]" | sudo tee "$LIGHTDM_CONF"
        echo "autologin-user=" | sudo tee -a "$LIGHTDM_CONF"
        echo "greeter-hide-users=true" | sudo tee -a "$LIGHTDM_CONF"
        echo "greeter-show-manual-login=true" | sudo tee -a "$LIGHTDM_CONF"
        echo "allow-guest=false" | sudo tee -a "$LIGHTDM_CONF"
    fi
    
    # Also check conf.d for Mint's autologin settings
    if [ -d "$LIGHTDM_CONF_D" ]; then
        for conf in "$LIGHTDM_CONF_D"/*.conf; do
            [ ! -f "$conf" ] && continue
            
            if grep -q "^autologin-user=" "$conf" 2>/dev/null; then
                echo -e "${yellow}Found autologin setting in $conf${reset}"
                local autologin_user=$(grep "^autologin-user=" "$conf" | cut -d= -f2)
                if [ -n "$autologin_user" ]; then
                    echo -e "${yellow}Disabling autologin for: $autologin_user${reset}"
                    backup_file "$conf"
                    sudo sed -i 's/^autologin-user=.*/autologin-user=/' "$conf"
                fi
            fi
        done
    fi
    
    echo -e "${green}✓ LightDM secure settings applied${reset}"
fi

# 2. Disable guest login
echo -e "${blue}Disabling guest login...${reset}"
if [ "$DM" == "gdm3" ]; then
    sudo mkdir -p /etc/dconf/db/gdm.d
    echo "[org/gnome/login-screen]" | sudo tee /etc/dconf/db/gdm.d/00-disable-guest
    echo "disable-guest=true" | sudo tee -a /etc/dconf/db/gdm.d/00-disable-guest
    sudo dconf update
elif [ "$DM" == "lightdm" ]; then
    # Already handled above, but ensure it's set
    if ! grep -q "^allow-guest=false" /etc/lightdm/lightdm.conf 2>/dev/null; then
        echo "allow-guest=false" | sudo tee -a /etc/lightdm/lightdm.conf
    fi
    echo -e "${green}✓ Guest login disabled${reset}"
fi

# 3. Slick-Greeter specific hardening (Linux Mint)
if [ "$GREETER" == "slick-greeter" ]; then
    echo -e "${blue}Hardening slick-greeter (Linux Mint)...${reset}"
    
    SLICK_CONF="/etc/lightdm/slick-greeter.conf"
    
    # Create or update slick-greeter config
    if [ -f "$SLICK_CONF" ]; then
        backup_file "$SLICK_CONF"
    fi
    
    # Ensure secure slick-greeter settings
    sudo mkdir -p /etc/lightdm
    
    # Check if [Greeter] section exists
    if [ -f "$SLICK_CONF" ] && grep -q "^\[Greeter\]" "$SLICK_CONF"; then
        # Update existing settings
        sudo sed -i '/^enable-hidpi=/d' "$SLICK_CONF"
        sudo sed -i '/^draw-user-backgrounds=/d' "$SLICK_CONF"
    else
        # Create new config
        echo "[Greeter]" | sudo tee "$SLICK_CONF" > /dev/null
    fi
    
    # Slick-greeter inherits most settings from lightdm.conf
    # Additional slick-greeter specific security options:
    # - Don't show user backgrounds (privacy)
    if ! grep -q "^draw-user-backgrounds=" "$SLICK_CONF" 2>/dev/null; then
        echo "draw-user-backgrounds=false" | sudo tee -a "$SLICK_CONF" > /dev/null
    fi
    
    # Set secure permissions
    sudo chmod 644 "$SLICK_CONF"
    sudo chown root:root "$SLICK_CONF"
    
    echo -e "${green}✓ Slick-greeter hardening applied${reset}"
fi

# 4. Lock down TTYs
echo -e "${blue}Locking down virtual consoles...${reset}"
for tty in {1..6}; do
    sudo chmod 600 /dev/tty$tty 2>/dev/null || true
done

# 5. Disable remote root login (if DM allows)
echo -e "${blue}Disabling root login at display manager...${reset}"
if [ "$DM" == "gdm3" ]; then
    sudo sed -i '/#AllowRoot/d' /etc/gdm3/custom.conf || true
    if ! grep -q "^\[security\]" /etc/gdm3/custom.conf 2>/dev/null; then
        echo "[security]" | sudo tee -a /etc/gdm3/custom.conf
    fi
    if ! grep -q "^AllowRoot=" /etc/gdm3/custom.conf 2>/dev/null; then
        echo "AllowRoot=false" | sudo tee -a /etc/gdm3/custom.conf
    fi
elif [ "$DM" == "lightdm" ]; then
    # LightDM doesn't allow root login by default with standard PAM
    # greeter-show-manual-login allows typing username (more secure than list)
    echo -e "${green}✓ Root login restricted by PAM configuration${reset}"
fi

# 6. Set secure permissions
echo -e "${blue}Setting secure permissions for config files...${reset}"
if [ "$DM" == "gdm3" ]; then
    if [ -f /etc/gdm3/custom.conf ]; then
        sudo chmod 644 /etc/gdm3/custom.conf
        sudo chown root:root /etc/gdm3/custom.conf
    fi
elif [ "$DM" == "lightdm" ]; then
    if [ -f /etc/lightdm/lightdm.conf ]; then
        sudo chmod 644 /etc/lightdm/lightdm.conf
        sudo chown root:root /etc/lightdm/lightdm.conf
    fi
    
    # Secure conf.d directory
    if [ -d /etc/lightdm/lightdm.conf.d ]; then
        sudo chmod 755 /etc/lightdm/lightdm.conf.d
        sudo find /etc/lightdm/lightdm.conf.d -type f -exec chmod 644 {} \;
        sudo find /etc/lightdm/lightdm.conf.d -type f -exec chown root:root {} \;
    fi
fi

echo -e "${green}✓ Secure permissions set${reset}"

# 7. Optionally restart the service
read -rp "Do you want to restart $DM now to apply changes? [y/n]: " restart_choice
if [[ "$restart_choice" =~ ^[Yy]$ ]]; then
    echo -e "${blue}Restarting $DM...${reset}"
    sudo systemctl restart "$DM"
    echo -e "${green}$DM restarted successfully.${reset}"
else
    echo -e "${green}Remember to restart $DM later to apply changes.${reset}"
fi

echo -e "${green}$DM hardening complete.${reset}"
