import os
import tempfile
import re

# Specify the path to the apt periodic configuration file
apt_periodic_file = "/etc/apt/apt.conf.d/10periodic"

# Check if the file exists, if not, create it
if not os.path.exists(apt_periodic_file):
    open(apt_periodic_file, 'a').close()

# Define the desired configuration lines
lines = [
    'APT::Periodic::Update-Package-Lists "1";',
    'APT::Periodic::Download-Upgradeable-Packages "1";',
    'APT::Periodic::AutocleanInterval "7";',
    'APT::Periodic::Unattended-Upgrade "1";'
]

# Create a temporary file to store the updated configuration
temp_file = tempfile.mktemp()

# Ensure specified lines are always present in the file
with open(apt_periodic_file, 'r') as f:
    existing_lines = f.readlines()

with open(temp_file, 'w') as f:
    for line in lines:
        if line not in existing_lines:
            f.write(line + '\n')

# Comment out lines that don't match the specified patterns and are not already commented
with open(apt_periodic_file, 'r') as f:
    for line in f:
        if not any(pattern in line for pattern in lines) and not line.strip().startswith('#'):
            f.write('#' + line)
        elif any(pattern in line for pattern in lines):
            f.write(re.sub(r'^#', '', line))

# Replace the original file with the temporary file
os.rename(temp_file, apt_periodic_file)

print(f"Configuration updated in {apt_periodic_file}")
