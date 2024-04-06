#!/bin/bash

# Update package list
sudo apt update

# Prompt user for browser choice
read -p "Choose a browser (f = Firefox, g = Google Chrome): " browser

if [ "$browser" == "f" ]; then
    # Check if Firefox Snap is installed
    if [ -n "$(snap list firefox --color=never 2>/dev/null | grep -q firefox)" ]; then
        # Remove Firefox Snap
        sudo snap remove firefox
        
        # Add Mozilla PPA for Firefox
        sudo add-apt-repository ppa:mozillateam/ppa
        
        # Set preferences for Mozilla Firefox
        echo '
Package: *
Pin: release o=LP-PPA-mozillateam
Pin-Priority: 1001
        ' | sudo tee /etc/apt/preferences.d/mozilla-firefox
        
        # Set unattended-upgrades configuration for Mozilla Firefox
        echo "Unattended-Upgrade::Allowed-Origins:: "LP-PPA-mozillateam:${distro_codename}";" | sudo tee /etc/apt/apt.conf.d/51unattended-upgrades-firefox
        
        # Install Firefox
        sudo apt install firefox
    else
        # Check if Firefox is installed as a regular package
        if command -v firefox &> /dev/null; then
            # Upgrade Firefox if already installed
            echo "Firefox is already installed. Upgrading..."
            sudo apt upgrade firefox
        else
            # Remove Firefox Snap
            sudo snap remove firefox
            
            # Add Mozilla PPA for Firefox
            sudo add-apt-repository ppa:mozillateam/ppa
            
            # Set preferences for Mozilla Firefox
            echo '
Package: *
Pin: release o=LP-PPA-mozillateam
Pin-Priority: 1001
            ' | sudo tee /etc/apt/preferences.d/mozilla-firefox
            
            # Set unattended-upgrades configuration for Mozilla Firefox
            echo "Unattended-Upgrade::Allowed-Origins:: "LP-PPA-mozillateam:${distro_codename}";" | sudo tee /etc/apt/apt.conf.d/51unattended-upgrades-firefox
            
            # Install Firefox
            sudo apt install firefox
        fi
    fi
    elif [ "$browser" == "g" ]; then
    # Check if Google Chrome is installed
    if command -v google-chrome-stable &> /dev/null; then
        # Upgrade Google Chrome if already installed
        echo "Google Chrome is installed. Upgrading..."
        sudo apt update
        sudo apt upgrade google-chrome-stable
    else
        # Ask the user if they want to install Google Chrome
        read -p "Google Chrome is not installed. Would you like to install it? (y/n): " install_choice
        if [ "$install_choice" == "y" ]; then
            echo "Installing Google Chrome..."
            sudo apt install google-chrome-stable
        else
            echo "Google Chrome will not be installed."
        fi
    fi
else
    # Notify for an invalid choice
    echo "Invalid choice. Please enter 'f' for Firefox or 'g' for Google Chrome."
fi
