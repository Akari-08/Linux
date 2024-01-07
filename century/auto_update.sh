#!/bin/bash

# Specify the path to the apt periodic configuration file
apt_periodic_file="/etc/apt/apt.conf.d/10periodic"

# Check if the file exists
if [ ! -e "$apt_periodic_file" ]; then
  echo "Error: $apt_periodic_file does not exist."
  exit 1
fi

# Set the desired values in the configuration file
sudo sed -i '/APT::Periodic::Update-Package-Lists/ {s/.*/APT::Periodic::Update-Package-Lists "1";/;b}; /APT::Periodic::Download-Upgradeable-Packages/ {s/.*/APT::Periodic::Download-Upgradeable-Packages "1";/;b}; /APT::Periodic::AutocleanInterval/ {s/.*/APT::Periodic::AutocleanInterval "7";/;b}; /APT::Periodic::Unattended-Upgrade/ {s/.*/APT::Periodic::Unattended-Upgrade "1";/;b};' "$apt_periodic_file"

echo "Configuration updated in $apt_periodic_file"
