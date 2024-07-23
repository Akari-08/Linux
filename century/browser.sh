#!/bin/bash

#TODO test

# Initialze colours and reset
green="\e[92m"
red="\e[91m"
blue="\e[94m"
white="\e[37m"
reset="\e[0m"

# logging
logging="/home/$SUDO_USER/Linux/century/logging/logging.txt"
apps_logging="/home/$SUDO_USER/Linux/century/apps.txt"

################################################################################################################################

update() {
    if sudo apt update; then
        echo -e "${green}System has been updated.${reset}" | tee -a "$logging"
    else
        echo -e "${red}Failed to update system.${reset}" | tee -a "$logging"
    fi
}

################################################################################################################################

browser() {
    # Prompt user for browser choice
    read -p "Choose a browser (f = Firefox, g = Google Chrome, c = Chromium): " browser
    echo "${browser} was chosen in browser.sh" | tee -a "$logging"
    case "$browser" in
        f | F | "Firefox" | "firefox" | "FIREFOX")
            echo "1"
        ;;
        g | G | "Google Chrome" | "google chrome" | "GOOGLE CHROME" | "google" | "Google" | "GOOGLE" | "chrome" | "Chrome" | "CHROME")
            echo "2"
        ;;
        c | C | "Chromium" | "chromium" | "CHROMIUM")
            echo "3"
        ;;
        *)
            echo "Invalid choice. Please enter 'f' for Firefox, 'g' for Google Chrome, or 'c' for Chromium."
        ;;
    esac
}

####################################################################################################


installed_browsers() {
    local installed=()
    
    # Check if Firefox is installed
    if command -v firefox &> /dev/null; then
        installed+=("Firefox")
    fi
    
    # Check if Google Chrome is installed
    if command -v google-chrome-stable &> /dev/null; then
        installed+=("Google Chrome")
    fi
    
    # Check if Chromium is installed
    if command -v chromium-browser &> /dev/null; then
        installed+=("Chromium")
    fi
    
    echo -e "${blue}{installed[@]}${reset}" | tee -a "$logging"
}

####################################################################################################

install_firefox() {
    # Remove Firefox Snap if installed
    if snap list firefox --color=never | grep firefox &>/dev/null; then
        if sudo snap remove firefox; then
            echo -e "${green}Firefox Snap has been removed.${reset}" | tee -a "$apps_logging"
        else
            echo -e "${red}Failed to remove Firefox Snap.${reset}" | tee -a "$apps_logging"
        fi
    fi
    
    # Add Mozilla PPA for Firefox
    if sudo add-apt-repository ppa:mozillateam/ppa -y; then
        echo -e "${green}Mozilla PPA has been added.${reset}" | tee -a "$logging"
    else
        echo -e "${red}Failed to add Mozilla PPA.${reset}" | tee -a "$logging"
    fi
    
    # Set preferences for Mozilla Firefox
    echo '
    Package: *
    Pin: release o=LP-PPA-mozillateam
    Pin-Priority: 1001
    ' | sudo tee /etc/apt/preferences.d/mozilla-firefox > /dev/null
    
    # Set unattended-upgrades configuration for Mozilla Firefox
    echo "Unattended-Upgrade::Allowed-Origins:: \"LP-PPA-mozillateam:${distro_codename}\";" | sudo tee /etc/apt/apt.conf.d/51unattended-upgrades-firefox > /dev/null # skiprc: SH-2154
    
    # Install or upgrade Firefox
    if command -v firefox &>/dev/null; then
        echo "Firefox is already installed. Upgrading..."
        if sudo apt upgrade firefox -y; then
            echo -e "${green}Firefox has been upgraded.${reset}" | tee -a "$apps_logging"
        else
            echo -e "${red}Failed to upgrade Firefox.${reset}" | tee -a "$apps_logging"
        fi
    else
        sudo apt install firefox -y
    fi
}

# install_firefox(){
#     # Check if Firefox Snap is installed
#     if [ -n "$(snap list firefox --color=never 2>/dev/null | grep -q firefox)" ]; then
#         # Remove Firefox Snap
#         sudo snap remove firefox

#         # Add Mozilla PPA for Firefox
#         sudo add-apt-repository ppa:mozillateam/ppa

#         # Set preferences for Mozilla Firefox
#         echo '
#         Package: *
#         Pin: release o=LP-PPA-mozillateam
#         Pin-Priority: 1001
#         ' | sudo tee /etc/apt/preferences.d/mozilla-firefox

#         # Set unattended-upgrades configuration for Mozilla Firefox
#         echo "Unattended-Upgrade::Allowed-Origins:: "LP-PPA-mozillateam:${distro_codename}";" | sudo tee /etc/apt/apt.conf.d/51unattended-upgrades-firefox

#         # Install Firefox
#         sudo apt install firefox
#     else
#         # Check if Firefox is installed as a regular package
#         if command -v firefox &> /dev/null; then
#             # Upgrade Firefox if already installed
#             echo "Firefox is already installed. Upgrading..."
#             sudo apt upgrade firefox
#         else
#             # Remove Firefox Snap
#             sudo snap remove firefox

#             # Add Mozilla PPA for Firefox
#             sudo add-apt-repository ppa:mozillateam/ppa

#             # Set preferences for Mozilla Firefox
#             echo '
#             Package: *
#             Pin: release o=LP-PPA-mozillateam
#             Pin-Priority: 1001
#             ' | sudo tee /etc/apt/preferences.d/mozilla-firefox

