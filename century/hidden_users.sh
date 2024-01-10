 #!/bin/bash

# Identify users with UID 0 (excluding root) and set their UID and GID to the same random value between 3000 and 5000
awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd | while read -r user; do

# awk1=-F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd | while read -r user; do
# awk2=-F":" -v user="$user" -v new_uid_gid="$new_uid_gid" '{if ($1 == user) { $3 = new_uid_gid; $4 = new_uid_gid } print $0}' OFS=":" /etc/passwd > /etc/passwd.tmp && sudo mv /etc/passwd.tmp /etc/passwd


  new_uid_gid=$((RANDOM % 2000 + 3000))

  sudo awk -F":" -v user="$user" -v new_uid_gid="$new_uid_gid" '{if ($1 == user) { $3 = new_uid_gid; $4 = new_uid_gid } print $0}' OFS=":" /etc/passwd > /etc/passwd.tmp && sudo mv /etc/passwd.tmp /etc/passwd

  echo "User $user UID and GID changed to $new_uid_gid:$new_uid_gid"

  # sudo touch list.txt list2.txt
  # split $user list.txt list2.txt

  sudo deluser --force "$user"
  sudo delgroup --force "$user"

  # parallel "awk awk1 | awk awk2 | "
  # parallel -j 4 sudo deluser --force ::: $user
  # cat list.txt | parallel sudo deluser --force
  # cat list.txt | parallel sudo delgroup --force
  

  echo "User $user removed."
done
