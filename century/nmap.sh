#!/bin/bash

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Please run it with sudo." >&2
    exit 1
fi

# Function to display error messages
error() {
    echo "Error: $1" >&2
    exit 1
}

# Update package list
echo "Updating package list..."
sudo apt update || error "Failed to update package list."

# Install Nmap
echo "Installing Nmap..."
sudo apt install -y nmap || error "Failed to install Nmap."

# Run Nmap scan on localhost
echo ""
echo ""
echo "Running Nmap scan on localhost..."
sudo nmap -sC -sV -T4 -p- localhost || error "Nmap scan failed."
echo ""
echo ""


status_success 14

echo "nmap scan completed successfully"

