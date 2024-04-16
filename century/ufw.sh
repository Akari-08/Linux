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
trap 's=$?; echo "$0: Error on line "$LINENO": $BASH_COMMAND"; exit $s' ERR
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

reinstall() {
    if command -v ufw &> /dev/null; then
        read -rp "Would you like to reinstall UFW? (y/n):" reinstall
        if [ "$reinstall" == "y" ]; then
            color_echo "$blue" "Updating..."
            if sudo apt update; then 
                color_echo "$green" "Successfully updated" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                color_echo "$blue" "Purging UFW..."
                if sudo apt purge -y ufw; then
                    color_echo "$green" "Successfully purged UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                else
                    color_echo "$red" "Failed to purge UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                    return 1
                fi
                color_echo "$blue" "Reinstalling UFW..."
                if sudo apt install -y ufw
                then
                    color_echo "$green" "Successfully reinstalled UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                else
                    color_echo "$red" "Failed to reinstall UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                    return 1
                fi
            else
                color_echo "$red" "Failed to update" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                return 1
            fi
        fi
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

install() {
    read -rp "Would you like to install UFW? (y/n):" install
    if [ "$install" == "y" ]; then
        color_echo "$blue" "Updating..."
        if sudo apt update; then 
            color_echo "$green" "Successfully updated" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        else
            color_echo "$red" "Failed to update" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        fi
        color_echo "$blue" "Installing UFW..."
        if sudo apt install -y ufw; then
            color_echo "$green" "Successfully installed UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        else
            color_echo "$red" "Failed to install UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        fi
    fi
}

####################################################################################################

disable_enable() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Disabling UFW..."
        if sudo ufw disable; then
            color_echo "$green" "Successfully disabled UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        else
            color_echo "$red" "Failed to disable UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            return 1
        fi
        color_echo "$blue" "Enabling UFW..."
        if sudo ufw enable; then
            color_echo "$green" "Successfully enabled UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        else
            color_echo "$red" "Failed to enable UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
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
        else
            color_echo "$red" "Failed to deny incoming traffic by default" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            return 1
        fi
        color_echo "$blue" "Allowing outgoing traffic by default..."
        if sudo ufw default allow outgoing; then
            color_echo "$green" "Successfully allowed outgoing traffic by default" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        else
            color_echo "$red" "Failed to allow outgoing traffic by default" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            return 1
        fi
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

basic_status() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Basic status of UFW..."
        color_echo "$blue" "####################################################################################################" 
        sudo ufw status
        color_echo "$blue" "####################################################################################################" 
}

####################################################################################################

verbose_status() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Verbose status of UFW..."
        color_echo "$blue" "####################################################################################################"
        sudo ufw status verbose
        color_echo "$blue" "####################################################################################################"
}

####################################################################################################

