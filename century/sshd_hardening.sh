#/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

if [ ! -f "/home/$SUDO_USER/Linux/century/copies/sshd_config.bak" ]; then
    echo -e "${blue} Copying ssh...${reset}"
    logging_command "sudo cp /etc/ssh/sshd_config /home/$SUDO_USER/Linux/century/copies/sshd_config.bak" "Successfully copied sshd_config" "Error: Failed to copy sshd_config" "logging"
fi

echo -e "${blue} Hardening sshd_config...${reset}"
sudo cp "/home/$SUDO_USER/Linux/century/hardened/sshd_config" "/etc/ssh/sshd_config"

echo -e "${blue}Setting permissions...${reset}"
logging_command "sudo chmod 644 /etc/ssh/sshd_config /etc/ssh/ssh_config /etc/ssh/moduli /etc/ssh/ssh_import_id" "Successfully set permissions for ssh" "Error: Failed to set permissions for ssh" "logging"

status_success 13

exit 0
