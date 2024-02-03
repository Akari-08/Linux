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
    echo "Error: Unable to determine the current user."
    exit 1
fi

password="Old\$cona1"

# Change the password for other users with UID >= 1000 (excluding the primary user)
awk -F":" -v primary="$primary_user" -v password="$password" '$3 >= 1000 && $1 != primary {print $1 ":" password}' /etc/passwd | sudo chpasswd

read -rp "Would you like to lock root account? (y/n): " lock_root
if [ "$lock_root" == 'y' ]; then
    sudo passwd -l root
fi

echo "Password change complete. Password for users with UID >= 1000 (excluding $primary_user) set to $password"

