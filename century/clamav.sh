#!/bin/bash
source common.sh

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Please run it with sudo." >&2
    exit 1
fi

green="\e[92m"
red="\e[91m"
reset="\e[0m"

LOG_FILE="/home/$SUDO_USER/Linux/century/logging/logging.txt"
CLAMAV_LOG="/var/log/clamav/freshclam.log"

# Ensure logging directory exists
mkdir -p "$(dirname "$LOG_FILE")"

# Check if clamav-daemon or clamav is installed
if ! command -v clamscan &>/dev/null; then
    echo -e "${yellow}ClamAV not found. Installing now...${reset}"
    sudo apt-get update
    sudo apt-get install -y clamav clamav-daemon
    
    # Stop the service to allow freshclam to update the database
    sudo systemctl stop clamav-freshclam
    sudo freshclam
    sudo systemctl start clamav-freshclam
    
    echo -e "${green}ClamAV installed and database updated.${reset}"
else
    echo -e "${green}✓ ClamAV is already installed.${reset}"
fi

# Stop any running freshclam processes
sudo pkill -f freshclam 2>/dev/null || true

# Fix permissions for ClamAV directories
sudo mkdir -p /var/lib/clamav /var/log/clamav
sudo touch "$CLAMAV_LOG"
sudo chown -R clamav:clamav /var/lib/clamav /var/log/clamav
sudo chmod 755 /var/lib/clamav /var/log/clamav

# Update package list
sudo apt update -y

# Install or reinstall ClamAV
if command -v clamscan &> /dev/null; then
    read -rp "ClamAV is installed. Reinstall it? (y/n): " reinstall
    if [[ "$reinstall" =~ ^[Yy]$ ]]; then
        sudo apt purge -y clamav clamav-freshclam
        sudo apt install -y clamav clamav-freshclam
    fi
else
    read -rp "ClamAV is not installed. Install it? (y/n): " install
    if [[ "$install" =~ ^[Yy]$ ]]; then
        sudo apt install -y clamav clamav-freshclam
    fi
fi

# Update virus database safely
echo -e "${green}Updating ClamAV database...${reset}"
sudo -u clamav freshclam --datadir=/var/lib/clamav --log="$CLAMAV_LOG" --verbose
if [ $? -eq 0 ]; then
    echo -e "${green}Successfully updated ClamAV database${reset}" | tee -a "$LOG_FILE"
else
    echo -e "${red}Failed to update ClamAV database${reset}" | tee -a "$LOG_FILE"
fi

# Scan system without removing viruses
echo -e "${green}Scanning entire system (no removal)...${reset}"
if sudo clamscan -i -r --remove=no / 2>/dev/null; then
    echo -e "${green}ClamAV scan completed without removal${reset}" | tee -a "$LOG_FILE"
else
    echo -e "${red}ClamAV scan failed${reset}" | tee -a "$LOG_FILE"
fi

# Optional virus removal
read -rp "Would you like to remove viruses if found? (y/n): " remove_virus
if [[ "$remove_virus" =~ ^[Yy]$ ]]; then
    echo -e "${green}Scanning and removing viruses...${reset}"
    if sudo clamscan -i -r --remove=yes / 2>/dev/null; then
        echo -e "${green}Viruses removed successfully${reset}" | tee -a "$LOG_FILE"
    else
        echo -e "${red}Failed to remove viruses${reset}" | tee -a "$LOG_FILE"
    fi
fi

status_success 17
exit 0
