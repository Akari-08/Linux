#!/bin/bash

# Redirect stdout and stderr to a log file
exec >> "$HOME"/startup_script.log 2>&1

# Create a directory named "extra" in the home directory
sudo mkdir -p "$HOME"/extra

# Adjust permissions for the "extra" directory
sudo chmod a+=rwx "$HOME"/extra

# Change to the "extra" directory
cd "$HOME"/extra

# Capture last 100 lines of kernel messages
sudo dmesg | tail -n 100 > previous_messages.txt

# Check if the previous command was successful
if [ $? -eq 0 ]; then
    echo "Captured kernel messages successfully."
else
    echo "Error capturing kernel messages. Exiting."
    exit 1
fi

# Update package list and install desired packages
sudo apt update && sudo apt install -y terminator nmap clamav tree plocate

# Check if the previous command was successful
if [ $? -eq 0 ]; then
    echo "Packages installed successfully."
else
    echo "Error installing packages. Exiting."
    exit 1
fi

# Exit and start Terminator
exec terminator

