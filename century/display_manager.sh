#!/bin/bash
source common.sh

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
