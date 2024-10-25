#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

####################################################################################################

echo
echo -e "${blue}Removine hidden users...${reset}"
echo

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Please run it with sudo." >&2
    exit 1
fi

awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd | while read -r user; do
    
    new_uid_gid=$((RANDOM % 2000 + 3000))
    awk -F":" -v user="$user" -v new_uid_gid="$new_uid_gid" '{if ($1 == user) { $3 = new_uid_gid; $4 = new_uid_gid } print $0}' OFS=":" /etc/passwd | sudo tee /etc/passwd.tmp && sudo mv /etc/passwd.tmp /etc/passwd
    
    echo "User ${blue}$user${reset} UID and GID changed to ${blue}$new_uid_gid:$new_uid_gid${reset}"
    
    sudo userdel -f "$user"
    logging_command "sudo userdel -f $user" "Removed hidden user: '$user'" "Error removing hidden user: '$user'" "logging"
    
    seperator
done

