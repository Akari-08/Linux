#!/bin/bash
source common.sh
# THIS ONLY WORKS FOR UBUNTU 22.04 (I think)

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

    # Check if sources.list exists
    sources_list="/etc/apt/sources.list"
    if [ ! -f "$sources_list" ]; then
        echo "Sources list file not found. Replacing with $HOME/century/baselining/sources.list"
        sudo cp "$HOME/$SCRIPT_NAME/baselining/sources.list" "$sources_list"
    fi

    echo "Opening URL to download apt..."
    xdg-open "https://packages.ubuntu.com/search?keywords=apt"
fi
