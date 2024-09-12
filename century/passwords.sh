#!/bin/bash
source common.sh

# Get the original user who ran the script and assign it to primary_user
read -p "Enter the primary user: " primary_user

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

password="Old\$cona1longer"

############################################################################################################

echo "password is $password"
# Change the password for other users with UID >= 1000 (excluding the primary user)
logging_command "sudo awk -F\":\" -v primary=\"$primary_user\" -v password=\"$password\" '\$3 >= 1000 && \$1 != primary {print \$1 \":\" password}' /etc/passwd | sudo chpasswd" "Passwords changed successfully" "Error: Failed to change passwords" "users"

read -rp "Would you like to lock root account? (y/n): " lock_root
if [ "$lock_root" == 'y' ]; then
    logging_command "sudo passwd -l root" "Root account locked" "Error: Failed to lock root account" "users"
fi

echo -e "${green}Password change complete. Password for users with UID >= 1000 (excluding $primary_user) set to $password${reset}"

status_success 6

exit 0
