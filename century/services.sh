#!/bin/bash

source common.sh

blue="\e[34m"
reset="\e[0m"

SERVICES_FILE="lists/non_critical_services.txt"

############################################################################################################

echo ""
echo -e "${blue}Stopping non-critical services...${reset}"
echo ""

# Check if the file exists
if [ ! -f "$SERVICES_FILE" ]; then
    echo "File $SERVICES_FILE does not exist."
    exit 1
fi

# Read the file into an array, removing any carriage return characters
mapfile -t services < <(sed 's/\r$//' "$SERVICES_FILE")

for service in "${services[@]}"; do
    if sudo systemctl is-active --quiet "$service"; then
        read -p "Service $service is running. Do you want to stop it? (y/n) " response
        if [ "$response" == "y" ]; then
            echo "Stopping and disabling $service..."
            logging_command "sudo systemctl stop $service" "$service has been stopped" "Error: Failed to stop $service" "services"
            logging_command "sudo systemctl disable $service" "$service has been disabled" "Error: Failed to disable $service" "services"
        else
            echo "Service $service has not been stopped."
        fi
    else
        echo "Service $service is not running."
    fi
done

status_success 10

exit 0