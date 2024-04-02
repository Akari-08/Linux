#!/bin/bash

green="\e[92m"
red="\e[91m"
reset="\e[0m"

# Update database
sudo apt update

# Install ClamAV
if command -v clamscan &> /dev/null; then
    read -rp "Would you like to reinstall ClamAV? (y/n):" reinstall
    if [ "$reinstall" == "y" ]; then
        sudo apt update
        sudo apt purge clamav
        sudo apt install -y clamav && echo -e "${green}Successfully reinstalled ClamAV\e[0m" | tee -a logging/apps.txt || echo -e "${red}Failed to reinstall ClamAV\e[0m" | tee -a logging/apps.txt
    fi
fi
if ! command -v clamscan &> /dev/null; then
    read -rp "Would you like to install ClamAV? (y/n):" reinstall
    if [ "$reinstall" == "y" ]; then
        sudo apt update
        sudo apt install -y clamav && echo -e "${green}Successfully installed ClamAV\e[0m" | tee -a logging/apps.txt || echo -e "${red}Failed to install ClamAV\e[0m" | tee -a logging/apps.txt
    fi
fi

# Update virus database
sudo freshclam && echo -e "${green}Successfully updated ClamAV database\e[0m" | tee -a logging/logging.txt || echo -e "${red}Failed to update ClamAV database\e[0m" | tee -a logging/logging.txt

# Check entire system for viruses
sudo clamscan -i -r --remove=yes && echo -e "${green}Successfully ran ClamAV" | tee -a logging/logging.txt || echo -e "${red}Failed to run ClamAV\e[0m" | tee -a logging/logging.txt
# Done
