#!/bin/bash

# Define a whitelist of commands that are allowed to have the SUID bit set
WHITELIST=(
    "/bin/sudo"
    "/usr/bin/passwd"
    "/usr/bin/chfn"
    "/usr/bin/chsh"
    "/bin/ping"
    "/bin/date"
)

# Find all files with the SUID bit set
suid_files=$(find / -type f -perm -4000 2>/dev/null)

# Loop through each file with SUID bit set
for suid_file in $suid_files; do
    # Check if the file is in the whitelist
    if [[ ! " ${WHITELIST[@]} " =~ " ${suid_file} " ]]; then
        # If it's not in the whitelist, print a warning
        perms=$(ls -l "$suid_file" | awk '{print $1}')
        echo "WARNING: SUID bit is set on $suid_file: $perms"
    fi
done