#!/bin/bash

green="\e[92m"
red="\e[91m"
reset="\e[0m"

# test 2

# Update database
sudo apt update

# Install ClamAV
if command -v clamscan &> /dev/null; then
    echo -e "Would you like to ${red}reinstall${reset} ClamAV? (y/n):"
    read -rp "" reinstall
    if [ "$reinstall" == "y" ]; then
        sudo apt update
        sudo apt purge clamav
        sudo apt install -y clamav && echo -e "${green}Successfully reinstalled ClamAV${reset}" | tee -a logging/apps.txt || echo -e "${red}Failed to reinstall ClamAV${reset}" | tee -a logging/apps.txt
    fi
fi
if ! command -v clamscan &> /dev/null; then
    read -rp "Would you like to install ClamAV? (y/n):" reinstall
    if [ "$reinstall" == "y" ]; then
        sudo apt update
        sudo apt install -y clamav && echo -e "${green}Successfully installed ClamAV${reset}" | tee -a logging/apps.txt || echo -e "${red}Failed to install ClamAV${reset}" | tee -a logging/apps.txt
    fi
fi

# Update virus database
sudo freshclam && echo -e "${green}Successfully updated ClamAV database${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to update ClamAV database${reset}" | tee -a logging/logging.txt

# Check entire system for viruses
sudo clamscan -i -r --remove=no && echo -e "${green}Successfully ran ClamAV without virus removal${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to run ClamAV without virus removal${reset}" | tee -a logging/logging.txt

read -rp "Would you like to remove viruses? (y/n):" remove_virus
if [ "$remove_virus" == "y" ]; then
    sudo clamscan -i -r --remove=yes && echo -e "${green}Successfully ran ClamAV with virus removal${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to run ClamAV with virus removal${reset}" | tee -a logging/logging.txt
fi

# Done
