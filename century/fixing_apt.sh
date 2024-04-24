#!/bin/bash
source common.sh
# THIS ONLY WORKS FOR UBUNTU 22.04 (I think since it uses jammy)

# TODO double check and fix the sudo stuff

################################################################################################################################

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Please run it with sudo." >&2
    exit 1
fi

# Initialze colours and reset
green="\e[92m"
red="\e[91m"
blue="\e[94m"
white="\e[37m"
reset="\e[0m"

# Location of source files for apt
sources_list="/etc/apt/sources.list"
copy_sources_list="/home/$SUDO_USER/Linux/century/copies/sources.list"
hardened="$HOME/$SCRIPT_NAME/hardened/sources.list"
url="https://packages.ubuntu.com/search?keywords=apt"

####################################################################################################

# Add repositories
add_repo() {
    echo "Adding repositories..."
    if sudo add-apt-repository main
    then
        echo -e "${green}Added main repository${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    else
        echo -e "${red}Failed to add main repository${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    fi
    if sudo add-apt-repository universe
    then
        echo -e "${green}Added universe repository${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    else
        echo -e "${red}Failed to add universe repository${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    fi
    if sudo add-apt-repository multiverse
    then
        echo -e "${green}Added multiverse repository${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    else
        echo -e "${red}Failed to add multiverse repository${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    fi
    if sudo add-apt-repository restricted
    then
        echo -e "${green}Added restricted repository${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    else
        echo -e "${red}Failed to add restricted repository${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
        return `1
    fi
}

####################################################################################################

# Clear package cache
clear_package_cache() {
    if sudo apt clean
    then
        echo -e "${green}Cleared package cache${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    else
        echo -e "${red}Failed to clear package cache${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
        return `1
    fi
}

####################################################################################################

# Replace sources.list
replace_sources_list() {
    echo "Replacing sources.list..."
    if sudo cp "$hardened" "$sources_list"
    then
        echo -e "${green}Replaced sources.list${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    else
        echo -e "${red}Failed to replace sources.list${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
        return `1
    fi
}

####################################################################################################

# If the update fails
failed() {
    echo -e "${red}Apt update failed. Fixing...${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
}

# If the update is successful
success() {
    echo ""
    echo -e "${green}Apt update successful${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    exit 0
}

####################################################################################################

# Function to check repository configuration
check_repository_configuration() {
    if [ -e "$sources_list" ] && grep -q '^deb ' "$sources_list"; then
        echo -e "${green}Repository configuration seems correct${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
        return 0  # Repository configuration seems correct
    else
        echo -e "${red}Repository configuration is missing or incorrect${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
        return 1  # Repository configuration is missing or incorrect
    fi
}

####################################################################################################

fix_apt_commands() {
    if sudo apt update --fix-missing --fix-dependencies --fix-broken
    then
        echo -e "${green}Ran --fix-missing apt command${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    else
        echo -e "${red}Failed to run --fix-missing apt command${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    fi
    if sudo dpkg --configure -a
    then
        echo -e "${green}Ran dpkg --configure -a${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    else
        echo -e "${red}Failed to run dpkg --configure -a${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    fi
    if sudo apt-get install -f
    then
        echo -e "${green}Ran apt-get install -f${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
    else
        echo -e "${red}Failed to run apt-get install -f${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
        return `1
    fi
}

####################################################################################################

cat_sources_list() {
    echo -e "${blue}####################################################################################################${reset}"
    while IFS= read -r line; do
        if [[ $line =~ ^\ *# ]]; then
            echo -e "\e[38;5;245m$line${reset}"
        else
            echo "$line"
        fi
    done < "$sources_list"
    echo -e "${blue}####################################################################################################${reset}"
}

####################################################################################################

copy_sources_list() {
    if [ ! -f "$copy_sources_list" ]; then
        echo "Copying..."
        if sudo cp "$sources_list" "$copy_sources_list"; then
            echo -e "${green}Copied sources.list${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
        else
            echo -e "${red}Failed to copy sources.list${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/logging.txt
            return 1  # Indicate failure by returning a non-zero exit code
        fi
    fi
}

####################################################################################################

clear
copy_sources_list

main() {
    while true; do
        echo
        echo -e "\e[34m---------------------------------------------------------------------------------------------------------\e[00m"
        echo -e "\e[93m[+]\e[00m fixing_apt.sh - SELECT THE DESIRED OPTION"
        echo -e "\e[34m---------------------------------------------------------------------------------------------------------\e[00m"
        echo ""
        echo "1. Update apt"
        echo "2. Add repositories"
        echo "3. Replace sources.list"
        echo "4. Clear package cache"
        echo "5. Check repository configuration"
        echo "6. Fix apt commands"
        echo "7. Cat sources.list"
        echo "8. Exit"
        echo
        
        read choice
        
        echo
        
        case $choice in
            
            1)
                if sudo apt update
                then
                    success
                else
                    failed
                fi
            ;;
            2)
                add_repo
            ;;
            3)
                replace_sources_list
            ;;
            4)
                clear_package_cache
            ;;
            5)
                check_repository_configuration
            ;;
            6)
                fix_apt_commands
            ;;
            7)
                cat_sources_list
            ;;
            8)
                exit 0
            ;;
            *)
                echo "Invalid option. Please select a valid option."
            ;;
        esac
    done
}

main

