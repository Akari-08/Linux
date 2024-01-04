#!/bin/bash

# Update package list
sudo apt update

# Prompt user for browser choice
read -p "Choose a browser (f = Firefox, g = Google Chrome): " browser

if [ "$browser" == "f" ]; then
    # Check if Firefox is installed
    if command -v firefox &> /dev/null; then
        echo "Firefox is installed. Upgrading..."
        sudo apt upgrade firefox
    else
        # Remove existing Firefox installations (snap or other versions)
        sudo apt remove --purge firefox

        # Add the Mozilla Firefox PPA
        sudo add-apt-repository ppa:mozillateam/firefox-next -y

        # Update the package list
        sudo apt update

        # Install Firefox from PPA
        sudo apt install firefox

        echo "Firefox is now installed. Upgrading..."
        sudo apt upgrade firefox
    fi
elif [ "$browser" == "g" ]; then
    # Check if Google Chrome is installed
    if command -v google-chrome-stable &> /dev/null; then
        echo "Google Chrome is installed. Upgrading..."
        sudo apt upgrade google-chrome-stable
    else
        echo "Google Chrome is not installed. Please install it first."
    fi
else
    echo "Invalid choice. Please enter 'f' for Firefox or 'g' for Google Chrome."
fi
