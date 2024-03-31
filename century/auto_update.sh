#!/bin/bash

# Specify the path to the apt periodic configuration file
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
