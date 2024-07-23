#!/bin/bash

# ! modular layout
# 1 - backup
# 2 - install/reinstall/purge --> disable/enable
# 3 - add/remove things (ports,ip addresses, settings, logging) -- based off of critical services
# 4 - status

# TODO dont do it if you dont need it
# TODO add "SUCCESSFUL" "FAILED" "DONE SUCCESFULLY" AND "NOT TRIED" and its based off of results not attempts

# enable/disable service

####################################################################################################

set -uo pipefail
trap 's=$?; echo "$0: Error on line "$LINENO": $BASH_COMMAND"; exit $s' ERR # skipcq: SH-2154
IFS=$'\n\t'

green="\e[92m"
red="\e[91m"
blue="\e[94m"
white="\e[37m"
reset="\e[0m"

####################################################################################################

# Function to display error messages
error() {
    echo "Error: $1" >&2
    exit 1
}

####################################################################################################

# Function to display colored text
color_echo() {
    local color="$1"
    shift
    echo -e "${color}$@${reset}"
}

####################################################################################################

separator() {
    echo
    color_echo "$blue" "##############################################"
    echo
}

####################################################################################################

reinstall_install_ufw() {
    if command -v ufw &> /dev/null; then
        read -rp "Would you like to reinstall UFW? (y/n):" reinstall
        if [ "$reinstall" == "y" ]; then
            color_echo "$blue" "Updating..."
            if sudo apt update; then
                color_echo "$green" "Successfully updated" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                echo "$(date +%T): sudo apt update succeeded" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                color_echo "$blue" "Purging UFW..."
                if sudo apt purge -y ufw; then
                    color_echo "$green" "Successfully purged UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                    echo "$(date +%T): sudo apt purge -y ufw succeeded" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                else
                    color_echo "$red" "Failed to purge UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                    echo "$(date +%T): sudo apt purge -y ufw failed" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                    return 1
                fi
                color_echo "$blue" "Reinstalling UFW..."
                if sudo apt install -y ufw; then
                    color_echo "$green" "Successfully reinstalled UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                    echo "$(date +%T): sudo apt install -y ufw succeeded" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                else
                    color_echo "$red" "Failed to reinstall UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                    echo "$(date +%T): sudo apt install -y ufw failed" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                    return 1
                fi
            else
                color_echo "$red" "Failed to update" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                echo "$(date +%T): sudo apt update failed" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                return 1
            fi
        fi
    else
        read -rp "Would you like to install UFW? (y/n):" install
        if [ "$install" == "y" ]; then
            color_echo "$blue" "Updating..."
            if sudo apt update; then
                color_echo "$green" "Successfully updated" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                echo "$(date +%T): sudo apt update succeeded" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            else
                color_echo "$red" "Failed to update" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                echo "$(date +%T): sudo apt update failed" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            fi
            color_echo "$blue" "Installing UFW..."
            if sudo apt install -y ufw; then
                color_echo "$green" "Successfully installed UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                echo "$(date +%T): sudo apt install -y ufw succeeded" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            else
                color_echo "$red" "Failed to install UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                echo "$(date +%T): sudo apt install -y ufw failed" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            fi
        fi
    fi
}

####################################################################################################

disable_enable() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Disabling UFW..."
        if sudo ufw disable; then
            color_echo "$green" "Successfully disabled UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            echo "$(date +%T): sudo ufw disable succeeded" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        else
            color_echo "$red" "Failed to disable UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            echo "$(date +%T): sudo ufw disable failed" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            return 1
        fi
        color_echo "$blue" "Enabling UFW..."
        if sudo ufw enable; then
            color_echo "$green" "Successfully enabled UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            echo "$(date +%T): sudo ufw enable succeeded" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        else
            color_echo "$red" "Failed to enable UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            echo "$(date +%T): sudo ufw enable failed" >> "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            return 1
        fi
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

traffic() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Denying incoming traffic by default..."
        if sudo ufw default deny incoming; then
            color_echo "$green" "Successfully denied incoming traffic by default" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            echo "$(date +%T): sudo ufw default deny incoming succeeded" >> "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        else
            color_echo "$red" "Failed to deny incoming traffic by default" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            echo "$(date +%T): sudo ufw default deny incoming failed" >> "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            return 1
        fi
        color_echo "$blue" "Allowing outgoing traffic by default..."
        if sudo ufw default allow outgoing; then
            color_echo "$green" "Successfully allowed outgoing traffic by default" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            echo "$(date +%T): sudo ufw default allow outgoing succeeded" >> "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        else
            color_echo "$red" "Failed to allow outgoing traffic by default" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            echo "$(date +%T): sudo ufw default allow outgoing failed" >> "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            return 1
        fi
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

