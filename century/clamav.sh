#!/bin/bash
source common.sh

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Please run it with sudo." >&2
    exit 1
fi

green="\e[92m"
red="\e[91m"
reset="\e[0m"

# Update database
sudo apt update

# Install ClamAV
if command -v clamscan &> /dev/null; then
    echo -e "Would you like to ${red}reinstall${reset} ClamAV? (y/n):"
    read -rp "" reinstall
    if [ "$reinstall" == "y" ]; then
        sudo apt update
        sudo apt purge clamav
        if sudo apt install -y clamav
        then
            echo -e "${green}Successfully reinstalled ClamAV${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/apps.txt
        else
            echo -e "${red}Failed to reinstall ClamAV${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/apps.txt
        fi
    fi
fi
if ! command -v clamscan &> /dev/null; then
    read -rp "Would you like to install ClamAV? (y/n):" reinstall
    if [ "$reinstall" == "y" ]; then
        sudo apt update
        if sudo apt install -y clamav
        then
            echo -e "${green}Successfully installed ClamAV${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/apps.txt
        else
            echo -e "${red}Failed to install ClamAV${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/apps.txt
        fi
    fi
fi

# Update virus database
if sudo freshclam
then
    echo -e "${green}Successfully updated ClamAV database${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
else
    echo -e "${red}Failed to update ClamAV database${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
fi

# Check entire system for viruses
if sudo clamscan -i -r --remove=no
then
    echo -e "${green}Successfully ran ClamAV without virus removal${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
else
    echo -e "${red}Failed to run ClamAV without virus removal${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
fi

read -rp "Would you like to remove viruses? (y/n):" remove_virus
if [ "$remove_virus" == "y" ]; then
    if sudo clamscan -i -r --remove=yes
    then
        echo -e "${green}Successfully ran ClamAV with virus removal${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    else
        echo -e "${red}Failed to run ClamAV with virus removal${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    fi
fi

status_success 17

exit 0
