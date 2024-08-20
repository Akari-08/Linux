#!/bin/bash

source common.sh

green="\e[92m"
blue="\e[34m"
reset="\e[0m"

############################################################################################################

echo ""
echo -e "${blue}Running nmap.sh${reset}"
echo ""

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Please run it with sudo." >&2
    exit 1
fi

# Function to display error messages
error() {
    echo "Error: $1" >&2
    exit 1
}

# Install Nmap if not already installed
if ! dpkg -l nmap &> /dev/null; then
    echo "Updating package list..."
    logging_command "sudo apt update" "Successfully updated package list." "Error: Failed to update package list." "logging"
    echo -e "${blue}Installing Nmap...${reset}"
    logging_command "sudo apt install -y nmap" "Successfully installed Nmap." "Error: Failed to install Nmap." "logging"
else
    echo "Nmap is already installed."
fi

# Run Nmap scan on localhost
echo ""
echo "######################################################"
echo -e "${blue}Running simple Nmap scan on localhost...${reset}"
logging_command "nmap -p 1-65535 localhost" "Nmap scan completed successfully." "Error: Nmap scan failed." "logging"
echo "######################################################"
echo ""

# Run Nmap scan on localhost
echo ""
echo "######################################################"
echo -e "${blue}Running extensive Nmap scan on localhost...${reset}"
logging_command "sudo nmap -A -T4 -p- -sC -sV --script vuln localhost" "Nmap scan completed successfully." "Error: Nmap scan failed." "logging"
echo "######################################################"
echo ""


status_success 14

echo -e "${green}nmap script completed successfully${reset}"

