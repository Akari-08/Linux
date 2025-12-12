#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

primary_user="$SUDO_USER"

####################################################################################################

function list_sudoers {
    echo " "
    echo "##############################################"
    echo " "
    
    sudo awk -F: '$1 == "sudo" {print}' /etc/group
    
    echo " "
    echo "##############################################"
    echo " "
}

####################################################################################################

manage_sudoers() {
    local file="$1"
    
    if [[ ! -f "$file" ]]; then
        echo "File not found: $file"
        return 1
    fi

    # Read users from file, strip empty lines and whitespace
    mapfile -t users < <(sed '/^\s*$/d; s/^[ \t]*//; s/[ \t]*$//' "$file")

    # Add users to sudo group if not already there
    for user in "${users[@]}"; do
        if id "$user" &>/dev/null; then
            if ! groups "$user" | grep -qw sudo; then
                echo "Adding $user to sudo group."
                logging_command "sudo usermod -aG sudo $user" \
                                "Added $user to sudo group." \
                                "Error adding $user to sudo group." \
                                "logging"
            fi
        else
            echo "User not found: $user"
        fi
    done

    # Remove users from sudo group who are not in the list
    IFS=',' read -r -a current_users_array <<< "$(getent group sudo | cut -d: -f4)"
    protected_users=("root" "$primary_user")  # never remove these

    for current_user in "${current_users_array[@]}"; do
        keep_user=false
        for u in "${users[@]}"; do
            if [[ "$u" == "$current_user" ]]; then
                keep_user=true
                break
            fi
        done
        for p in "${protected_users[@]}"; do
            if [[ "$current_user" == "$p" ]]; then
                keep_user=true
                break
            fi
        done

        if ! $keep_user; then
            echo "Removing $current_user from sudo group."
            logging_command "sudo gpasswd -d $current_user sudo" \
                            "Removed $current_user from sudo group." \
                            "Error removing $current_user from sudo group." \
                            "logging" || true
        fi
    done
}

####################################################################################################

# List current sudoers
list_sudoers

# Edit sudoers list
gedit sudoers_list.txt

# Apply changes
manage_sudoers sudoers_list.txt

# List updated sudoers
list_sudoers

echo ""
echo -e "${green}Sudoers update completed${reset}"
echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional hardening checks
echo -e "${blue}Checking for NOPASSWD entries in sudoers...${reset}"
nopasswd_entries=$(sudo grep -r "NOPASSWD" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" || true)
if [ -n "$nopasswd_entries" ]; then
    echo -e "${red}WARNING: Found NOPASSWD entries:${reset}"
    echo "$nopasswd_entries"
    echo "$nopasswd_entries" > /home/$SUDO_USER/Linux/century/logging/sudoers_nopasswd.txt
    echo -e "${blue}List saved to logging/sudoers_nopasswd.txt${reset}"
    read -p "Do you want to review sudoers file to fix this? [y/n]: " review_sudoers
    if [[ "$review_sudoers" =~ ^[Yy]$ ]]; then
        sudo visudo
    fi
else
    echo -e "${green}No NOPASSWD entries found${reset}"
fi

echo -e "${blue}Checking for !authenticate entries in sudoers...${reset}"
noauth_entries=$(sudo grep -r "!authenticate" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" || true)
if [ -n "$noauth_entries" ]; then
    echo -e "${red}WARNING: Found !authenticate entries:${reset}"
    echo "$noauth_entries"
    echo "$noauth_entries" > /home/$SUDO_USER/Linux/century/logging/sudoers_noauth.txt
    echo -e "${blue}List saved to logging/sudoers_noauth.txt${reset}"
    echo -e "${red}Consider removing !authenticate entries${reset}"
else
    echo -e "${green}No !authenticate entries found${reset}"
fi

# Set proper permissions
echo -e "${blue}Setting secure permissions for sudoers files...${reset}"
if [ -f "/etc/sudoers" ]; then
    current_perm=$(stat -c "%a" /etc/sudoers)
    if [ "$current_perm" != "440" ]; then
        logging_command "sudo chmod 440 /etc/sudoers && sudo chown root:root /etc/sudoers" \
                        "Set secure permissions for /etc/sudoers" \
                        "Error setting permissions for /etc/sudoers" \
                        "logging"
    else
        echo -e "${green}/etc/sudoers already has correct permissions${reset}"
    fi
fi

if [ -d "/etc/sudoers.d" ]; then
    echo -e "${blue}Setting permissions for /etc/sudoers.d...${reset}"
    sudo chmod 750 /etc/sudoers.d
    sudo chown root:root /etc/sudoers.d
    for file in /etc/sudoers.d/*; do
        if [ -f "$file" ]; then
            sudo chmod 440 "$file"
            sudo chown root:root "$file"
        fi
    done
    echo -e "${green}Permissions set for sudoers.d directory and files${reset}"
fi

# Check for non-root UID 0 users
echo -e "${blue}Checking for non-root users with UID 0...${reset}"
uid_zero_users=$(awk -F: '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)
if [ -n "$uid_zero_users" ]; then
    echo -e "${red}CRITICAL: Found non-root UID 0 users:${reset}"
    echo "$uid_zero_users"
else
    echo -e "${green}No non-root UID 0 users found${reset}"
fi

# Sudo timeout suggestion
echo -e "${blue}Checking sudo timeout configuration...${reset}"
if sudo grep -q "timestamp_timeout" /etc/sudoers /etc/sudoers.d/* 2>/dev/null; then
    echo -e "${green}Sudo timeout is configured${reset}"
else
    echo -e "${blue}Consider adding 'Defaults timestamp_timeout=5' to /etc/sudoers${reset}"
    read -p "Add timeout of 5 minutes to sudoers? [y/n]: " add_timeout
    if [[ "$add_timeout" =~ ^[Yy]$ ]]; then
        echo "Defaults timestamp_timeout=5" | sudo tee -a /etc/sudoers.d/timeout
        sudo chmod 440 /etc/sudoers.d/timeout
        echo -e "${green}Added sudo timeout configuration${reset}"
    fi
fi

echo -e "${blue}Harden sudo for environment and core dumps?${reset}"
read -rp "Apply LD_PRELOAD protection and disable sudo core dumps? [y/n]: " harden_sudo
if [[ "$harden_sudo" =~ ^[Yy]$ ]]; then
    sudoers_file="/etc/sudoers"
    
    # Backup sudoers first
    sudo cp "$sudoers_file" "${sudoers_file}.bak.$(date +%F_%T)"
    
    # Disable LD_PRELOAD preservation
    if ! sudo grep -q '^Defaults\s\+!env_keep\+=LD_PRELOAD' "$sudoers_file"; then
        echo 'Defaults        !env_keep+=LD_PRELOAD' | sudo tee -a "$sudoers_file" >/dev/null
        echo -e "${green}LD_PRELOAD protection added to sudoers.${reset}"
    else
        echo -e "${green}LD_PRELOAD protection already set.${reset}"
    fi

    # Disable core dumps for sudo
    if ! sudo grep -q '^Defaults\s\+!coredump' "$sudoers_file"; then
        echo 'Defaults        !coredump' | sudo tee -a "$sudoers_file" >/dev/null
        echo -e "${green}Core dumps disabled for sudo.${reset}"
    else
        echo -e "${green}Core dumps already disabled for sudo.${reset}"
    fi
fi


status_success 6
echo -e "${green}Sudoers hardening complete${reset}"
exit 0
