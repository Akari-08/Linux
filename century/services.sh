#!/bin/bash

# File containing the list of services to be removed
SERVICES_FILE="lists/non_critical_services.txt"

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

# Check if the file exists
if [ ! -f "$SERVICES_FILE" ]; then
    echo -e "${red}File $SERVICES_FILE does not exist.${reset}" | tee -a "/home/$USER/Linux/century/logging/services"
    exit 1
fi

# Read the file into an array
mapfile -t services < "$SERVICES_FILE"

echo -e "${blue}Disabling services...${reset}"

# Loop through each app in the array
for service in "${services[@]}"; do
    # Trim leading and trailing whitespace
    service=$(echo "$service" | xargs)
    
    # Skip empty lines
    [ -z "$service" ] && continue
    
    # Check if the service is installed
    if dpkg -l | grep -qw "^ii  $service "; then
        # Ask the user if they want to remove the service
        echo -e "Do you want to remove ${blue}$service${reset}? (y/n): \c"
        read -r choice
        case "$choice" in
            y|Y )
                echo "Removing $service..."
                logging_command "sudo systemctl stop $service" "$service has been stopped" "Error: Failed to stop $service" "services"
                logging_command "sudo systemctl disable $service" "$service has been disabled" "Error: Failed to disable $service" "services"
            ;;
            * )
                echo "Skipping $service."
            ;;
        esac
    else
        echo "$service is not installed."
    fi
done