#             # Set unattended-upgrades configuration for Mozilla Firefox
#             echo "Unattended-Upgrade::Allowed-Origins:: "LP-PPA-mozillateam:${distro_codename}";" | sudo tee /etc/apt/apt.conf.d/51unattended-upgrades-firefox

#             # Install Firefox
#             sudo apt install firefox
#         fi
#     fi
# }

####################################################################################################

install_google_chrome() {
    # Check if Google Chrome is installed
    if command -v google-chrome-stable &> /dev/null; then
        # Upgrade Google Chrome if already installed
        echo "Google Chrome is installed. Upgrading..."
        update
        if sudo apt upgrade google-chrome-stable -y; then
            echo -e "${green}Google Chrome has been upgraded.${reset}" | tee -a "$apps_logging"
        else
            echo -e "${red}Failed to upgrade Google Chrome.${reset}" | tee -a "$apps_logging"
        fi
    else
        # Ask the user if they want to install Google Chrome
        read -p "Google Chrome is not installed. Would you like to install it? (y/n): " install_choice
        if [ "$install_choice" == "y" ]; then
            echo "Installing Google Chrome..."
            if sudo apt install google-chrome-stable -y; then
                echo -e "${green}Google Chrome has been installed.${reset}" | tee -a "$apps_logging"
            else
                echo -e "${red}Failed to install Google Chrome.${reset}" | tee -a "$apps_logging"
            fi
        else
            echo "Google Chrome will not be installed."
        fi
    fi
}

####################################################################################################

install_chromium() {
    # Check if Chromium is installed
    if command -v chromium-browser &> /dev/null; then
        # Upgrade Chromium if already installed
        echo "Chromium is installed. Upgrading..."
        update
        if sudo apt upgrade chromium-browser -y; then
            echo -e "${green}Chromium has been upgraded.${reset}" | tee -a "$apps_logging"
        else
            echo -e "${red}Failed to upgrade Chromium.${reset}" | tee -a "$apps_logging"
        fi
    else
        # Ask the user if they want to install Chromium
        read -p "Chromium is not installed. Would you like to install it? (y/n): " install_choice
        if [ "$install_choice" == "y" ]; then
            echo "Installing Chromium..."
            if sudo apt install chromium-browser -y; then
                echo -e "${green}Chromium has been installed.${reset}" | tee -a "$apps_logging"
            else
                echo -e "${red}Failed to install Chromium.${reset}" | tee -a "$apps_logging"
            fi
        else
            echo "Chromium will not be installed."
        fi
    fi
}

####################################################################################################

main() {
    # Get user's browser choice
    update
    local choice
    choice=$(browser)
    
    case "$choice" in
        1)
            install_firefox
            if command -v google-chrome-stable &> /dev/null || command -v chromium-browser &> /dev/null; then
                read -p "Firefox is now installed. Do you want to uninstall Google Chrome and Chromium if they are installed? (y/n): " uninstall_choice
                if [ "$uninstall_choice" == "y" ]; then
                    command -v google-chrome-stable &> /dev/null && if sudo apt remove google-chrome-stable -y; then
                        echo -e "${green}Google Chrome has been uninstalled.${reset}" | tee -a "$apps_logging"
                    else
                        echo -e "${red}Failed to uninstall Google Chrome.${reset}" | tee -a "$apps_logging"
                    fi
                    command -v chromium-browser &> /dev/null && if sudo apt remove chromium-browser -y; then
                        echo -e "${green}Chromium has been uninstalled.${reset}" | tee -a "$apps_logging"
                    else
                        echo -e "${red}Failed to uninstall Chromium.${reset}" | tee -a "$apps_logging"
                    fi
                fi
            fi
        ;;
        2)
            install_google_chrome
            if command -v firefox &> /dev/null || command -v chromium-browser &> /dev/null; then
                read -p "Google Chrome is now installed. Do you want to uninstall Firefox and Chromium if they are installed? (y/n): " uninstall_choice
                if [ "$uninstall_choice" == "y" ]; then
                    command -v firefox &> /dev/null && if sudo apt remove firefox -y; then
                        echo -e "${green}Firefox has been uninstalled.${reset}" | tee -a "$apps_logging"
                    else
                        echo -e "${red}Failed to uninstall Firefox.${reset}" | tee -a "$apps_logging"
                    fi
                    command -v chromium-browser &> /dev/null && if sudo apt remove chromium-browser -y; then
                        echo -e "${green}Chromium has been uninstalled.${reset}" | tee -a "$apps_logging"
                    else
                        echo -e "${red}Failed to uninstall Chromium.${reset}" | tee -a "$apps_logging"
                    fi
                fi
            fi
        ;;
        3)
            install_chromium
            if command -v firefox &> /dev/null || command -v google-chrome-stable &> /dev/null; then
                read -p "Chromium is now installed. Do you want to uninstall Firefox and Google Chrome if they are installed? (y/n): " uninstall_choice
                if [ "$uninstall_choice" == "y" ]; then
                    command -v firefox &> /dev/null && if sudo apt remove firefox -y; then
                        echo -e "${green}Firefox has been uninstalled.${reset}" | tee -a "$apps_logging"
                    else
                        echo -e "${red}Failed to uninstall Firefox.${reset}" | tee -a "$apps_logging"
                    fi
                    command -v google-chrome-stable &> /dev/null && if sudo apt remove google-chrome-stable -y; then
                        echo -e "${green}Google Chrome has been uninstalled.${reset}" | tee -a "$apps_logging"
                    else
                        echo -e "${red}Failed to uninstall Google Chrome.${reset}" | tee -a "$apps_logging"
                    fi
                fi
            fi
        ;;
    esac
}

####################################################################################################

main
