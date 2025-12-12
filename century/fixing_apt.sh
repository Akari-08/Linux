#!/bin/bash
source common.sh
# THIS ONLY WORKS FOR UBUNTU 22.04 (I think since it uses jammy)

# TODO double check and fix the sudo stuff

################################################################################################################################

# if [ "$(id -u)" -ne 0 ]; then
#     echo "This script must be run as root. Please run it with sudo." >&2
#     exit 1
# fi


# Initialze colours and reset
green="\e[92m"
red="\e[91m"
blue="\e[34m"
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
    echo -e "${blue}Adding repositories...${reset}"
    logging_command "sudo add-apt-repository main" "Successfully added main repository" "Error: Failed to add main repository" "logging"
    logging_command "sudo add-apt-repository universe" "Successfully added universe repository" "Error: Failed to add universe repository" "logging"
    logging_command "sudo add-apt-repository multiverse" "Successfully added multiverse repository" "Error: Failed to add multiverse repository" "logging"
    logging_command "sudo add-apt-repository restricted" "Successfully added restricted repository" "Error: Failed to add restricted repository" "logging"
}

####################################################################################################

# Clear package cache
clear_package_cache() {
    echo -e "${blue}Clearing package cache...${reset}"
    logging_command "sudo apt autoclean" "Successfully ran apt autoclean" "Error: Failed to run apt autoclean" "logging"
}

####################################################################################################

# Function to check repository configuration
check_repository_configuration() {
    echo -e "${blue}Checking repository configuration...${reset}"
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
    echo -e "${blue}Fixing apt using commands...${reset}"
    logging_command "sudo apt update --fix-missing" "Successfully ran sudo apt update --fix-missing" "Error: Failed to run sudo apt update --fix-missing" "logging"
    logging_command "sudo apt-get install --fix-broken" "Successfully ran sudo apt-get install --fix-broken" "Error: Failed to run sudo apt-get install --fix-broken" "logging"
    logging_command "sudo dpkg --configure -a" "Successfully ran dpkg --configure -a" "Error: Failed to run dpkg --configure -a" "logging"
    logging_command "sudo apt-get install -f" "Successfully ran apt-get install -f" "Error: Failed to run apt-get install -f" "logging"
}

####################################################################################################

cat_sources_list() {
    echo -e "${blue}####################################################################################################${reset}"
    while IFS= read -r line; do
        if [[ $line =~ ^\ *# ]]; then
            # Extract the leading spaces, the first #, and the rest of the comment
            leading_spaces=$(echo "$line" | sed -r 's/^( *).*$/\1/')
            comment=$(echo "$line" | sed -r 's/^ *#(.*)$/\1/')
            # Print the leading spaces, blue #, and grey comment
            echo -e "${leading_spaces}${blue}#${reset}\e[38;5;245m${comment}${reset}"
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
        logging_command "sudo cp $sources_list $copy_sources_list" "Successfully copied sources.list" "Error: Failed to copy sources.list" "logging"
    fi
}

####################################################################################################


remove_hashtag_deb() {
    logging_command "sudo sed -i '/deb.*http\|http.*deb/s/^#\s*//' /etc/apt/sources.list" "Successfully uncommented sources.list" "Error: Failed to uncomment sources.list" "logging"
}

####################################################################################################


main() {
    echo ""
    echo ""
    echo -e "${blue}Fixing apt...${reset}"
    echo ""
    echo ""
    
    copy_sources_list
    read -p "Would you like to read sources.list? (y/n): " read_sources_list
    if [[ $read_sources_list == "y" ]]; then
        cat_sources_list
    fi
    remove_hashtag_deb
    fix_apt_commands
    #add_repo
    check_repository_configuration
    clear_package_cache
    read -p "Would you like to read sources.list? (y/n): " read_sources_list
    if [[ $read_sources_list == "y" ]]; then
        cat_sources_list
    fi
}

main

status_success 1

echo -e "${green}Finished fixing apt${reset}" | tee -a /home/$(logname)/Linux/century/logging/logging.txt

exit 0

