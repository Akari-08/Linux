#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

############################################################################################################

echo ""
echo -e "${blue}Setting system file permissions...${reset}"
echo ""

chmod 644 /etc/passwd
chmod 600 /etc/passwd-
chmod 640 /etc/shadow
chmod 600 /etc/shadow-
chmod 644 /etc/group
chmod 600 /etc/group-
chmod 640 /etc/gshadow
chmod 600 /etc/gshadow-
chmod 750 /etc/gshadow.d
chmod 750 /etc/gshadow.d/
chmod 750 /etc/sudoers.d
chmod 750 /etc/sudoers.d/
chmod 440 /etc/sudoers
chmod 440 /etc/sudoers-
chmod 600 /etc/group-
chmod 750 /etc/gshadow.d/
chmod 750 /etc/gshadow.d
chmod 640 /etc/gshadow
chmod 600 /etc/gshadow-
chmod 750 /etc/sudoers.d
chmod 750 /etc/sudoers.d/
chmod 440 /etc/sudoers
chmod 440 /etc/sudoers-

chattr -i /etc/passwd
chattr -i /etc/passwd-
chattr -i /etc/shadow
chattr -i /etc/shadow-
chattr -i /etc/group
chattr -i /etc/group-
chattr -i /etc/gshadow
chattr -i /etc/gshadow-
chattr -i /etc/gshadow.d
chattr -i /etc/gshadow.d/
chattr -i /etc/sudoers.d
chattr -i /etc/sudoers.d/
chattr -i /etc/sudoers
chattr -i /etc/sudoers-
chattr -i /etc/group-
chattr -i /etc/gshadow.d/
chattr -i /etc/gshadow.d
chattr -i /etc/gshadow
chattr -i /etc/gshadow-
chattr -i /etc/sudoers.d
chattr -i /etc/sudoers.d/
chattr -i /etc/sudoers
chattr -i /etc/sudoers-

############################################################################################################

sys_files=(
    "/etc/passwd"
    "/etc/passwd-"
    "/etc/group"
    "/etc/group-"
    "/etc/shadow"
    "/etc/shadow-"
    "/etc/gshadow"
    "/etc/gshadow-"
)


read -p "Would you like to set up proper owner and file permissions for the above files? [y/n]: " response1
if [[ $response1 == "y" ]]; then
    echo -e "${blue}Changing owner and group for all passwd and group file to root...${reset}"
    logging_command "chown root:root /etc/passwd /etc/passwd- /etc/group /etc/group-" "Successfully changed owner and group for passwd and group files to root!" "Error: Failed to change owner and group for passwd and group files to root!" "logging"
    echo -e "${blue}Changing owner and group for all shadow files to root and shadow...${reset}"
    logging_command "chown root:shadow /etc/shadow /etc/shadow- /etc/gshadow /etc/gshadow-" "Successfully changed owner and group for shadow files to root and shadow!" "Error: Failed to change owner and group for shadow files to root and shadow!" "logging"
    echo -e "${blue}Setting shadow files' permissions to 0000...${reset}"
    logging_command "chmod 0000 /etc/shadow /etc/shadow- /etc/gshadow /etc/gshadow-" "Shadow files' permissions set to 0000!" "Error: Failed to set shadow files' permissions to 0000!" "logging"
    echo -e "${blue}setting permissions to 644...${reset}"
    logging_command "chmod 644 /etc/passwd /etc/passwd- /etc/group /etc/group-" "Files' permissions set to 644!" "Error: Failed to set files' permissions to 644!" "logging"
    
    echo ""
    echo -e "${blue}############################################${reset}"
    echo ""
    ls -l "${sys_files[@]}"
    echo ""
    echo -e "${blue}############################################${reset}"
    echo ""
    
    echo -e "${green}Done configuring file permissions${reset}" | tee -a "home/$USER/Linux/century/logs/logging.txt"
else
    echo -e "${blue}Skipping this section${reset}"
fi

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional permission hardening from bigBrainStrat (harbian-audit)
echo -e "${blue}Applying additional permission checks from bigBrainStrat...${reset}"

# Set permissions for important system files
echo -e "${blue}Setting permissions for critical system configuration files...${reset}"

# hosts.allow and hosts.deny permissions
if [ -f "/etc/hosts.allow" ]; then
    logging_command "sudo chmod 644 /etc/hosts.allow && sudo chown root:root /etc/hosts.allow" "Successfully set permissions for hosts.allow" "Error: Failed to set permissions for hosts.allow" "logging"
fi

if [ -f "/etc/hosts.deny" ]; then
    logging_command "sudo chmod 644 /etc/hosts.deny && sudo chown root:root /etc/hosts.deny" "Successfully set permissions for hosts.deny" "Error: Failed to set permissions for hosts.deny" "logging"
fi

# /etc/issue, /etc/issue.net, /etc/motd permissions
for file in /etc/issue /etc/issue.net /etc/motd; do
    if [ -f "$file" ]; then
        logging_command "sudo chmod 644 $file && sudo chown root:root $file" "Successfully set permissions for $file" "Error: Failed to set permissions for $file" "logging"
    fi
done

# Check for world-writable files
echo -e "${blue}Checking for world-writable files (this may take a while)...${reset}"
read -p "Do you want to search for world-writable files? [y/n]: " search_writable
if [[ "$search_writable" =~ ^[Yy]$ ]]; then
    echo -e "${blue}Searching for world-writable files (excluding /proc and /sys)...${reset}"
    world_writable_files=$(sudo find / -xdev -type f -perm -0002 ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null | head -20)
    
    if [ -n "$world_writable_files" ]; then
        echo -e "${red}Found world-writable files:${reset}"
        echo "$world_writable_files"
        echo "$world_writable_files" > /home/$SUDO_USER/Linux/century/logging/world_writable_files.txt
        echo -e "${blue}List saved to logging/world_writable_files.txt${reset}"
    else
        echo -e "${green}No world-writable files found${reset}"
    fi
fi

# Check for unowned files
echo -e "${blue}Checking for unowned files...${reset}"
read -p "Do you want to search for unowned files? [y/n]: " search_unowned
if [[ "$search_unowned" =~ ^[Yy]$ ]]; then
    echo -e "${blue}Searching for unowned files (excluding /proc and /sys)...${reset}"
    unowned_files=$(sudo find / -xdev -nouser -o -nogroup ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null | head -20)
    
    if [ -n "$unowned_files" ]; then
        echo -e "${red}Found unowned files:${reset}"
        echo "$unowned_files"
        echo "$unowned_files" > /home/$SUDO_USER/Linux/century/logging/unowned_files.txt
        echo -e "${blue}List saved to logging/unowned_files.txt${reset}"
    else
        echo -e "${green}No unowned files found${reset}"
    fi
fi

# Set proper permissions for grub configuration if it exists
if [ -f "/boot/grub/grub.cfg" ]; then
    echo -e "${blue}Setting permissions for grub.cfg...${reset}"
    logging_command "sudo chmod 600 /boot/grub/grub.cfg && sudo chown root:root /boot/grub/grub.cfg" "Successfully set permissions for grub.cfg" "Error: Failed to set permissions for grub.cfg" "logging"
fi

echo -e "${green}Additional permission hardening complete${reset}"

status_success 3

exit 0
