#!/bin/bash
source common.sh

# Initialze colours and reset
green="\e[92m"
red="\e[91m"
blue="\e[94m"
white="\e[37m"
reset="\e[0m"

password="Old\$cona1"

############################################################################################################

# Get the original user who ran the script
original_user=$(who am i | awk '{print $1}')

# Check if the script is run as root
if [ "$original_user" == 'root' ]; then
    echo "You are running this script as root."
    read -p "Enter the actual user running the script: " primary_user
else
    primary_user="$original_user"
fi

# Ensure the user has provided a valid primary user
if [ -z "$primary_user" ] || [ "$primary_user" == 'root' ]; then
    echo "Error: Invalid primary user. (passwords.sh)"
    exit 1
fi

echo "password is $password"
# Change the password for other users with UID >= 1000 (excluding the primary user)
logging_command "sudo awk -F\":\" -v primary=\"$primary_user\" -v password='$password' '\$3 >= 1000 && \$1 != primary && \$1 != \"nobody\"{print \$1 \":\" password}' /etc/passwd | sudo chpasswd" "Passwords changed successfully" "Error: Failed to change passwords" "users"

read -rp "Would you like to lock root account? (y/n): " lock_root
if [ "$lock_root" == 'y' ]; then
    logging_command "sudo passwd -l root" "Root account locked" "Error: Failed to lock root account" "users"
fi

echo -e "${green}Password change complete. Password for users with UID >= 1000 (excluding $primary_user) set to $password${reset}"

status_success 7

exit 0
