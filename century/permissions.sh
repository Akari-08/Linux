#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

############################################################################################################

echo ""
echo -e "${blue}Setting system file permissions...${reset}"
echo ""

chmod 644 /etc/passwd
chmod 600 /etc/passwd-
chmod 640 /etc/shadow
chmod 600 /etc/shadow-
chmod 644 /etc/group
chmod 600 /etc/group-
chmod 640 /etc/gshadow
chmod 600 /etc/gshadow-
chmod 750 /etc/gshadow.d
chmod 750 /etc/gshadow.d/
chmod 750 /etc/sudoers.d
chmod 750 /etc/sudoers.d/
chmod 440 /etc/sudoers
chmod 440 /etc/sudoers-
chmod 600 /etc/group-
chmod 750 /etc/gshadow.d/
chmod 750 /etc/gshadow.d
chmod 640 /etc/gshadow
chmod 600 /etc/gshadow-
chmod 750 /etc/sudoers.d
chmod 750 /etc/sudoers.d/
chmod 440 /etc/sudoers
chmod 440 /etc/sudoers-

chattr -i /etc/passwd
chattr -i /etc/passwd-
chattr -i /etc/shadow
chattr -i /etc/shadow-
chattr -i /etc/group
chattr -i /etc/group-
chattr -i /etc/gshadow
chattr -i /etc/gshadow-
chattr -i /etc/gshadow.d
chattr -i /etc/gshadow.d/
chattr -i /etc/sudoers.d
chattr -i /etc/sudoers.d/
chattr -i /etc/sudoers
chattr -i /etc/sudoers-
chattr -i /etc/group-
chattr -i /etc/gshadow.d/
chattr -i /etc/gshadow.d
chattr -i /etc/gshadow
chattr -i /etc/gshadow-
chattr -i /etc/sudoers.d
chattr -i /etc/sudoers.d/
chattr -i /etc/sudoers
chattr -i /etc/sudoers-

############################################################################################################

sys_files=(
    "/etc/passwd"
    "/etc/passwd-"
    "/etc/group"
    "/etc/group-"
    "/etc/shadow"
    "/etc/shadow-"
    "/etc/gshadow"
    "/etc/gshadow-"
)


read -p "Would you like to set up proper owner and file permissions for the above files? [y/n]: " response1
if [[ $response1 == "y" ]]; then
    echo -e "${blue}Changing owner and group for all passwd and group file to root...${reset}"
    logging_command "chown root:root /etc/passwd /etc/passwd- /etc/group /etc/group-" "Successfully changed owner and group for passwd and group files to root!" "Error: Failed to change owner and group for passwd and group files to root!" "logging"
    echo -e "${blue}Changing owner and group for all shadow files to root and shadow...${reset}"
    logging_command "chown root:shadow /etc/shadow /etc/shadow- /etc/gshadow /etc/gshadow-" "Successfully changed owner and group for shadow files to root and shadow!" "Error: Failed to change owner and group for shadow files to root and shadow!" "logging"
    echo -e "${blue}Setting shadow files' permissions to 0000...${reset}"
    logging_command "chmod 0000 /etc/shadow /etc/shadow- /etc/gshadow /etc/gshadow-" "Shadow files' permissions set to 0000!" "Error: Failed to set shadow files' permissions to 0000!" "logging"
    echo -e "${blue}setting permissions to 644...${reset}"
    logging_command "chmod 644 /etc/passwd /etc/passwd- /etc/group /etc/group-" "Files' permissions set to 644!" "Error: Failed to set files' permissions to 644!" "logging"
    
    echo ""
    echo -e "${blue}############################################${reset}"
    echo ""
    ls -l "${sys_files[@]}"
    echo ""
    echo -e "${blue}############################################${reset}"
    echo ""
    fi
    echo -e "${green}Done configuring file permissions${reset}" | tee -a "home/$USER/Linux/century/logs/logging.txt"
else
    echo -e "${blue}Skipping this section${reset}"
fi

status_success 3

exit 0
