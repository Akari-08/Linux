#!/bin/bash

# Prompt the user to paste the list of authenticated sudoers
echo "Paste the list of authenticated sudoers (one user per line), then press Ctrl+D:"
IFS=$'\n' read -d '' -a sudoers_users

# Prompt the user to paste the list of normal users
echo "Paste the list of normal users (one user per line), then press Ctrl+D:"
IFS=$'\n' read -d '' -a normal_users

# Function to check and remove users
check_and_remove_users() {
  local users=("$@")
  for user in "${users[@]}"; do
    if [ -n "$user" ]; then
      existing_users=($(cut -d: -f1 /etc/passwd))

      if [[ ! " ${existing_users[@]} " =~ " ${user} " ]]; then
        read -rp "User $user is not in the authenticated list. Do you want to remove this user? (yes/no): " remove_user_response

        if [ "$remove_user_response" = "yes" ]; then
          sudo deluser "$user"
          echo "User $user removed."
        else
          echo "User $user was not removed."
        fi
      fi
    fi
  done
}

# Check and remove sudoers users
check_and_remove_users "${sudoers_users[@]}"

# Check and remove normal users
check_and_remove_users "${normal_users[@]}"
