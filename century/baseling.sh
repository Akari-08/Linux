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
read -p 'Choose a file to baseline: ' baseliningFile

# Validate if the selected file exists in /etc
if [ -f "/etc/$baseliningFile" ]; then
    # Launch Meld to compare system file with baselining file
    sudo meld "/etc/$baseliningFile" "$baseliningDir/$baseliningFile"
elif [ -f "/etc/pam.d/$baseliningFile" ]; then
    # Launch Meld to compare system file with baselining file in /etc/pam.d/
    sudo meld "/etc/pam.d/$baseliningFile" "$baseliningDir/$baseliningFile"
else
    echo "Error: The selected file does not exist in /etc or /etc/pam.d/."
fi
