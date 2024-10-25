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

status_success 6

exit 0


