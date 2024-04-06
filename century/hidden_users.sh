#!/bin/bash
source common.sh
awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd | while read -r user; do
    
    new_uid_gid=$((RANDOM % 2000 + 3000))
    awk -F":" -v user="$user" -v new_uid_gid="$new_uid_gid" '{if ($1 == user) { $3 = new_uid_gid; $4 = new_uid_gid } print $0}' OFS=":" /etc/passwd | sudo tee /etc/passwd.tmp && sudo mv /etc/passwd.tmp /etc/passwd
    
    echo "User $user UID and GID changed to $new_uid_gid:$new_uid_gid"
    
    sudo deluser --force "$user"
    sudo delgroup --force "$user"
    
    echo "User $user removed."
    echo "Removed hidden user: '$user'" >> /home/"$SUDO_USER"/Linux/century/logging/users.txt
    
    seperator
done

