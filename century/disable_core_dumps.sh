#!/bin/bash

# Function to modify /etc/security/limits.conf for disabling core dumps
modify_limits_conf() {
    echo "Modifying /etc/security/limits.conf to disable core dumps..."
    
    # Check if the lines already exist in limits.conf, add them if not
    if ! grep -q "hard core 0" /etc/security/limits.conf; then
        echo "* hard core 0" | sudo tee -a /etc/security/limits.conf
        echo "Added '* hard core 0' to /etc/security/limits.conf"
    fi
    
    if ! grep -q "soft core 0" /etc/security/limits.conf; then
        echo "* soft core 0" | sudo tee -a /etc/security/limits.conf
        echo "Added '* soft core 0' to /etc/security/limits.conf"
    fi
}

# Function to modify sysctl settings to prevent core dumps
modify_sysctl_conf() {
    echo "Modifying sysctl configuration to disable core dumps..."
    
    # Path to sysctl configuration file
    SYSCTL_CONF="/etc/sysctl.d/9999-disable-core-dump.conf"
    
    # Create or modify the configuration file
    echo "fs.suid_dumpable=0" | sudo tee "$SYSCTL_CONF"
    echo "kernel.core_pattern=|/bin/false" | sudo tee -a "$SYSCTL_CONF"
    
    # Apply the sysctl changes immediately
    sudo sysctl -p /etc/sysctl.d/9999-disable-core-dump.conf
    
    echo "Sysctl configuration updated and changes applied."
}

# Check if the script is run as root
if [ "$EUID" -ne 0 ]; then
    echo "Please run this script as root or with sudo."
    exit 1
fi

# Call functions to disable core dumps
modify_limits_conf
modify_sysctl_conf

echo "Core dumps have been disabled successfully at boot time."


status_success 15