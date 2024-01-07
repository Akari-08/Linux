#!/bin/bash
source common.sh

# Get the current logged-in user and assign it to primary_user
primary_user=$(whoami)

# Ensure the user has provided a primary user
if [ -z "$primary_user" ]; then
  echo "Error: Unable to determine the current user."
  exit 1
fi

password="Old\$cona1"

# Change the password for other users with UID >= 1000 (excluding the primary user)
awk -F":" -v primary="$primary_user" '$3 >= 1000 && $1 != primary {print $1}' /etc/passwd | while read -r user; do
  echo "$user:$password" | sudo chpasswd
done

echo "Password change complete. Password for users with UID >= 1000 (excluding $primary_user) set to $password"
