#/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

if [ ! -f "/home/$SUDO_USER/Linux/century/copies/sysctl.conf.bak" ]; then
    echo -e "${blue} Copying sysctl.conf...${reset}"
    logging_command "sudo cp /etc/sysctl.conf /home/$SUDO_USER/Linux/century/copies/sysctl.conf.bak" "Successfully copied sysctl.conf" "Error: Failed to copy sysctl.conf" "logging"
fi

echo -e "${blue} Hardening sysctl.conf...${reset}"
sudo cp "/home/$SUDO_USER/Linux/century/hardened/sysctl.conf" "/etc/sysctl.conf"

logging_command "sudo sysctl -p" "Successfully ran sudo sysctl -p" "Error: Failed to run sudo sysctl -p" "logging"

status_success 14

exit 0
