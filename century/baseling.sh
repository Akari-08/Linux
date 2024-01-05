#!/bin/bash

# Ensure the system is updated
sudo apt update

# Install Meld if not already installed
if ! command -v meld &> /dev/null; then
    sudo apt install -y meld
fi

# Set the baselining directory
baseliningDir=~/century/baselining/

# Prompt user to choose a file for baselining
read -p 'Choose a file to baseline (for pam do "/etc/pam.d/<FILE>"): ' baseliningFile

# Validate if the selected file exists
if [ -f "/etc/$baseliningFile" ]; then
    # Launch Meld to compare system file with baselining file
    sudo meld "/etc/$baseliningFile" "$baseliningDir/$baseliningFile"
else
    echo "Error: The selected file does not exist in /etc."
fi
