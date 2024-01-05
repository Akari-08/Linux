#!/bin/bash

# Update package list
sudo apt update

# Prompt user for browser choice
read -p "Choose a browser (f = Firefox, g = Google Chrome): " browser

if [ "$browser" == "f" ]; then
    # Check if Firefox is installed as a regular package or as a Snap
    if command -v firefox &> /dev/null; then
        echo "Firefox is already installed. Upgrading..."
        sudo apt upgrade firefox
    elif snap list firefox &> /dev/null; then
        # Remove existing Firefox Snap
        echo "Snap version of Firefox is installed. Removing..."
        sudo snap remove firefox

        # Add the Mozilla Firefox PPA
        sudo add-apt-repository ppa:mozillateam/ppa

        # Configure package pinning
        echo '
        Package: *
        Pin: release o=LP-PPA-mozillateam
        Pin-Priority: 1001
        ' | sudo tee /etc/apt/preferences.d/mozilla-firefox

        echo 'Unattended-Upgrade::Allowed-Origins:: "LP-PPA-mozillateam:${distro_codename}";' | sudo tee /etc/apt/apt.conf.d/51unattended-upgrades-firefox

        sudo apt update
        sudo apt install firefox

        echo "Firefox is now installed. Upgrading..."
        sudo apt upgrade firefox
    else
        # Confirm before removing existing Firefox installations
        read -p "No existing Firefox installation found. Do you want to proceed with installation? (y/n): " proceed
        if [ "$proceed" == "y" ]; then
            # Remove existing Firefox installations (regular package or other versions)
            sudo apt remove --purge firefox

            # Add the Mozilla Firefox PPA
            sudo add-apt-repository ppa:mozillateam/ppa

            # Configure package pinning
            echo '
            Package: *
            Pin: release o=LP-PPA-mozillateam
            Pin-Priority: 1001
            ' | sudo tee /etc/apt/preferences.d/mozilla-firefox

            echo 'Unattended-Upgrade::Allowed-Origins:: "LP-PPA-mozillateam:${distro_codename}";' | sudo tee /etc/apt/apt.conf.d/51unattended-upgrades-firefox

            sudo apt update
            sudo apt install firefox

            echo "Firefox is now installed. Upgrading..."
            sudo apt upgrade firefox
        else
            echo "Installation aborted."
        fi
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
