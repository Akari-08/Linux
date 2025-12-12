#!/bin/bash
source common.sh

# Initialize colors
green="\e[92m"
red="\e[91m"
blue="\e[94m"
white="\e[37m"
reset="\e[0m"

# Default password for other users
password="Old\$cona1"

############################################################################################################
# Ensure script is run as root
if [[ $EUID -ne 0 ]]; then
    echo -e "${red}This script must be run as root. Exiting.${reset}"
    exit 1
fi

############################################################################################################
# Detect the primary user
primary_user=$(logname 2>/dev/null || echo "$SUDO_USER" || whoami)
echo -e "${blue}Detected primary user: $primary_user${reset}"
read -rp "Is this correct? [y/n]: " confirm_user
if [[ ! "$confirm_user" =~ ^[Yy]$ ]]; then
    read -rp "Enter the correct primary user: " primary_user
fi

# Validate primary user
if [ -z "$primary_user" ] || [ "$primary_user" == "root" ]; then
    echo -e "${red}Error: Invalid primary user.${reset}"
    exit 1
fi

echo -e "${blue}Password to be set for other users: $password${reset}"

############################################################################################################
# Get list of users to change (UID >= 1000, not primary, not nobody, with login shells)
users_to_change=$(awk -F: -v primary="$primary_user" '($3 >= 1000) && ($1 != primary) && ($1 != "nobody") {print $1}' /etc/passwd)

# Filter out locked accounts (password field starting with ! or *)
users_to_change=$(getent shadow | awk -F: -v users="$users_to_change" '
BEGIN {
    split(users, arr)
    for (i in arr) allowed[arr[i]]=1
}
{
    user=$1
    passwd=$2
    if ((user in allowed) && (passwd !~ /^[!*]/)) print user
}')

############################################################################################################
# Change password for each user individually
for user in $users_to_change; do
    echo -e "${blue}Changing password for user: $user...${reset}"
    logging_command "echo '$user:$password' | chpasswd" \
        "Password changed successfully for $user" \
        "Failed to change password for $user" \
        "users"
done

############################################################################################################
# Optionally lock root account
read -rp "Would you like to lock the root account? [y/n]: " lock_root
if [[ "$lock_root" =~ ^[Yy]$ ]]; then
    logging_command "passwd -l root" \
        "Root account locked" \
        "Error: Failed to lock root account" \
        "users"
fi

############################################################################################################
# Final messages
echo -e "${green}Password change complete.${reset}"
echo -e "${green}Password for all users with UID >= 1000 (excluding $primary_user) has been set to $password${reset}"

status_success 7
exit 0
