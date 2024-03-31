#!/bin/bash

# Update database 
sudo apt update

# Install ClamAV 
sudo apt install -y clamav && echo "Successfully installed ClamAV" | tee -a logging/logging.txt || echo "Failed to install ClamAV" | tee -a logging/logging.txt

# Update virus database 
sudo freshclam

# Check entire system for viruses 
sudo clamscan -i -r --remove=yes && echo "Successfully ran ClamAV" | tee -a logging/logging.txt || echo "Failed to run ClamAV" | tee -a logging/logging.txt
# Done
