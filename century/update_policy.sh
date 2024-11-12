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
    
    # Comment out lines that don't match the specified patterns and are not already commented
    grep -v -E "$(IFS=\|; echo "(${lines[*]})")" "$apt_periodic_file" | awk '!/^\s*#/ {print "#" $0}' >> "$temp_file"
    
    # Uncomment lines that match the specified patterns
    grep -E "$(IFS=\|; echo "(${lines[*]})")" "$apt_periodic_file" | sed -E 's/^#(.*)/\1/' >> "$temp_file"
    
    # Replace the original file with the temporary file
    sudo mv "$temp_file" "$apt_periodic_file"
    
    echo "Configuration updated in $apt_periodic_file" | tee -a logging/logging.txt
fi

read -p "Would you like to open the Software & Updates GUI? [y/n]: " guianswer
if [ "$guianswer" != "${guianswer#[Yy]}" ] ;then
    software-properties-gtk
fi

read -p "Would you like to update important packages? [y/n]: " ipanswer
if [ "$ipanswer" != "${ipanswer#[Yy]}" ] ;then
    # Update package lists
    sudo apt update
    
    sudo apt upgrade -y systemd
    sudo apt upgrade -y ssh
    sudo apt upgrade -y nginx
    sudo apt upgrade -y chromium-browser
    sudo apt upgrade -y firefox
    sudo apt upgrade -y google-chrome-stable
    sudo apt upgrade -y nginx
    sudo apt upgrade -y libreoffice
    sudo apt upgrade -y thunderbird
    sudo apt upgrade -y perl
    sudo apt upgrade -y php
    
    # Remove unnecessary packages
    sudo apt autoremove -y
    
    # Clean up downloaded package files
    sudo apt clean
fi

read -p "Would you like to update the package list? [y/n]: " apanswer
if [ "$apanswer" != "${apanswer#[Yy]}" ] ;then
    # Update package lists
    sudo apt update
    
    # Upgrade all installed packages
    sudo apt upgrade -y
    
    # Perform a full upgrade (handles package changes, dependencies, etc.)
    sudo apt full-upgrade -y
    
    # Remove unnecessary packages
    sudo apt autoremove -y
    
    # Clean up downloaded package files
    sudo apt clean
fi

status_success 11

exit 0