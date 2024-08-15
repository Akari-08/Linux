#!/bin/bash

# File containing the list of apps to be removed
APPS_FILE="lists/malicious_apps.txt"

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

# Check if the file exists
if [ ! -f "$APPS_FILE" ]; then
    echo "File $APPS_FILE does not exist."
    exit 1
fi

# Read the file into an array
mapfile -t apps < "$APPS_FILE"

# Loop through each app in the array
for app in "${apps[@]}"; do
    # Trim leading and trailing whitespace
    app=$(echo "$app" | xargs)
    
    # Skip empty lines
    [ -z "$app" ] && continue
    
    # Check if the app is installed
    if dpkg -l | grep -qw "^ii  $app "; then
        # Ask the user if they want to remove the app
        echo -e "Do you want to remove ${blue}$app${reset}? (y/n): \c"
        read -r choice
        case "$choice" in
            y|Y )
                echo "Removing $app..."
                if sudo apt-get remove --purge -y "$app"; then
                    echo -e "${green}$app has been removed.${reset}" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                else
                    echo -e "${red}Failed to remove $app.${reset}" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                fi
            ;;
            * )
                echo "Skipping $app."
            ;;
        esac
    else
        echo "$app is not installed."
    fi
done

echo -e "${blue}Auto removing...${reset}"

# Optionally, clean up any unused dependencies
if sudo apt-get autoremove -y; then
    echo -e "${green}Autoremoved successfully${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/apps.txt
else
    echo -e "${red}Error: Failed to Autoremove${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/apps.txt
    exit 1
fi

echo -e "${blue}Cleaning...${reset}"

# Clean up the package cache
if sudo apt-get clean; then
    echo -e "${green}Cleaned successfully${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/apps.txt
else
    echo -e "${red}Error: Failed to Clean${reset}" | tee -a /home/"$SUDO_USER"/Linux/century/logging/apps.txt
    exit 1
fi

line_number=1
new_content="0"
file="status.txt"

sed -i "${line_number}s/.*/$new_content/" "$file"

echo -e "${green}Hacking tools have been removed.${reset}" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"

exit 0
