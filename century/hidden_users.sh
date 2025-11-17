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

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional hidden user detection from bigBrainStrat
echo -e "${blue}Performing additional hidden user checks from bigBrainStrat...${reset}"

# Check for users with empty passwords (from CyberPatriot scripts)
echo -e "${blue}Checking for users with empty passwords...${reset}"
empty_pass_users=$(sudo awk -F: '($2 == "" ) {print $1}' /etc/shadow)
if [ -n "$empty_pass_users" ]; then
    echo -e "${red}WARNING: Found users with empty passwords:${reset}"
    echo "$empty_pass_users"
    echo "$empty_pass_users" > /home/$SUDO_USER/Linux/century/logging/empty_password_users.txt
    echo -e "${blue}List saved to logging/empty_password_users.txt${reset}"
    
    read -p "Lock accounts with empty passwords? [y/n]: " lock_empty
    if [[ "$lock_empty" =~ ^[Yy]$ ]]; then
        for user in $empty_pass_users; do
            sudo passwd -l "$user"
            echo -e "${green}Locked user: $user${reset}"
            logging_command "echo 'Locked user with empty password: $user'" "Locked $user" "Error locking $user" "logging"
        done
    fi
else
    echo -e "${green}No users with empty passwords found${reset}"
fi

# Check for duplicate UIDs (from bigBrainStrat harbian-audit)
echo -e "${blue}Checking for duplicate UIDs...${reset}"
duplicate_uids=$(awk -F: '{print $3}' /etc/passwd | sort | uniq -d)
if [ -n "$duplicate_uids" ]; then
    echo -e "${red}WARNING: Found duplicate UIDs:${reset}"
    for uid in $duplicate_uids; do
        echo -e "${red}UID $uid is used by:${reset}"
        awk -F: -v uid="$uid" '$3 == uid {print "  - " $1}' /etc/passwd
    done
    echo "$duplicate_uids" > /home/$SUDO_USER/Linux/century/logging/duplicate_uids.txt
    echo -e "${blue}List saved to logging/duplicate_uids.txt${reset}"
else
    echo -e "${green}No duplicate UIDs found${reset}"
fi

# Check for duplicate usernames (from bigBrainStrat harbian-audit)
echo -e "${blue}Checking for duplicate usernames...${reset}"
duplicate_users=$(awk -F: '{print $1}' /etc/passwd | sort | uniq -d)
if [ -n "$duplicate_users" ]; then
    echo -e "${red}WARNING: Found duplicate usernames:${reset}"
    echo "$duplicate_users"
    echo "$duplicate_users" > /home/$SUDO_USER/Linux/century/logging/duplicate_usernames.txt
    echo -e "${blue}List saved to logging/duplicate_usernames.txt${reset}"
else
    echo -e "${green}No duplicate usernames found${reset}"
fi

# Check for users with non-standard shells that might be backdoors
echo -e "${blue}Checking for users with unusual shells...${reset}"
unusual_shells=$(awk -F: '$7 !~ /\/(bash|sh|dash|zsh|fish|nologin|false)$/ && $7 != "" {print $1 " : " $7}' /etc/passwd)
if [ -n "$unusual_shells" ]; then
    echo -e "${red}WARNING: Found users with unusual shells:${reset}"
    echo "$unusual_shells"
    echo "$unusual_shells" > /home/$SUDO_USER/Linux/century/logging/unusual_shells.txt
    echo -e "${blue}List saved to logging/unusual_shells.txt${reset}"
else
    echo -e "${green}No users with unusual shells found${reset}"
fi

echo -e "${green}Hidden user detection complete${reset}"

