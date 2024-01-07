#!/bin/bash

# Specify the path to the apt periodic configuration file
apt_periodic_file="/etc/apt/apt.conf.d/10periodic"

# Check if the file exists
if [ ! -e "$apt_periodic_file" ]; then
  echo "Error: $apt_periodic_file does not exist."
  exit 1
fi

# Define the desired configuration lines
lines=(
  'APT::Periodic::Update-Package-Lists "1";'
  'APT::Periodic::Download-Upgradeable-Packages "1";'
  'APT::Periodic::AutocleanInterval "7";'
  'APT::Periodic::Unattended-Upgrade "1";'
)

# Uncomment specified lines and comment out others
while IFS= read -r line; do
  if [[ ! " ${lines[@]} " =~ " $line " && ! "$line" =~ ^\s*# ]]; then
    # Comment out the line if it doesn't match the specified patterns
    sudo sed -i -E "/^($line)/ s/^/#/" "$apt_periodic_file"
  fi
done < <(grep -E '^.+' "$apt_periodic_file")

# Uncomment specified lines
for line in "${lines[@]}"; do
  if [ "$(sed -n '1s/^\s*#//p' "$apt_periodic_file")" ]; then
    # Uncomment the first line if it's commented
    sudo sed -i '1s/^\s*#//' "$apt_periodic_file"
  elif grep -q "^#.*$line" "$apt_periodic_file"; then
    # Uncomment the line if it's commented
    sudo sed -i -E "s/^#($line)/\1/" "$apt_periodic_file"
  fi
done

echo "Configuration updated in $apt_periodic_file"
