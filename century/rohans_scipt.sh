#!/bin/bash

# Check if running with root privileges
if [ "$EUID" -eq 0 ]; then
    echo "Running as root. Exiting..."
    exit 1
fi

# Navigate to your home directory
cd $HOME
# clone the github files
sudo git clone https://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@github.com/Rohan-Bhargava/Technological-Pizza
# Navigate into the script directory
cd Technological-Pizza/new_modular_framework
# Run the script
sudo python3 script.py
# Done

