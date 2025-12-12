#!/bin/bash

source common.sh
# File paths
system_user_file="/etc/passwd"

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

# Get a list of users from the system with UID >= 1000 excluding "nobody"
system_users=$(awk -F: '$1 != "nobody" && $3 >= 1000 {print $1}' $system_user_file)


####################################################################################################

echo -e "${blue}Reseting permissions...${reset}"

# Read the third line of the status file
status=$(sed -n '3p' $CENTURY_ROOT/status.txt)

# Only proceed if the status is not 0
if [ "$status" -ne 0 ]; then
    echo "Resetting permissions..."
    logging_command "sudo bash permissions.sh" "Permissions set successfully" "Error: Failed to set permissions" "logging"
else
    echo "Skipping permissions reset because status is 0"
fi

# Open the user list file in a text editor
gedit user_list.txt

# Read the updated user list from the file
readarray -t user_list < user_list.txt

echo -e "${blue}Removing immutable from passwd, group, and shadow...${reset}"

# Remove immutable attribute from /etc/passwd, /etc/group, and /etc/shadow
sudo chattr -i "/etc/passwd"
sudo chattr -i "/etc/group"
sudo chattr -i "/etc/shadow"

# Check for users on the system with UID >= 1000 (excluding "nobody") not in the updated user list
for user in $system_users; do
    if ! grep -qw "$user" <<<"${user_list[*]}"; then
        read -rp "User '$user' exists on the system but is not in the updated user list. Do you want to remove it? (y/n): " choice
        case "$choice" in
            y|Y )
                # Kill all processes by the user first
                sudo pkill -9 -u "$user" 2>/dev/null || true
                sudo pkill -u "$user" 2>/dev/null || true

                # Force remove user with all files
                sudo userdel -rf "$user" 2>/dev/null || true

                # Also remove from group if exists as primary group
                sudo groupdel "$user" 2>/dev/null || true
                # sudo rm -r /home/$user   
                echo -e "${green}User '$user' removed.${reset}"
                echo -e "${green}Removed user: '$user'${reset}" >> /home/"$SUDO_USER"/Linux/century/logging/users.txt
                seperator || true
                ;;
            * )
                echo -e "${red}User '$user' not removed.${reset}"
                ;;
        esac
    fi
done

# Check if hidden users should be removed 
number_of_hidden_users=$(awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd | wc -l)
echo -e "Number of hidden users found: ${blue} $number_of_hidden_users ${reset}"
if [ "$number_of_hidden_users" -ne 0 ]; then
    read -rp "Do you want to remove hidden users? (y/n): " hidden
else
    hidden='n'
fi
if [ "$hidden" == 'y' ]; then
    number_of_hidden_users=$(awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd | wc -l)
    all_hidden_users=$(awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)
    
    if [ "$number_of_hidden_users" -gt 0 ]; then
        echo -e "${red}Number of hidden users found: $number_of_hidden_users${reset}"
        echo -e "${red}Hidden users found: $all_hidden_users${reset}"
        sudo bash "hidden_users.sh"
    else
        echo -e "${green}No hidden users found.${reset}"
    fi
fi

# Opening the passwd file
read -rp "Do you want to open the passwd file to vefify? (y/n): " open
if [ "$open" == 'y' ]; then
    sudo nano /etc/passwd
fi

read -rp "Do you want to fix the sudoers? (y/n): " sudoer
if [ "$sudoer" == 'y' ]; then 
    sudo bash sudoers.sh
fi

echo -e "${green}Unauthorized users removed.${reset}"

status_success 5

exit 0


