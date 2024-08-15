#!/bin/bash

# File containing the list of apps to be removed
APPS_FILE="lists/malicious_apps.txt"

green="\e[92m"
red="\e[91m"
blue="\e[94m"
white="\e[37m"
reset="\e[0m"

# Check if the file exists
if [ ! -f "$APPS_FILE" ]; then
    echo "File $APPS_FILE does not exist."
    exit 1
fi

# Loop through each line in the file
while IFS= read -r app
do
    # Check if the app is installed
    if dpkg-query -W -f='${Status}' "$app" 2>/dev/null | grep -q "install ok installed"; then
        # Ask the user if they want to remove the app
        read -p "Do you want to remove $app? (y/n): " choice
        case "$choice" in
            y|Y )
                echo "Removing $app..."
                if sudo apt-get remove --purge -y "$app"; then
                    echo "$app has been removed." | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                else
                    echo -e "${red}Failed to remove $app." | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
                fi
            ;;
            * )
                echo "Skipping $app."
            ;;
        esac
    else
        echo "$app is not installed."
    fi
done < "$APPS_FILE"

# Optionally, clean up any unused dependencies
sudo apt-get autoremove -y

# Clean up the package cache
sudo apt-get clean

line_number=1
new_content="0"
file="status.txt"

sed -i "${line_number}s/.*/$new_content/" "$file"

echo -e "${green}Hacking tools have been removed." | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"
exit 0
