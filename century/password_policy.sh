#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

if [ ! -f "/home/$USER/Linux/century/copies/login.defs.bak" ]; then
    echo -e "${blue} Copying ufw/sysctl.conf...${reset}"
    logging_command "sudo cp /etc/login.defs /home/$USER/Linux/century/copies/login.defs.bak" "Successfully copied login.defs" "Error: Failed to copy login.defs" "logging"
fi


echo -e "${blue} Setting password policy...${reset}"
sudo cp "/home/$USER/Linux/century/hardened/login.defs" "/etc/login.defs"

# Validation: Compare the files
logging_command "diff -q /home/$USER/Linux/century/hardened/login.defs /etc/login.defs" "Password policy successfully set and validated" "Error: Validation failed. The applied login.defs does not match the expected content" "logging"

status_success 6

exit 0