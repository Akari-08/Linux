#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

# Correct the path double slash and use $USER
if [ ! "$(diff -q baselining/crontab /etc/crontab)" ]; then
    read -p "Crontab has been edited. Check for potential backdoors. Open crontab? [y/n]: " answer1
    if [[ "$answer1" =~ ^[Yy]$ ]]; then
        nano /etc/crontab
    fi
else
    echo "Crontab has not been edited!"
fi

cron_files=("/etc/crontab" "/etc/cron.hourly/" "/etc/cron.daily/" "/etc/cron.weekly/" "/etc/cron.monthly/" "/etc/cron.d/")
read -p "Do you want to set permissions for cron files? [y/n]: " answer2
if [[ "$answer2" =~ ^[Yy]$ ]]; then
    for i in "${cron_files[@]}"
    do
        echo -e "${blue}\nSetting permissions for $i${reset}"
        logging_command "chown -R root:root "$i" && chmod -R og-rwx "$i"" "Successfilly set permissions for $i" "Error: Failed to set permissions for $i" "logging"
    done
fi

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional cron hardening from bigBrainStrat (harbian-audit)
echo -e "${blue}Applying additional cron hardening from bigBrainStrat...${reset}"

# Enable cron daemon if not already enabled
if ! systemctl is-enabled cron &>/dev/null && ! systemctl is-enabled cronie &>/dev/null; then
    read -p "Cron daemon is not enabled. Enable it? [y/n]: " enable_cron
    if [[ "$enable_cron" =~ ^[Yy]$ ]]; then
        echo -e "${blue}Enabling cron daemon...${reset}"
        if systemctl list-unit-files | grep -q "^cron.service"; then
            logging_command "sudo systemctl enable cron" "Successfully enabled cron" "Error: Failed to enable cron" "logging"
        elif systemctl list-unit-files | grep -q "^cronie.service"; then
            logging_command "sudo systemctl enable cronie" "Successfully enabled cronie" "Error: Failed to enable cronie" "logging"
        fi
    fi
fi

# Set specific permissions for cron files (from bigBrainStrat harbian-audit)
echo -e "${blue}Setting specific permissions for individual cron files...${reset}"

# /etc/crontab should be 600
if [ -f "/etc/crontab" ]; then
    current_perm=$(stat -c "%a" /etc/crontab)
    if [ "$current_perm" != "600" ]; then
        echo -e "${blue}Setting /etc/crontab permissions to 600...${reset}"
        logging_command "sudo chmod 600 /etc/crontab" "Successfully set /etc/crontab permissions" "Error: Failed to set /etc/crontab permissions" "logging"
    fi
fi

# Cron directories should be 700
for cron_dir in /etc/cron.hourly /etc/cron.daily /etc/cron.weekly /etc/cron.monthly /etc/cron.d; do
    if [ -d "$cron_dir" ]; then
        current_perm=$(stat -c "%a" "$cron_dir")
        if [ "$current_perm" != "700" ]; then
            echo -e "${blue}Setting $cron_dir permissions to 700...${reset}"
            logging_command "sudo chmod 700 $cron_dir" "Successfully set $cron_dir permissions" "Error: Failed to set $cron_dir permissions" "logging"
        fi
    fi
done

# Check and configure cron.allow and cron.deny
echo -e "${blue}Configuring cron access control...${reset}"

# Create /etc/cron.allow if it doesn't exist and restrict access
if [ ! -f "/etc/cron.allow" ]; then
    read -p "Create /etc/cron.allow to restrict cron access? [y/n]: " create_allow
    if [[ "$create_allow" =~ ^[Yy]$ ]]; then
        echo -e "${blue}Creating /etc/cron.allow...${reset}"
        sudo touch /etc/cron.allow
        sudo chmod 600 /etc/cron.allow
        sudo chown root:root /etc/cron.allow
        echo -e "${green}Created /etc/cron.allow - add authorized users to this file${reset}"
        logging_command "echo 'Created /etc/cron.allow'" "Successfully created cron.allow" "Error: Failed to create cron.allow" "logging"
    fi
fi

# Remove /etc/cron.deny if it exists (cron.allow takes precedence)
if [ -f "/etc/cron.deny" ]; then
    read -p "/etc/cron.deny exists. Remove it? (cron.allow is more secure) [y/n]: " remove_deny
    if [[ "$remove_deny" =~ ^[Yy]$ ]]; then
        echo -e "${blue}Removing /etc/cron.deny...${reset}"
        logging_command "sudo rm /etc/cron.deny" "Successfully removed cron.deny" "Error: Failed to remove cron.deny" "logging"
    fi
fi

echo -e "${green}Cron hardening complete${reset}"

status_success 2

exit 0
