#!/bin/bash

# File paths
user_list_file="user_list.txt"
system_user_file="/etc/passwd"

# Get a list of users from the system with UID >= 1000 excluding "nobody"
system_users=$(awk -F: '$1 != "nobody" && $3 >= 1000 {print $1}' $system_user_file)

# Open the user list file in a text editor
nano "$user_list_file"

# Read the updated user list from the file
readarray -t user_list < "$user_list_file"

# Check for users on the system with UID >= 1000 (excluding "nobody") not in the updated user list
for user in $system_users; do
    if ! grep -qw "$user" <<<"${user_list[*]}"; then
        read -p "User '$user' exists on the system but is not in the updated user list. Do you want to remove it? (y/n): " choice
        case "$choice" in
            y|Y )
                sudo deluser --force "$user"
                sudo delgroup --force "$user"
                # sudo rm -r /home/$user
                echo "User '$user' removed."
                ;;
            * )
                echo "User '$user' not removed."
                ;;
        esac
    fi
done

echo "Unauthorized users removed."
