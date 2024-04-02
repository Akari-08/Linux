#!/bin/bash
source common.sh
# THIS ONLY WORKS FOR UBUNTU 22.04 (I think since it uses jammy)

################################################################################################################################

# Check if running with root privileges
if [ "$EUID" -eq 0 ]; then
    echo "This script does not require root privileges. Please run it as a regular user." >&2
    exit 1
fi

# Initialze colours and reset
green="\e[92m"
red="\e[91m"
reset="\e[0m"

# Location of source files for apt
sources_list="/etc/apt/sources.list"
hardened="$HOME/$SCRIPT_NAME/hardened/sources.list"
url="https://packages.ubuntu.com/search?keywords=apt"

####################################################################################################

# Add repositories
add_repo() {
    echo "Adding repositories..."
    sudo add-apt-repository main && echo -e "${green}Added main repository${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to add main repository${reset}" | tee -a logging/logging.txt
    sudo add-apt-repository universe && echo -e "${green}Added universe repository${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to add universe repository${reset}" | tee -a logging/logging.txt
    sudo add-apt-repository restricted && echo -e "${green}Added restricted repository${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to add restricted repository${reset}" | tee -a logging/logging.txt
    sudo add-apt-repository multiverse && echo -e "${green}Added multiverse repository${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to add multiverse repository${reset}" | tee -a logging/logging.txt
}

####################################################################################################

# Clear package cache
clear_package_cache() {
    sudo apt clean && echo -e "${green}Cleared package cache${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to clear package cache${reset}" | tee -a logging/logging.txt
}

####################################################################################################

# Replace sources.list
replace_sources_list() {
    echo "Replacing sources.list..."
    sudo cp $hardened $sources_list && echo -e "${green}Replaced sources.list${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to replace sources.list${reset}" | tee -a logging/logging.txts
}

####################################################################################################

# If the update fails
failed() {
    echo -e "${red}Apt update failed. Fixing...${reset}" | tee -a logging/logging.txt
}

# If the update is successful
success() {
    echo ""
    echo -e "${green}Apt update successful${reset}" | tee -a logging/logging.txt
    exit 0
}

####################################################################################################

# Function to check repository configuration
check_repository_configuration() {
    if [ -e "$sources_list" ] && grep -q '^deb ' "$sources_list"; then
        return 0  # Repository configuration seems correct
    else
        return 1  # Repository configuration is missing or incorrect
    fi
}

####################################################################################################

fix_apt_commands() {
    sudo apt update --fix-missing --fix-dependencies --fix-broken && echo -e "${green}Ran --fix-missing apt command${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to run --fix-missing apt command${reset}" | tee -a logging/logging.txt
    sudo dpkg --configure -a && echo -e "${green}Ran dpkg --configure -a${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to run dpkg --configure -a${reset}" | tee -a logging/logging.txt
    sudo apt-get install -f && echo -e "${green}Ran apt-get install -f${reset}" | tee -a logging/logging.txt || echo -e "${red}Failed to run apt-get install -f${reset}" | tee -a logging/logging.txt
}

####################################################################################################

main() {
    while true; do
        echo
        echo -e "\e[34m---------------------------------------------------------------------------------------------------------\e[00m"
        echo -e "\e[93m[+]\e[00m SELECT THE DESIRED OPTION"
        echo -e "\e[34m---------------------------------------------------------------------------------------------------------\e[00m"
        echo ""
        echo "1. Update apt"
        echo "2. Add repositories"
        echo "3. Replace sources.list"
        echo "4. Clear package cache"
        echo "5. Check repository configuration"
        echo "6. Fix apt commands"
        echo "7. Try updating again"
        echo "8. Exit"
        echo
        
        read choice
        
        case $choice in
            
            1)
                sudo apt update && success || failed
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
                sudo apt update && success || failed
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

