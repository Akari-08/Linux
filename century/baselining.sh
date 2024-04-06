#!/bin/bash
source common.sh
# Ensure the system is updated

# Install Meld if not already installed
if ! command -v meld &> /dev/null; then
    sudo apt update
    sudo apt install -y meld
fi

# Set the baselining directory
baseliningDir=/home/$SUDO_USER/Linux/century/baselining/

# Prompt user to choose a file for baselining
read -rp 'Choose a file to baseline: ' baseliningFile

# List of possible baseline file locations
baselineFiles=(
    "/etc/pam.d/$baseliningFile"
    "/etc/ssh/$baseliningFile"
    "/etc/grub.d/$baseliningFile"
    "/etc/apt/$baseliningFile"
    "/etc/$baseliningFile"  # For files directly in /etc
)

# Find the first existing baseline file
existingFile=""
for file in "${baselineFiles[@]}"; do
    if [ -f "$file" ]; then
        existingFile="$file"
        break
    fi
done

# Launch Meld if an existing file is found
if [ -n "$existingFile" ]; then
    sudo meld "$existingFile" "$baseliningDir/$(basename "$existingFile")"
else
    echo "Error: No valid baseline file found in the specified locations."
fi
