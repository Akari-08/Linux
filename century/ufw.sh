#!/bin/bash

# ! modular layout
# 1 - backup
# 2 - install/reinstall/purge --> disable/enable
# 3 - add/remove things (ports,ip addresses, settings, logging) -- based off of critical services
# 4 - status



# TODO dont do it if you dont need it
# TODO add "SUCCESSFUL" "FAILED" "DONE SUCCESFULLY" AND "NOT TRIED" and its based off of results not attempts

# enable/disable service

####################################################################################################

set -uo pipefail
trap 's=$?; echo "$0: Error on line "$LINENO": $BASH_COMMAND"; exit $s' ERR
IFS=$'\n\t'

green="\e[92m"
red="\e[91m"
blue="\e[94m"
white="\e[37m"
reset="\e[0m"

####################################################################################################

# Function to display error messages
error() {
    echo "Error: $1" >&2
    exit 1
}

####################################################################################################

# Function to display colored text
color_echo() {
    local color="$1"
    shift
    echo -e "${color}$@${reset}"
}

####################################################################################################

separator() {
    echo
    color_echo "$blue" "##############################################"
    echo
}

####################################################################################################

if command -v ufw &> /dev/null; then
    read -rp "Would you like to reinstall UFW? (y/n):" reinstall
    if [ "$reinstall" == "y" ]; then
        color_echo "$blue" "Updating..."
        sudo apt update
        color_echo "$blue" "Purging UFW..."
        sudo apt purge -y ufw
        color_echo "$blue" "Reinstalling UFW..."
        if sudo apt install -y ufw
        then
            color_echo "$green" "Successfully reinstalled UFW" | tee -a ~/Linux/century/logging/apps.txt
        else
            color_echo "$red" "Failed to reinstall UFW" | tee -a ~/Linux/century/logging/apps.txt
        fi
    fi
fi

if ! command -v ufw &> /dev/null; then
    # Update package list
    echo -e "${blue}Updating package list...${reset}"
    sudo apt update || error "Failed to update package list."
    
    # Install Nmap
    echo -e "${blue}Installing UFW...${reset}"
    sudo apt install -y ufw || error "Failed to install UFW."
fi

separator

# Disable firewall (optional)
sudo ufw disable

# Enable firewall
sudo ufw enable

separator

# Deny incoming traffic by default
sudo ufw default deny incoming

# Allow outgoing traffic by default
sudo ufw default allow outgoing

separator

# Display basic firewall status
echo "Basic firewall status:"
sudo ufw status

echo

# Add verbose for more detailed information
echo "Firewall status with verbose:"
sudo ufw status verbose

separator

# # Allow specific port or service (e.g., for a web server)
# echo "Openssh : 22/tcp"
# echo "ftp : 20,21,990/tcp"
# echo "vsftpd : 40000:50000/tcp (default range)"
# echo "HTTP : 80/tcp"
# echo "HTTPS : 443/tcp"
# echo ""

while read -rp "Enter the port number to ALLOW a custom service: (CTRL+d to quit)" custom_port; do
    if [[ "$custom_port" =~ ^[0-9]+$ ]]; then
        if sudo ufw allow "$custom_port"/tcp  # Uncomment and modify as needed
        then
            color_echo "$green" "Allowed port $custom_port" | tee -a ~/Linux/century/logging/logging.txt
        else
            color_echo "$red" "Failed to allow port $custom_port" | tee -a ~/Linux/century/logging/logging.txt
        fi
    else
        echo "Invalid port number. Please enter a valid port number."
    fi
done
echo
while read -rp "Enter the port number to DENY a custom service: (CTRL+d to quit)" custom_port; do
    if [[ "$custom_port" =~ ^[0-9]+$ ]]; then
        if sudo ufw deny "$custom_port"/tcp  # Uncomment and modify as needed
        then
            color_echo "$green" "Denied port $custom_port" | tee -a ~/Linux/century/logging/logging.txt
        else
            color_echo "$red" "Failed to deny port $custom_port" | tee -a ~/Linux/century/logging/logging.txt
        fi
    else
        echo "Invalid port number. Please enter a valid port number."
    fi
done
echo

# Prompt for removing ports from ufw
# while true; do
#     echo ""
#     read -rp "Do you want to remove any ports from ufw? (y/n):" remove_ports
#     if [[ $remove_ports == "y" ]]; then
#         while read -rp "Enter the port number to remove: (CTRL+d to quit)" remove_port; do
#             sudo ufw deny "$remove_port"/tcp  # Uncomment and modify as needed
#         done
#         elif [[ $remove_ports == "n" ]]; then
#         break
#     fi
# done

# Allow specific IP address or range (e.g., for trusted connections)
# read -rp "Enter the trusted IP address (e.g., 192.168.1.1): " trusted_ip
# sudo ufw allow from "$trusted_ip"
# color_echo "Trusted IP address: " trusted_ip | tee -a ~/Linux/century/logging/logging.txt

separator

# Enable logging of dropped packets (optional)
read -rp "Do you want to enable logging of dropped packets? (y/n): " enable_logging
if [ "$enable_logging" == "y" ]; then
    
    if sudo ufw logging on
    then
        color_echo "$green" "Enable logging of dropped packets" | tee -a ~/Linux/century/logging/logging.txt
    else
        color_echo "$red" "Failed to enable logging of dropped packets" | tee -a ~/Linux/century/logging/logging.txt
    fi
    echo
    if sudo ufw logging HIGH
    then
        color_echo "$green" "Changed UFW logging to HIGH" | tee -a ~/Linux/century/logging/logging.txt
    else
        color_echo "$red" "Failed to enable change UFW logging to HIGH" | tee -a ~/Linux/century/logging/logging.txt
    fi
fi

# Reload firewall rules for changes to take effect
sudo ufw reload

separator

# Display updated firewall status
echo "Updated firewall status:"
sudo ufw status verbose

# Backup current configuration
sudo cp /etc/ufw/user.rules ~/Linux/century/copies/user.rules.bak


read -rp "Would you like to edit the /etc/ufw/sysctl.conf? (y/n): " edit_ufw_sysctl
if [ "$edit_ufw_sysctl" == "y" ]; then
    sudo nano /etc/ufw/sysctl.conf
fi

# Notify users of changes
color_echo "$green" "Firewall configuration has been updated."