allow_port() {
    if command -v ufw &> /dev/null; then
        while true; do
            read -rp "Enter the port number to ALLOW a custom service: (CTRL+d to quit)" allow_port
            if [[ "$allow_port" =~ ^[0-9]+$ ]]; then
                if sudo ufw allow "$allow_port"/tcp; then
                    color_echo "$green" "Allowed port $allow_port" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
                else
                    color_echo "$red" "Failed to allow port $allow_port" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
                    return 1
                fi
            else
                echo "Invalid port number. Please enter a valid port number."
            fi
        done
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

deny_ports() {
    if command -v ufw &> /dev/null; then
        while true; do
            read -rp "Enter the port number to DENY a custom service: (CTRL+d to quit)" deny_port
            if [[ "$deny_port" =~ ^[0-9]+$ ]]; then
                if sudo ufw deny "$deny_port"/tcp; then
                    color_echo "$green" "Denied port $deny_port" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
                else
                    color_echo "$red" "Failed to deny port $deny_port" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
                    return 1
                fi
            else
                echo "Invalid port number. Please enter a valid port number."
            fi
        done
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

reload() {
    color_echo "$blue" "Reloading UFW..."
    if sudo ufw reload
    then 
        color_echo "$green" "Successfully reloaded UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    else
        color_echo "$red" "Failed to reload UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    fi
}

####################################################################################################

logging() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Enabling logging of dropped packets..."
        if sudo ufw logging on
        then
            color_echo "$green" "Enable logging of dropped packets" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        else
            color_echo "$red" "Failed to enable logging of dropped packets" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        fi
        color_echo "$blue" "Changing UFW logging to HIGH..."
        if sudo ufw logging HIGH
        then
            color_echo "$green" "Changed UFW logging to HIGH" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        else
            color_echo "$red" "Failed to enable change UFW logging to HIGH" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        fi
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

edit_ufw_sysctl() {
        sudo nano /etc/ufw/sysctl.conf
}

####################################################################################################

copy_user_rules() {
    if [ ! -f "/home/$SUDO_USER/Linux/century/copies/user.rules" ]; then
        color_echo "$blue" "Copying user.rules..."
        if sudo cp "/etc/ufw/user.rules" "/home/$SUDO_USER/Linux/century/copies/user.rules"; then
            color_echo "$green" "Successfully copied user.rules" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        else
            color_echo "$red" "Failed to copy user.rules" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            return 1  # Indicate failure by returning a non-zero exit code
        fi
    fi
}

# ####################################################################################################

copy_ufw_sysctl() {
    if [ ! -f "$copy_sources_list" ]; then
        color_echo "$blue" "Copying ufw/sysctl.conf..."
        if sudo cp "/etc/ufw/sysctl.conf" "/home/$SUDO_USER/Linux/century/copies/ufw_sysctl.conf"; then
            color_echo "$green" "Successfully copied ufw_sysctl.conf" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        else
            color_echo "$red" "Failed to copy ufw_sysctl.conf" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
            return 1  # Indicate failure by returning a non-zero exit code
        fi
    fi
}

####################################################################################################

automatic() {
    color_echo "$blue" "Automatically configuring UFW..."

    copy_user_rules
    copy_ufw_sysctl

    # * Resinstall/Install UFW
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Updating..."
        if sudo apt update; then 
            color_echo "$green" "Successfully updated" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            color_echo "$blue" "Purging UFW..."
            if sudo apt purge -y ufw; then
                color_echo "$green" "Successfully purged UFW" | tee -"a /home/$SUDO_USER/Linux/century/logging/apps.txt"
            else
                color_echo "$red" "Failed to purge UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                return 1
            fi
            color_echo "$blue" "Reinstalling UFW..."
            if sudo apt install -y ufw
            then
                color_echo "$green" "Successfully reinstalled UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            else
                color_echo "$red" "Failed to reinstall UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                return 1
            fi
        else
            color_echo "$red" "Failed to update" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
            return 1
        fi
    else
        color_echo "$blue" "Updating..."
        if sudo apt update; then 
            color_echo "$green" "Successfully updated" | tee -a" /home/$SUDO_USER/Linux/century/logging/apps.txt"
        else
            color_echo "$red" "Failed to update" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        fi
        color_echo "$blue" "Installing UFW..."
        if sudo apt install -y ufw; then
            color_echo "$green" "Successfully installed UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        else
            color_echo "$red" "Failed to install UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        fi
    fi

    # * Disable/Enable UFW
    color_echo "$blue" "Disabling UFW..."
    if sudo ufw disable; then
        color_echo "$green" "Successfully disabled UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
    else
        color_echo "$red" "Failed to disable UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        return 1
    fi
    color_echo "$blue" "Enabling UFW..."
    if sudo ufw enable; then
        color_echo "$green" "Successfully enabled UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
    else
        color_echo "$red" "Failed to enable UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        return 1
    fi

    # * Deny incoming traffic by default
    color_echo "$blue" "Denying incoming traffic by default..."
    if sudo ufw default deny incoming; then
        color_echo "$green" "Successfully denied incoming traffic by default" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    else
        color_echo "$red" "Failed to deny incoming traffic by default" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        return 1
    fi
    color_echo "$blue" "Allowing outgoing traffic by default..."
    if sudo ufw default allow outgoing; then
        color_echo "$green" "Successfully allowed outgoing traffic by default" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    else
        color_echo "$red" "Failed to allow outgoing traffic by default" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        return 1
    fi

    # * Enable logging of dropped packets and set logging level to HIGH
    color_echo "$blue" "Enabling logging of dropped packets..."
    if sudo ufw logging on
    then
        color_echo "$green" "Enable logging of dropped packets" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    else
        color_echo "$red" "Failed to enable logging of dropped packets" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    fi
    color_echo "$blue" "Changing UFW logging to HIGH..."
    if sudo ufw logging HIGH
    then
        color_echo "$green" "Changed UFW logging to HIGH" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    else
        color_echo "$red" "Failed to enable change UFW logging to HIGH" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    fi

    # * Disable/Enable UFW
    color_echo "$blue" "Disabling UFW..."
    if sudo ufw disable; then
        color_echo "$green" "Successfully disabled UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
    else
        color_echo "$red" "Failed to disable UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        return 1
    fi
    color_echo "$blue" "Enabling UFW..."
    if sudo ufw enable; then
        color_echo "$green" "Successfully enabled UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
    else
        color_echo "$red" "Failed to enable UFW" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
        return 1
    fi

    color_echo "$green" "UFW has automatically been configured" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
}

####################################################################################################

clear
copy_user_rules
copy_ufw_sysctl

main() {
    while true; do
        echo 
        echo -e "\e[34m---------------------------------------------------------------------------------------------------------\e[00m"
        echo -e "\e[93m[+]\e[00m ufw.sh - SELECT THE DESIRED OPTION"
        echo -e "\e[34m---------------------------------------------------------------------------------------------------------\e[00m"
        echo
        echo "1. Backup UFW configuration"
        echo "2. Basic UFW status"
        echo "3. Verbose UFW status"
        echo "4. Reinstall UFW"
        echo "5. Install UFW"
        echo "6. Disable/enable UFW"
        echo "7. Default traffic (Deny Incoming / Allow outgoing)"
        echo "8. Allow a custom port"
        echo "9. Deny a custom port"
        echo "10. Enable logging and set to HIGH"
        echo "11. Edit /etc/ufw/sysctl.conf"
        echo "12. Reload UFW"
        echo "13. Automatically configure UFW"
        echo "14. exit"

        read choice

        echo 

        case $choice in 

            1) 
                copy_user_rules
                copy_ufw_sysctl
            ;;

            2)
                basic_status
            ;;

            3)
                verbose_status
            ;;

            4)
                reinstall_ufw
            ;;

            5)
                install_ufw
            ;;

            6)
                disable_enable
            ;;

            7)
                traffic
            ;;

            8)
                allow_port
            ;;

            9)
                deny_ports
            ;;

            10)
                logging
            ;;

            11)
                edit_ufw_sysctl
            ;;

            12)
                reload
            ;;

            13)
                automatic
            ;;

            14)
                exit 0
            ;;

            *) 
                echo "Invalid option. Please try again."
            ;;
        esac
    done
}

main


