#!/bin/bash

# ! modular layout
# 1 - backup
# 2 - install/reinstall --> disable/enable
# 3 - add/remove things (ports,ip addresses, settings, logging) -- based off of critical services
# 4 - status

# enable/disable service

set -euo pipefail
IFS=$'\n\t'

# Function to display error messages
error() {
    echo "Error: $1" >&2
    exit 1
}

if command -v ufw &> /dev/null; then
    read -rp "Would you like to reinstall UFW? (y/n):" reinstall
    if [ "$reinstall" == "y" ]; then
        sudo apt update
        sudo apt purge -y ufw
        sudo apt install -y ufw && echo "Successfully reinstalled UFW" >> /home/"$SUDO_USER"/Linux/century/logging/apps.txt
    fi
fi

if ! command -v ufw &> /dev/null; then
    # Update package list
    echo "Updating package list..."
    sudo apt update || error "Failed to update package list."
    
    # Install Nmap
    echo "Installing UFW..."
    sudo apt install -y ufw || error "Failed to install UFW."
fi

separator

# Disable firewall (optional)
sudo ufw disable

# Enable firewall
sudo ufw enable

separator

# Display basic firewall status
echo "Basic firewall status:"
sudo ufw status

# Add verbose for more detailed information
echo "Firewall status with verbose output:"
sudo ufw status verbose

separator

# Deny incoming traffic by default
sudo ufw default deny incoming

# Allow outgoing traffic by default
sudo ufw default allow outgoing

separator

# # Allow specific port or service (e.g., for a web server)
# echo "Openssh : 22/tcp"
# echo "ftp : 20,21,990/tcp"
# echo "vsftpd : 40000:50000/tcp (default range)"
# echo "HTTP : 80/tcp"
# echo "HTTPS : 443/tcp"
# echo ""

while read -rp "Enter the port number for a custom service: (CTRL+d to quit)" custom_port; do
    sudo ufw allow "$custom_port"/tcp  # Uncomment and modify as needed
done

# Prompt for removing ports from ufw
while true; do
    echo ""
    read -rp "Do you want to remove any ports from ufw? (y/n):" remove_ports
    if [[ $remove_ports == "y" ]]; then
        while read -rp "Enter the port number to remove: (CTRL+d to quit)" remove_port; do
            sudo ufw deny "$remove_port"/tcp  # Uncomment and modify as needed
        done
        elif [[ $remove_ports == "n" ]]; then
        break
    fi
done

# Allow specific IP address or range (e.g., for trusted connections)
read -rp "Enter the trusted IP address (e.g., 192.168.1.1): " trusted_ip
sudo ufw allow from "$trusted_ip"

# Enable logging of dropped packets (optional)
read -rp "Do you want to enable logging of dropped packets? (y/n): " enable_logging
if [ "$enable_logging" == "y" ]; then
    sudo ufw logging on
    sudo ufw logging HIGH
fi

# Reload firewall rules for changes to take effect
sudo ufw reload

separator

# Display updated firewall status
echo "Updated firewall status:"
sudo ufw status verbose

# Backup current configuration
sudo cp /etc/ufw/user.rules "$primary_directory"/century/copies/user.rules.bak


read -rp "Would you like to edit the /etc/ufw/sysctl.conf? (y/n): " edit_ufw_sysctl
if [ "$edit_ufw_sysctl" == "y" ]; then
    sudo nano /etc/ufw/sysctl.conf
fi

# Notify users of changes
echo "Firewall configuration has been updated."


