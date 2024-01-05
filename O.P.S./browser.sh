#!/bin/bash

# Update package list
sudo apt update

# Prompt user for browser choice
read -p "Choose a browser (f = Firefox, g = Google Chrome): " browser

if [ "$browser" == "f" ]; then
    # Check if Firefox Snap is installed
    if [ -n "$(snap list firefox --color=never 2>/dev/null | grep firefox)" ]; then
        sudo snap remove firefox

        sudo add-apt-repository ppa:mozillateam/ppa

        echo '
Package: *
Pin: release o=LP-PPA-mozillateam
Pin-Priority: 1001
' | sudo tee /etc/apt/preferences.d/mozilla-firefox

        echo 'Unattended-Upgrade::Allowed-Origins:: "LP-PPA-mozillateam:${distro_codename}";' | sudo tee /etc/apt/apt.conf.d/51unattended-upgrades-firefox

        sudo apt install firefox
    else
        # Check if Firefox is installed as a regular package
        if command -v firefox &> /dev/null; then
            echo "Firefox is already installed. Upgrading..."
            sudo apt upgrade firefox
        else
            sudo snap remove firefox

            sudo add-apt-repository ppa:mozillateam/ppa

            echo '
Package: *
Pin: release o=LP-PPA-mozillateam
Pin-Priority: 1001
' | sudo tee /etc/apt/preferences.d/mozilla-firefox

            echo 'Unattended-Upgrade::Allowed-Origins:: "LP-PPA-mozillateam:${distro_codename}";' | sudo tee /etc/apt/apt.conf.d/51unattended-upgrades-firefox

            sudo apt install firefox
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
