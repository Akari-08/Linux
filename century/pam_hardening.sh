#!/bin/bash

source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

PAM_files=("common-account" "common-auth" "common-session" "common-password" "chpasswd" "cron" "sources.list" "sudoers" "sshd_config" "sysctl.conf")

############################################################################################################

echo ""
echo -e "${blue}Hardening PAM...${reset}"
echo ""

for i in "${PAM_files[@]}"
do
    if [ ! "$(diff -q /home/$USER/Linux/century/baselining/pam.d/$i /etc/pam.d/$i)" ];then
        read -p "$i is not the same as the exemplar. Would you like to replace it? [y/n]: " response
        if [ "$response" == "y" ];then
            echo -e "${blue}Backing up $i to /home/$USER/Linux/century/copies/$i...${reset}"
            logging_command "cp /etc/pam.d/$i /home/$USER/Linux/century/copies/$i" "Successfully backed up $i to /home/$USER/Linux/century/copies/$i" "Error: Failed to back up $i to /home/$USER/Linux/century/copies/$i" "logging"
            echo -e "${blue}Replacing $i with the baseline...${reset}"
            logging_command "cp /home/$USER/Linux/century/baselining/pam.d/$i /etc/pam.d/$i" "Successfully replaced $i with the baseline." "Error: Failed to replace $i with the baseline." "logging"
        else
            echo "Skipping replacing $i."
        fi
    fi
done

read -p "Change owner to root and set proper permissions for PAM? [y/n]: " response
if [ "$response" == "y" ];then
    echo -e "${blue}Changing owner to root...${reset}"
    logging_command "chown root:root /etc/pam.d/*" "Successfully changed owner to root for all PAM files." "Error: Failed to change owner to root for all PAM files." "logging"
    echo -e "${blue}Setting proper permissions for PAM...${reset}"
    logging_command "chmod 644 /etc/pam.d/*" "Successfully set proper permissions for all PAM files." "Error: Failed to set proper permissions for all PAM files." "logging"
else
    echo "Skipping changing owner to root and setting proper permissions for PAM."
fi

read -p "Would you like to harden common-auth? (y/n) " commonauth
if [ "$commonauth" == "y" ]; then
    # Define the target file
    TARGET_FILE="/etc/pam.d/common-auth"
    WORD_TO_REMOVE="nullok"

    # Check if the file exists
    if [ ! -f "$TARGET_FILE" ]; then
        echo "Error: File '$TARGET_FILE' not found!"
        exit 1
    fi

    # Remove the specified word from the file
    sed -i "s/\b$WORD_TO_REMOVE\b//g" "$TARGET_FILE"

    # Optionally, you can also remove extra whitespace that may be left behind
    sed -i 's/  */ /g; s/^ //; s/ $//' "$TARGET_FILE"

    echo "Word '$WORD_TO_REMOVE' removed from '$TARGET_FILE'."
fi

status_success 12

exit 0
