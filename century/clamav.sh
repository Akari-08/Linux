#!/bin/bash

# Update database
sudo apt update

# Install ClamAV
if command -v clamscan &> /dev/null; then
    read -rp "Would you like to reinstall ClamAV? (y/n):" reinstall
    if [ "$reinstall" == "y" ]; then
        sudo apt update
        sudo apt purge clamav
        sudo apt install -y clamav && echo -e "\e[92mSuccessfully reinstalled ClamAV\e[0m" | tee -a logging/apps.txt || echo -e "\e[91mFailed to reinstall ClamAV\e[0m" | tee -a logging/apps.txt
    fi
fi
if ! command -v clamscan &> /dev/null; then
    read -rp "Would you like to install ClamAV? (y/n):" reinstall
    if [ "$reinstall" == "y" ]; then
        sudo apt update
        sudo apt install -y clamav && echo -e "\e[92mSuccessfully installed ClamAV\e[0m" | tee -a logging/apps.txt || echo -e "\e[91mFailed to install ClamAV\e[0m" | tee -a logging/apps.txt
    fi
fi

# Update virus database
sudo freshclam && echo -e "\e[92mSuccessfully updated ClamAV database\e[0m" | tee -a logging/logging.txt || echo -e "\e[91mFailed to update ClamAV database\e[0m" | tee -a logging/logging.txt

# Check entire system for viruses
sudo clamscan -i -r --remove=yes && echo -e "\e[92mSuccessfully ran ClamAV" | tee -a logging/logging.txt || echo -e "\e[91mFailed to run ClamAV\e[0m" | tee -a logging/logging.txt
# Done
