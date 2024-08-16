#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"


# Correct the path double slash and use $USER
if [ ! "$(diff -q /home/$USER/Linux/century/baselining/crontab /etc/crontab)" ]; then
    read -p "Crontab has been edited. Check for potential backdoors. Open crontab? [y/n]: " answer1
    if [[ "$answer1" =~ ^[Yy]$ ]]; then
        if command -v gedit &> /dev/null; then
            gedit /etc/crontab
        else
            echo -e "${red}gedit is not installed!${reset}"
            exit 1
        fi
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
        if chown -R root:root "$i" && chmod -R og-rwx "$i"; then
            echo -e "${green}Permissions set successfully!${reset}" | tee -a /home/$USER/Linux/century/logs/logging.txt
        else
            echo -e "${red}Failed to set permissions!${reset}" | tee -a /home/$USER/Linux/century/logs/logging.txt
        fi
    done
fi
