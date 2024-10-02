#/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

if [ ! -f "/home/$SUDO_USER/Linux/century/copies/sshd_config.bak" ]; then
    echo -e "${blue} Copying pwquality...${reset}"
    logging_command "sudo cp /etc/ssh/sshd_config /home/$SUDO_USER/Linux/century/copies/sshd_config.bak" "Successfully copied sshd_config" "Error: Failed to copy sshd_config" "logging"
fi

echo -e "${blue} Hardening sshd_config...${reset}"
sudo cp "/home/$SUDO_USER/Linux/century/hardened/sshd_config" "/etc/ssh/sshd_config"

status_success 13

exit 0
