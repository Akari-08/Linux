#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

primary_user="$SUDO_USER"

####################################################################################################

function list_sudoers { # separator
    echo " "
    echo "##############################################"
    echo " "
    
    
    sudo awk -F: '$1 == "sudo" {print}' /etc/group
    
    # separator
    echo " "
    echo "##############################################"
    echo " "
}

####################################################################################################

manage_sudoers() {
    local file="$1"
    
    # Check if the file exists
    if [[ ! -f "$file" ]]; then
        echo "File not found: $file"
        return 1
    fi
    
    # Read usernames from the file into an array
    mapfile -t users < "$file"
    
    # Loop through the usernames and manage groups
    for user in "${users[@]}"; do
        # Check if the user exists
        if id "$user" &>/dev/null; then
            # Add user to sudo group if not already in it
            if ! groups "$user" | grep -q '\bsudo\b'; then
                echo "Adding $user to sudo group."
                logging_command "sudo usermod -aG sudo $user" "Adding $user to sudo group." "Error adding $user to sudo group." "logging"
                
            fi
        else
            echo "User not found: $user"
        fi
    done
    
    for group in sudo; do
        # Get list of users in the group
        current_users=$(getent group "$group" | cut -d: -f4 | tr ',' ' ')
        
        for current_user in $current_users; do
            if ! [[ " ${users[*]} " =~ " $current_user " ]]; then
                echo "Removing $current_user from $group group."
                logging_command "sudo gpasswd -d $current_user $group" "Removing $current_user from $group group." "Error removing $current_user from $group group." "logging"
            fi
        done
    done
}

####################################################################################################

list_sudoers

gedit sudoers_list.txt

manage_sudoers sudoers_list.txt

list_sudoers

echo ""
echo -e "${green}Sudoers update completed${reset}"

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional sudoers hardening from bigBrainStrat (harbian-audit)
echo -e "${blue}Applying additional sudoers hardening from bigBrainStrat...${reset}"

# Check for NOPASSWD entries in sudoers (security risk)
echo -e "${blue}Checking for NOPASSWD entries in sudoers files...${reset}"
nopasswd_entries=$(sudo grep -r "NOPASSWD" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#")
if [ -n "$nopasswd_entries" ]; then
    echo -e "${red}WARNING: Found NOPASSWD entries (security risk):${reset}"
    echo "$nopasswd_entries"
    echo "$nopasswd_entries" > /home/$SUDO_USER/Linux/century/logging/sudoers_nopasswd.txt
    echo -e "${blue}List saved to logging/sudoers_nopasswd.txt${reset}"
    echo -e "${red}Consider removing NOPASSWD entries for better security${reset}"
    
    read -p "Do you want to review sudoers file to fix this? [y/n]: " review_sudoers
    if [[ "$review_sudoers" =~ ^[Yy]$ ]]; then
        sudo visudo
    fi
else
    echo -e "${green}No NOPASSWD entries found${reset}"
fi

# Check for !authenticate entries in sudoers (security risk)
echo -e "${blue}Checking for !authenticate entries in sudoers files...${reset}"
noauth_entries=$(sudo grep -r "!authenticate" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#")
if [ -n "$noauth_entries" ]; then
    echo -e "${red}WARNING: Found !authenticate entries (security risk):${reset}"
    echo "$noauth_entries"
    echo "$noauth_entries" > /home/$SUDO_USER/Linux/century/logging/sudoers_noauth.txt
    echo -e "${blue}List saved to logging/sudoers_noauth.txt${reset}"
    echo -e "${red}Consider removing !authenticate entries for better security${reset}"
else
    echo -e "${green}No !authenticate entries found${reset}"
fi

# Set proper permissions for sudoers files
echo -e "${blue}Setting secure permissions for sudoers files...${reset}"
if [ -f "/etc/sudoers" ]; then
    current_perm=$(stat -c "%a" /etc/sudoers)
    if [ "$current_perm" != "440" ]; then
        logging_command "sudo chmod 440 /etc/sudoers && sudo chown root:root /etc/sudoers" "Set secure permissions for /etc/sudoers" "Error setting permissions for /etc/sudoers" "logging"
    else
        echo -e "${green}/etc/sudoers already has correct permissions${reset}"
    fi
fi

# Set permissions for sudoers.d directory and files
if [ -d "/etc/sudoers.d" ]; then
    echo -e "${blue}Setting permissions for /etc/sudoers.d directory...${reset}"
    sudo chmod 750 /etc/sudoers.d
    sudo chown root:root /etc/sudoers.d
    
    # Set permissions for individual files in sudoers.d
    for file in /etc/sudoers.d/*; do
        if [ -f "$file" ]; then
            sudo chmod 440 "$file"
            sudo chown root:root "$file"
        fi
    done
    echo -e "${green}Permissions set for sudoers.d directory and files${reset}"
fi

# Check for users with direct root privileges (UID 0 but not root)
echo -e "${blue}Checking for non-root users with UID 0...${reset}"
uid_zero_users=$(awk -F: '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)
if [ -n "$uid_zero_users" ]; then
    echo -e "${red}CRITICAL: Found non-root users with UID 0:${reset}"
    echo "$uid_zero_users"
    echo -e "${red}These users have full root privileges!${reset}"
else
    echo -e "${green}No non-root users with UID 0 found${reset}"
fi

# Suggest using sudo timeout (from bigBrainStrat)
echo -e "${blue}Checking sudo timeout configuration...${reset}"
if sudo grep -q "timestamp_timeout" /etc/sudoers /etc/sudoers.d/* 2>/dev/null; then
    echo -e "${green}Sudo timeout is configured${reset}"
else
    echo -e "${blue}Consider adding 'Defaults timestamp_timeout=5' to /etc/sudoers for better security${reset}"
    read -p "Add timeout of 5 minutes to sudoers? [y/n]: " add_timeout
    if [[ "$add_timeout" =~ ^[Yy]$ ]]; then
        echo "Defaults timestamp_timeout=5" | sudo tee -a /etc/sudoers.d/timeout
        sudo chmod 440 /etc/sudoers.d/timeout
        echo -e "${green}Added sudo timeout configuration${reset}"
    fi
fi

echo -e "${green}Sudoers hardening complete${reset}"

status_success 6

exit 0


