#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"


if [ ! -f "/home/$SUDO_USER/Linux/century/copies/login.defs.bak" ]; then
    echo -e "${blue} Copying ufw/sysctl.conf...${reset}"
    logging_command "sudo cp /etc/login.defs /home/$SUDO_USER/Linux/century/copies/login.defs.bak" "Successfully copied login.defs" "Error: Failed to copy login.defs" "logging"
fi

if cat /etc/pam.d/common-password | grep "password requisite pam_cracklib.so retry=3 minlen=8 difok=3 ucredit=-1 lcredit=-1 dcredit=-1 ocredit=-1" > /dev/null; then
    echo -e "${blue} Password policy already set...${reset}"
else
    logging_command "sudo apt install libpam-cracklib -y" "Successfully installed libpam-cracklib" "Error: Failed to install libpam-cracklib" "apps"
fi

echo -e "${blue} Setting password policy...${reset}"
sudo cp "/home/$SUDO_USER/Linux/century/hardened/login.defs" "/etc/login.defs"

# Validation: Compare the files
logging_command "diff -q /home/$SUDO_USER/Linux/century/hardened/login.defs /etc/login.defs" "Password policy successfully set and validated" "Error: Validation failed. The applied login.defs does not match the expected content" "logging"

status_success 8

exit 0