#!/bin/bash

# Specify the path to the apt periodic configuration file
apt_periodic_file="/etc/apt/apt.conf.d/10periodic"

# Check if the file exists
if [ ! -e "$apt_periodic_file" ]; then
  echo "Error: $apt_periodic_file does not exist."
  exit 1
fi

# Set the desired values in the configuration file
sudo sed -i 's/.*APT::Periodic::Update-Package-Lists.*/APT::Periodic::Update-Package-Lists "1";/' "$apt_periodic_file"
sudo sed -i 's/.*APT::Periodic::Unattended-Upgrade.*/APT::Periodic::Unattended-Upgrade "1";/' "$apt_periodic_file"

echo "Configuration updated in $apt_periodic_file"
