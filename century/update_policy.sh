#!/bin/bash
source common.sh


echo ""
echo -e "${blue}Configuring update policy...${reset}"
echo ""

read -p "Would you like to set up automatic updates? [y/n]: " answer
if [ "$answer" != "${answer#[Yy]}" ] ;then
    # sudo apt install unattended-upgrades
    # sudo dpkg-reconfigure --priority=low unattended-upgrades
    apt_periodic_file="/etc/apt/apt.conf.d/10periodic"
    
    # Check if the file exists, if not, create it
    if [ ! -e "$apt_periodic_file" ]; then
        sudo touch "$apt_periodic_file"
    fi
    
    # Define the desired configuration lines
    lines=(
        'APT::Periodic::Update-Package-Lists "1";'
        'APT::Periodic::Download-Upgradeable-Packages "1";'
        'APT::Periodic::AutocleanInterval "7";'
        'APT::Periodic::Unattended-Upgrade "1";'
    )
    
    # Create a temporary file to store the updated configuration
    temp_file=$(mktemp)
    
    # Ensure specified lines are always present in the file
    for line in "${lines[@]}"; do
        if ! grep -q "$line" "$apt_periodic_file"; then
            echo "$line" >> "$temp_file"
        fi
    done
    
    # Backup the file first
    sudo cp "$apt_periodic_file" "$apt_periodic_file.bak.$(date +%s)"
    
    # Ensure the file exists
    sudo touch "$apt_periodic_file"
    
    # Loop through desired lines and replace or append
    for line in "${lines[@]}"; do
        key=$(echo "$line" | cut -d':' -f3 | cut -d'"' -f1)  # Extract APT key like "Update-Package-Lists"
        
        if grep -q "$key" "$apt_periodic_file"; then
            sudo sed -i "s|.*$key.*|$line|" "$apt_periodic_file"
        else
            echo "$line" | sudo tee -a "$apt_periodic_file" >/dev/null
        fi
    done
    
    echo "Configuration updated in $apt_periodic_file" | tee -a logging/logging.txt
fi

read -p "Would you like to open the Software & Updates GUI? [y/n]: " guianswer
if [ "$guianswer" != "${guianswer#[Yy]}" ] ;then
    if command -v software-properties-gtk >/dev/null 2>&1 && [ ! -z "$DISPLAY" ]; then
        software-properties-gtk
    else
        echo "Skipping Software & Updates GUI: no graphical session available"
    fi
fi

read -p "Would you like to open the Software & Updates GUI (MINT)? [y/n]: " guianswer2
if [[ "$guianswer2" =~ ^[Yy]$ ]]; then
    if command -v mintupdate &>/dev/null; then
        mintupdate &
    else
        echo "Skipping: mintupdate not found."
    fi
fi

read -p "Would you like to update the package list? [y/n]: " apanswer
if [ "$apanswer" != "${apanswer#[Yy]}" ] ;then
    # Update package lists
    sudo apt update
    
    # Upgrade all installed packages
    sudo apt upgrade -y
    
    # Update package lists
    sudo apt update
    
    # Perform a full upgrade (handles package changes, dependencies, etc.)
    sudo apt full-upgrade -y
    
    # Remove unnecessary packages
    sudo apt autoremove -y
    
    # Clean up downloaded package files
    sudo apt clean
fi

status_success 11

exit 0