UFW_status() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Basic status of UFW..."
        color_echo "$blue" "####################################################################################################"
        sudo ufw status
        color_echo "$blue" "####################################################################################################"
        color_echo "$blue" "Verbose status of UFW..."
        color_echo "$blue" "####################################################################################################"
        sudo ufw status verbose
        color_echo "$blue" "####################################################################################################"
    fi
}

####################################################################################################

reload() {
    color_echo "$blue" "Reloading UFW..."
    current_time=$(date +"%H:%M:%S")
    if sudo ufw reload; then
        color_echo "$green" "[$current_time] Successfully reloaded UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    else
        color_echo "$red" "[$current_time] Error: Failed to reload UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    fi
}


####################################################################################################

allow_port() {
    if command -v ufw &> /dev/null; then
        read -rp "Please enter the port number you want to allow: " port_number
        if [ -z "$port_number" ]; then
            error "Port number cannot be empty."
        fi
        color_echo "$blue" "Allowing port $port_number..."
        if sudo ufw allow "$port_number"; then
            color_echo "$green" "Successfully allowed port $port_number" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            echo "$(date +%T): sudo ufw allow $port_number succeeded" >> "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        else
            color_echo "$red" "Failed to allow port $port_number" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            echo "$(date +%T): sudo ufw allow $port_number failed" >> "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            return 1
        fi
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

block_port() {
    if command -v ufw &> /dev/null; then
        read -rp "Please enter the port number you want to block: " port_number
        if [ -z "$port_number" ]; then
            error "Port number cannot be empty."
        fi
        color_echo "$blue" "Blocking port $port_number..."
        if sudo ufw deny "$port_number"; then
            color_echo "$green" "Successfully blocked port $port_number" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            echo "$(date +%T): sudo ufw deny $port_number succeeded" >> "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        else
            color_echo "$red" "Failed to block port $port_number" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            echo "$(date +%T): sudo ufw deny $port_number failed" >> "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            return 1
        fi
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

enable_logging() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Enabling UFW logging..."
        if sudo ufw logging on; then
            color_echo "$green" "Successfully enabled UFW logging" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            echo "$(date +%T): sudo ufw logging on succeeded" >> "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        else
            color_echo "$red" "Failed to enable UFW logging" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            echo "$(date +%T): sudo ufw logging on failed" >> "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            return 1
        fi
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

show_logging_status() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "UFW logging status..."
        sudo ufw status verbose | grep "Logging" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

separator

echo
echo -e "\e[34m---------------------------------------------------------------------------------------------------------\e[00m"
echo -e "\e[93m[+]\e[00m ufw.sh - SELECT THE DESIRED OPTION"
echo -e "\e[34m---------------------------------------------------------------------------------------------------------\e[00m"
echo
echo "1. Backup UFW configuration"
echo "2. UFW status"
echo "3. Reinstall/Install UFW"
echo "4. Disable/enable UFW"
echo "5. Default traffic (Deny Incoming / Allow outgoing)"
echo "6. Allow a custom port"
echo "7. Deny a custom port"
echo "8. Enable logging and set to HIGH"
echo "9. Edit /etc/ufw/sysctl.conf"
echo "10. Reload UFW"
echo "11. Automatically configure UFW"
echo "12. exit"

read choice

echo

PS3="Please select an option: "
options=("Reinstall/Install UFW" "Disable/Enable UFW" "Setup Traffic Rules" "UFW Status" "Allow Port" "Block Port" "Enable Logging" "Show Logging Status" "Quit")

select opt in "${options[@]}"
do
    case $opt in
        "Reinstall/Install UFW")
            reinstall_install_ufw
            separator
        ;;
        "Disable/Enable UFW")
            disable_enable
            separator
        ;;
        "Setup Traffic Rules")
            traffic
            separator
        ;;
        "UFW Status")
            UFW_status
            separator
        ;;
        "Allow Port")
            allow_port
            separator
        ;;
        "Block Port")
            block_port
            separator
        ;;
        "Enable Logging")
            enable_logging
            separator
        ;;
        "Show Logging Status")
            show_logging_status
            separator
        ;;
        "Quit")
            break
        ;;
        *) echo "Invalid option $REPLY";;
    esac
done

separator
