#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

if [ ! -f "/home/$USER/Linux/century/copies/login.defs.bak" ]; then
    echo -e "${blue} Copying ufw/sysctl.conf...${reset}"
    if sudo cp "/etc/login.defs" "/home/$SUDO_USER/Linux/century/copies/login.defs.bak"; then
        echo -e "${green} Successfully copied login.defs${reset}" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    else
        echo -e "${red} Error: Failed to copy login.defs${reset}" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
        return 1  # Indicate failure by returning a non-zero exit code
    fi
fi


echo -e "${blue} Setting password policy...${reset}"
sudo cp "/home/$SUDO_USER/Linux/century/hardened/login.defs" "/etc/login.defs"

# Validation: Compare the files
if diff -q "/home/$SUDO_USER/Linux/century/hardened/login.defs" "/etc/login.defs" > /dev/null; then
    echo -e "${green} Password policy successfully set and validated${reset}" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
else
    echo -e "${red} Error: Validation failed. The applied login.defs does not match the expected content${reset}" | tee -a "/home/$SUDO_USER/Linux/century/logging/logging.txt"
    return 1  # Indicate failure by returning a non-zero exit code
fi

line_number=6
new_content="0"
file="status.txt"

sed -i "${line_number}s/.*/$new_content/" "$file"

exit 0