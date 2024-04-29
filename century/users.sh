#!/bin/bash

source common.sh
# File paths
user_list_file="user_list.txt"
system_user_file="/etc/passwd"

green="\e[92m"
red="\e[91m"
blue="\e[94m"
white="\e[37m"
reset="\e[0m"

# Get a list of users from the system with UID >= 1000 excluding "nobody"
system_users=$(awk -F: '$1 != "nobody" && $3 >= 1000 {print $1}' $system_user_file)

####################################################################################################

# Function to remove immutable attribute
remove_immutable() {
    file="$1"
    # Check if immutable attribute is set
    if lsattr "$file" | grep -q -- "-i-"; then
        # Remove immutable attribute
        chattr -i "$file"
        echo "${green}Immutable attribute removed from $file${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt 
    else
        echo "No immutable attribute found on $file"
    fi
}

####################################################################################################

# Open the user list file in a text editor
nano "$user_list_file"

# Read the updated user list from the file
readarray -t user_list < "$user_list_file"

# Remove immutable attribute from /etc/passwd, /etc/group, and /etc/shadow
remove_immutable "/etc/passwd"
remove_immutable "/etc/group"
remove_immutable "/etc/shadow"

# Check for users on the system with UID >= 1000 (excluding "nobody") not in the updated user list
for user in $system_users; do
    if ! grep -qw "$user" <<<"${user_list[*]}"; then
        read -rp "User '$user' exists on the system but is not in the updated user list. Do you want to remove it? (y/n): " choice
        case "$choice" in
            y|Y )
                sudo deluser --force "$user"
                sudo delgroup --force "$user"
                # sudo rm -r /home/$user   
                echo -e "${green}User '$user' removed.${reset}"
                echo "${green}Removed user: '$user'${reset}" >> /home/"$SUDO_USER"/Linux/century/logging/users.txt
                seperator 
                ;;
            * )
                echo "${red}User '$user' not removed.${reset}"
                ;;
        esac
    fi
done

# Check if hidden users should be removed 
read -rp "Do you want to remove hidden users? (y/n): " hidden
if [ "$hidden" == 'y' ]; then
    number_of_hidden_users=$(awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd | wc -l)
    all_hidden_users=$(awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)
    
    if [ "$number_of_hidden_users" -gt 0 ]; then
        echo "${red}Number of hidden users found: $number_of_hidden_users${reset}"
        echo "${red}Hidden users found: $all_hidden_users${reset}"
        sudo bash "century/hidden_users.sh"
    else
        echo "${green}No hidden users found.${green}"
    fi
fi

# Opening the passwd file
read -rp "Do you want to open the passwd file to vefify? (y/n): " open
if [ "$open" == 'y' ]; then
    sudo nano /etc/passwd
fi

read -rp "Do you want to change all the passwords? (y/n): " password
if [ "$password" == 'y' ]; then 
    sudo bash passwords.sh
fi

read -rp "Do you want to fix the sudoers? (y/n): " sudoer
if [ "$sudoer" == 'y' ]; then 
    sudo bash sudoers.sh
fi

echo "Unauthorized users removed."
