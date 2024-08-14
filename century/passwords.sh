#!/bin/bash
source common.sh

# Get the original user who ran the script and assign it to primary_user
primary_user="$SUDO_USER"

# If $SUDO_USER is not set, fall back to the current user
if [ -z "$primary_user" ]; then
    primary_user="$(whoami)"
fi

# Ensure the user has provided a primary user
if [ -z "$primary_user" ]; then
    echo "Error: Unable to determine the current user. (passwords.sh)"
    exit 1
fi
# Initialze colours and reset
green="\e[92m"
red="\e[91m"
blue="\e[94m"
white="\e[37m"
reset="\e[0m"
password="Old\$cona1"

# Change the password for other users with UID >= 1000 (excluding the primary user)
if awk -F":" -v primary="$primary_user" -v password="$password" '$3 >= 1000 && $1 != primary {print $1 ":" password}' /etc/passwd | sudo chpasswd; then
    echo -e "${green}Passwords changed successfully${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/users.txt
else
    echo "${red}Error: Failed to change passwords${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/users.txt
    exit 1
fi

read -rp "Would you like to lock root account? (y/n): " lock_root
if [ "$lock_root" == 'y' ]; then
    if sudo passwd -l root; then
        echo -e "${green}Root account locked${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/users.txt
    else
        echo "${red}Error: Failed to lock root account${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/users.txt
        exit 1
    fi
fi

echo "Password change complete. Password for users with UID >= 1000 (excluding $primary_user) set to $password"
line_number=7
new_content="0"
file="status.txt"

# echo "Before:"
# cat "$file"
# echo ""
sed -i "${line_number}s/.*/$new_content/" "$file"
# echo ""
# echo "After:"
# cat "$file"

exit 0
