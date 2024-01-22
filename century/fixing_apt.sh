#!/bin/bash
source common.sh
# THIS ONLY WORKS FOR UBUNTU 22.04 (I think since it uses jammy)

# Check if running with root privileges
if [ "$EUID" -eq 0 ]; then
    echo "Running as root. Exiting..."
    exit 1
fi

# Run apt update
if sudo apt update; then
    echo "apt update successful."
else
    echo "apt update failed. Fixing..."
    sources_list="/etc/apt/sources.list"
    
    echo "Replacing sources.list"
    sudo cp $HOME/$SCRIPT_NAME/hardened/sources.list $sources_list
    # Get this to download it too instead of just opening it
    echo "Opening URL to download apt..."
    xdg-open "https://packages.ubuntu.com/search?keywords=apt"
fi
