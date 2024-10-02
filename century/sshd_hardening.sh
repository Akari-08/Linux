#/bin/bash
source common.sh


if [ ! -f "/home/$SUDO_USER/Linux/century/copies/pwquality.conf.bak" ]; then
    echo -e "${blue} Copying pwquality...${reset}"
    logging_command "sudo cp /etc/security/pwquality.conf /home/$SUDO_USER/Linux/century/copies/pwquality.conf.bak" "Successfully copied pwquality.conf" "Error: Failed to copy pwquality.conf" "logging"
fi

