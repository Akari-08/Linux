#!/bin/bash

source common.sh

blue="\e[34m"
green="\e[92m"
red="\e[91m"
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
        read -p "Service $service is running. Do you want to purge? (y/n) " response
        if [ "$response" == "y" ]; then
            echo "Purging $service..."
            logging_command "sudo apt purge $service" "$service has been purged" "Error: Failed to purge $service" "services"
        else
            echo "Service $service has not been purged."
        fi
    else
        echo "Service $service is not running."
    fi
done

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional service hardening from bigBrainStrat
echo -e "${blue}Checking and disabling additional insecure services from bigBrainStrat...${reset}"

# List of potentially insecure services from bigBrainStrat scripts
INSECURE_SERVICES=(
    "telnet"
    "rsh-server"
    "rsh"
    "nis"
    "tftp"
    "talk"
    "inetd"
    "xinetd"
    "chargen-dgram"
    "chargen-stream"
    "daytime-dgram"
    "daytime-stream"
    "discard-dgram"
    "discard-stream"
    "echo-dgram"
    "echo-stream"
    "time-dgram"
    "time-stream"
    "avahi-daemon"
    "cups"
    "isc-dhcp-server"
    "slapd"
    "nfs-server"
    "rpcbind"
    "bind9"
    "vsftpd"
    "apache2"
    "dovecot"
    "smbd"
    "snmpd"
    "rsync"
)

for service in "${INSECURE_SERVICES[@]}"; do
    # Check if service exists
    if systemctl list-unit-files | grep -q "^${service}.service"; then
        if systemctl is-enabled --quiet "$service" 2>/dev/null || systemctl is-active --quiet "$service" 2>/dev/null; then
            echo -e "${red}Warning: Service $service is enabled or active${reset}"
            read -p "Do you want to disable and stop $service? (y/n) " response
            if [ "$response" == "y" ]; then
                echo -e "${blue}Stopping and disabling $service...${reset}"
                sudo systemctl stop "$service" 2>/dev/null
                sudo systemctl disable "$service" 2>/dev/null
                echo -e "${green}Service $service has been stopped and disabled${reset}"
                logging_command "echo 'Disabled $service'" "Successfully disabled $service" "Note: $service was already disabled" "services"
            fi
        fi
    fi
done

echo -e "${green}Service hardening complete${reset}"

status_success 10

exit 0