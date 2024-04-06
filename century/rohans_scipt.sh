#!/bin/bash

# Check if running with root privileges
if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Please run it with sudo." >&2
    exit 1
fi

# Navigate to your home directory
cd /home/"$SUDO_USER"
# clone the github files
sudo git clone https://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@github.com/Rohan-Bhargava/Technological-Pizza
# Navigate into the script directory
cd Technological-Pizza/new_modular_framework
# Run the script
sudo python3 script.py
# Done

