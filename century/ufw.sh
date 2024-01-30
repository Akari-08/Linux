#!/bin/bash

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

# Disable firewall (optional)
sudo ufw disable

# Enable firewall
sudo ufw enable

# Display basic firewall status
echo "Basic firewall status:"
sudo ufw status

# Add verbose for more detailed information
echo "Firewall status with verbose output:"
sudo ufw status verbose

# Deny incoming traffic by default
sudo ufw default deny incoming

# Allow outgoing traffic by default
sudo ufw default allow outgoing

# Allow SSH connections (assuming SSH is the desired access method)
sudo ufw allow ssh

# Allow specific port or service (e.g., for a web server)
# Example: Allow user input for custom service port

echo "Openssh : 22/tcp"
echo "ftp : 20,21,990/tcp"
echo "vsftpd : 40000:50000/tcp (default range)"
echo "HTTP : 80/tcp"
echo "HTTPS : 443/tcp"
# echo ""
# echo ""

read -rp "Enter the port number for a custom service (e.g., 8080): " custom_port
sudo ufw allow "$custom_port"/tcp  # Uncomment and modify as needed

# Allow specific IP address or range (e.g., for trusted connections)
# Example: Allow user input for trusted IP address
read -rp "Enter the trusted IP address (e.g., 192.168.1.1): " trusted_ip
sudo ufw allow from "$trusted_ip"  # Uncomment and modify as needed

# Enable logging of dropped packets (optional)
read -rp "Do you want to enable logging of dropped packets? (y/n): " enable_logging
if [ "$enable_logging" == "y" ]; then
    sudo ufw logging on
fi

# Reload firewall rules for changes to take effect
sudo ufw reload

# Display updated firewall status
echo "Updated firewall status:"
sudo ufw status verbose

# Backup current configuration
sudo cp /etc/ufw/user.rules /etc/ufw/user.rules.bak

# Notify users of changes
echo "Firewall configuration has been updated. Review the changes above."

# Script execution result
if [ $? -eq 0 ]; then
    echo "Script executed successfully."
else
    echo "An error occurred during script execution."
fi

