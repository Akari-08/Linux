#!/bin/bash

# Function to process each user
process_user() {
  local user="$1"
  local new_uid_gid="$2"

  sudo awk -F":" -v user="$user" -v new_uid_gid="$new_uid_gid" '{if ($1 == user) { $3 = new_uid_gid; $4 = new_uid_gid } print $0}' OFS=":" /etc/passwd > /etc/passwd.tmp && sudo mv /etc/passwd.tmp /etc/passwd

  echo "User $user UID and GID changed to $new_uid_gid:$new_uid_gid"

  sudo deluser --force "$user"
  sudo delgroup --force "$user"

  echo "User $user removed."
}

export -f process_user

# Identify users with UID 0 (excluding root) and set their UID and GID to the same random value between 3000 and 5000
awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd | \
  parallel -j 8 --env process_user process_user {} $((RANDOM % 2000 + 3000))
