#!/bin/bash
source common.sh

set -uo pipefail
trap 's=$?; echo "$0: Error on line "$LINENO": $BASH_COMMAND"; exit $s' ERR
IFS=$'\n\t'

green="\e[92m"
red="\e[91m"
blue="\e[34m"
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

reinstall_install_ufw() {
    if command -v ufw &> /dev/null; then
        read -rp "Would you like to reinstall UFW? (y/n):" reinstall
        if [ "$reinstall" == "y" ]; then
            color_echo "$blue" "Updating..."
            if sudo apt update; then
                color_echo "$green" "Successfully updated" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                color_echo "$blue" "Purging UFW..."
                logging_command "sudo apt purge -y ufw" "Successfully purged UFW" "Error: Failed to purge UFW" "logging"
                color_echo "$blue" "Reinstalling UFW..."
                logging_command "sudo apt install -y ufw" "Successfully reinstalled UFW" "Error: Failed to reinstall UFW" "logging"
            else
                color_echo "$red" "Failed to update" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                return 1
            fi
        fi
    else
        read -rp "Would you like to install UFW? (y/n):" install
        if [ "$install" == "y" ]; then
            color_echo "$blue" "Updating..."
            logging_command "sudo apt update" "Successfully updated" "Error: Failed to update" "logging"
            color_echo "$blue" "Installing UFW..."
            logging_command "sudo apt install -y ufw" "Successfully installed UFW" "Error: Failed to install UFW" "logging"
        fi
    fi
}

####################################################################################################

disable_enable() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Disabling UFW..."
        logging_command "sudo ufw disable" "Successfully disabled UFW" "Error: Failed to disable UFW" "logging"
        color_echo "$blue" "Enabling UFW..."
        logging_command "sudo ufw enable" "Successfully enabled UFW" "Error: Failed to enable UFW" "logging"
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

traffic() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Denying incoming traffic by default..."
        logging_command "sudo ufw default deny incoming" "Successfully denied incoming traffic by default" "Error: Failed to deny incoming traffic by default" "logging"
        color_echo "$blue" "Allowing outgoing traffic by default..."
        logging_command "sudo ufw default allow outgoing" "Successfully allowed outgoing traffic by default" "Error: Failed to allow outgoing traffic by default" "logging"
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

allow_port() {
    if command -v ufw &> /dev/null; then
        while true; do
            read -rp "Enter the port number to ALLOW a custom service: (q to quit)" allow_port
            if [ "$allow_port" == "q" ]; then
                break
            fi
            if [[ "$allow_port" =~ ^[0-9]+$ ]]; then
                logging_command "sudo ufw allow "$allow_port"/tcp" "Successfully allowed port $allow_port" "Error: Failed to allow port $allow_port" "logging"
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
            read -rp "Enter the port number to DENY a custom service: (q to quit)" deny_port
            if [ "$deny_port" == "q" ]; then
                break
            fi
            if [[ "$deny_port" =~ ^[0-9]+$ ]]; then
                logging_command "sudo ufw deny "$deny_port"/tcp" "Successfully denied port $deny_port" "Error: Failed to deny port $deny_port" "logging"
            else
                echo "Invalid port number. Please enter a valid port number."
            fi
        done
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

# Deny common insecure ports (from bigBrainStrat)
deny_insecure_ports() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Denying commonly insecure ports..."
        
        # Deny telnet
        logging_command "sudo ufw deny telnet" "Successfully denied telnet" "Error: Failed to deny telnet" "logging"
        
        # Deny NFS (2049)
        logging_command "sudo ufw deny 2049" "Successfully denied NFS port 2049" "Error: Failed to deny NFS port" "logging"
        
        # Deny printer service (515)
        logging_command "sudo ufw deny 515" "Successfully denied printer port 515" "Error: Failed to deny printer port" "logging"
        
        # Deny rpc/portmapper (111)
        logging_command "sudo ufw deny 111" "Successfully denied RPC port 111" "Error: Failed to deny RPC port" "logging"
        
        # Deny common malicious port (1337)
        logging_command "sudo ufw deny 1337" "Successfully denied port 1337" "Error: Failed to deny port 1337" "logging"
        
        color_echo "$green" "Insecure ports denied successfully"
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

# Limit SSH access to prevent brute force (from bigBrainStrat)
limit_ssh() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Limiting SSH connections to prevent brute force..."
        logging_command "sudo ufw limit 22/tcp" "Successfully limited SSH connections" "Error: Failed to limit SSH" "logging"
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

reload() {
    color_echo "$blue" "Reloading UFW..."
    logging_command "sudo ufw reload" "Successfully reloaded UFW" "Error: Failed to reload UFW" "logging"
}

####################################################################################################

logging() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Enabling logging of dropped packets..."
        logging_command "sudo ufw logging on" "Successfully enabled logging" "Error: Failed to enable logging" "logging"
        logging_command "sudo ufw logging HIGH" "Successfully changed UFW logging to HIGH" "Error: Failed to change UFW logging to HIGH" "logging"
    else
        echo "UFW is not installed."
    fi
}

####################################################################################################

edit_ufw_sysctl() {
    sudo nano /etc/ufw/sysctl.conf
}

# ####################################################################################################

copy_ufw_sysctl() {
    if [ ! -f "/home/$SUDO_USER/Linux/century/copies/ufw_sysctl.conf" ]; then
        color_echo "$blue" "Copying ufw/sysctl.conf..."
        logging_command "sudo cp /etc/ufw/sysctl.conf /home/$SUDO_USER/Linux/century/copies/ufw_sysctl.conf" "Successfully copied ufw_sysctl.conf" "Error: Failed to copy ufw_sysctl.conf" "logging"
    fi
}

###################################################################################################

echo
UFW_status
reinstall_install_ufw
disable_enable
copy_ufw_sysctl
traffic
deny_insecure_ports
limit_ssh
logging
reload
allow_port
deny_ports
reload
UFW_status

status_success 4

exit 0



