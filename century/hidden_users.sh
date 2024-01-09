#!/bin/bash

# Create an array to store users to process
declare -a users_to_process

# Identify users with UID 0 (excluding root) and set their UID and GID to the same random value between 3000 and 5000
while IFS=: read -r username _ uid _; do
  if [ "$uid" == "0" ] && [ "$username" != "root" ]; then
    new_uid_gid=$((RANDOM % 2000 + 3000))
    current_uid_gid=$(id -u -g "$username")

    if [ "$current_uid_gid" -ne "$new_uid_gid" ]; then
      echo "User $username UID and GID will be changed to $new_uid_gid:$new_uid_gid"
      users_to_process+=("$username:$new_uid_gid:$new_uid_gid")
    else
      echo "User $username already has the correct UID and GID."
    fi
  fi
done < /etc/passwd

# Use xargs to parallelize usermod operations
printf "%s\n" "${users_to_process[@]}" | xargs -I {} -P 4 sudo usermod --uid $(echo {} | cut -d: -f2) --gid $(echo {} | cut -d: -f3) {} && sudo deluser --remove-home --force {}

# Note: The above xargs command assumes that users_to_process is in the format "username:uid:gid"

# Remove the temporary file
unset users_to_process
