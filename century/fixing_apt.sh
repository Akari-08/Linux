#!/bin/bash
source common.sh
#THIS ONLY WORKS FOR UBUNTU 22.04

# Run apt update
if sudo apt update; then
    echo "apt update successful."
else
    echo "apt update failed. Checking for browsers..."

    # Check if sources.list exists
    sources_list="/etc/apt/sources.list"
    if [ ! -f "$sources_list" ]; then
        echo "Sources list file not found. Replacing with $HOME/century/baselining/sources.list"
        sudo cp "$HOME/$SCRIPT_NAME/baselining/sources.list" "$sources_list"
    fi
        echo "Opening URL to download apt..."
        xdg-open "https://packages.ubuntu.com/search?keywords=apt"
fi
