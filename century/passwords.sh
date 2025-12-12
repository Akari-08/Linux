#!/bin/bash
source common.sh

# Initialize colors
green="\e[92m"
red="\e[91m"
blue="\e[94m"
white="\e[37m"
reset="\e[0m"

# Default password for other users
password='Old$cona1'   # Keep literal $ with single quotes

############################################################################################################
# Ensure script is run as root
if [[ $EUID -ne 0 ]]; then
    echo -e "${red}This script must be run as root. Exiting.${reset}"
    exit 1
fi

############################################################################################################
# Detect primary user
primary_user=$(logname 2>/dev/null || echo "$SUDO_USER" || whoami)

echo -e "${blue}Detected primary user: $primary_user${reset}"
read -rp "Is this correct? [y/n]: " confirm_user
if [[ ! "$confirm_user" =~ ^[Yy]$ ]]; then
    read -rp "Enter the correct primary user: " primary_user
fi

if [ -z "$primary_user" ] || [ "$primary_user" == "root" ]; then
    echo -e "${red}Error: Invalid primary user.${reset}"
    exit 1
fi

echo -e "${blue}Password to be set for all other users: $password${reset}"

############################################################################################################
# Get all valid users (UID >= 1000, not primary, not nobody, real login shell)
users_to_change=$(awk -F: -v primary="$primary_user" '
{
    uid=$3
    shell=$7
    user=$1
    if (uid >= 1000 && user != primary && user != "nobody" && shell !~ /(nologin|false)$/) {
        print user
    }
}' /etc/passwd)

if [[ -z "$users_to_change" ]]; then
    echo -e "${red}No users found to modify. Exiting.${reset}"
    exit 0
fi

echo -e "${blue}Users to modify:${reset}"
echo "$users_to_change"
echo ""

############################################################################################################
# Change password safely for each user
for user in $users_to_change; do
    echo -e "${blue}Changing password for: $user...${reset}"

    # Escape $ for safe shell use inside chpasswd
    safe_pass="${password//$/\$}"

    logging_command "echo '$user:$safe_pass' | chpasswd" \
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
echo -e "${green}Password change process complete.${reset}"
echo -e "${green}All users with UID >= 1000 (excluding $primary_user) now have the password: $safe_pass${reset}"

status_success 7
exit 0
