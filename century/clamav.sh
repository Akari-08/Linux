#!/bin/bash

# Update database 
sudo apt update

# Install ClamAV 
sudo apt install -y clamav && echo -e "\e[92mSuccessfully installed ClamAV" | tee -a logging/logging.txt || echo -e "\e[91mFailed to install ClamAV\e[0m" | tee -a logging/logging.txt

# Update virus database 
sudo freshclam

# Check entire system for viruses 
sudo clamscan -i -r --remove=yes && echo -e "\e[92mSuccessfully ran ClamAV" | tee -a logging/logging.txt || echo -e "\e[91mFailed to run ClamAV\e[0m" | tee -a logging/logging.txt
# Done
