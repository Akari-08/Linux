#!/bin/bash

# Function to display error messages
error() {
    echo "Error: $1" >&2
    exit 1
}
#Test
# Update package list
echo "Updating package list..."
sudo apt update || error "Failed to update package list."

# Install Nmap
echo "Installing Nmap..."
sudo apt install -y nmap || error "Failed to install Nmap."

# Run Nmap scan on localhost
echo "Running Nmap scan on localhost..."
sudo nmap -sC -sV -T4 -p- localhost || error "Nmap scan failed."

echo "Script completed successfully."
