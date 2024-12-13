#!/bin/bash

source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

############################################################################################################

# Function to modify /etc/security/limits.conf for disabling core dumps
modify_limits_conf() {
    echo -e "${blue}Modifying /etc/security/limits.conf to disable core dumps...${reset}"
    
    # Check if the lines already exist in limits.conf, add them if not
    if ! grep -q "hard core 0" /etc/security/limits.conf; then
        echo "* hard core 0" | sudo tee -a /etc/security/limits.conf
        echo -e "${green}Added '* hard core 0' to /etc/security/limits.conf${reset}"
    fi
    
    if ! grep -q "soft core 0" /etc/security/limits.conf; then
        echo -e "* soft core 0" | sudo tee -a /etc/security/limits.conf
        echo -e "${green}Added '* soft core 0' to /etc/security/limits.conf${reset}"
    fi
}

# Function to modify sysctl settings to prevent core dumps
modify_sysctl_conf() {
    echo -e "${blue}Modifying sysctl configuration to disable core dumps...${reset}"
    
    # Path to sysctl configuration file
    SYSCTL_CONF="/etc/sysctl.d/9999-disable-core-dump.conf"
    
    # Create or modify the configuration file
    echo "fs.suid_dumpable=0" | sudo tee "$SYSCTL_CONF"
    echo "kernel.core_pattern=|/bin/false" | sudo tee -a "$SYSCTL_CONF"
    
    # Apply the sysctl changes immediately
    sudo sysctl -p /etc/sysctl.d/9999-disable-core-dump.conf
    
    echo -e "${green}Sysctl configuration updated and changes applied.${reset}"
}

disable_sudo_coredumps() {
    # Check if the necessary files exist before proceeding
    if [ ! -f /etc/pam.d/sudo ]; then
        echo "Error: /etc/pam.d/sudo not found!"
        return 1
    fi
    
    if [ ! -f /etc/security/limits.conf ]; then
        echo "Error: /etc/security/limits.conf not found!"
        return 1
    fi
    
    # Add pam_limits.so to the sudo PAM configuration to apply limits
    if ! grep -q "session required pam_limits.so" /etc/pam.d/sudo; then
        echo "session required pam_limits.so" | sudo tee -a /etc/pam.d/sudo > /dev/null
        echo "Added pam_limits.so to /etc/pam.d/sudo"
    else
        echo "pam_limits.so already present in /etc/pam.d/sudo"
    fi
    
    # Set core dump limits for sudo users in limits.conf
    if ! grep -q "@sudo    hard    core    0" /etc/security/limits.conf; then
        echo "@sudo    hard    core    0" | sudo tee -a /etc/security/limits.conf > /dev/null
        echo "Set core dump limits for sudo users in /etc/security/limits.conf"
    else
        echo "Core dump limits already set for sudo users in /etc/security/limits.conf"
    fi
    
    # Verify the settings by checking the current ulimit for core dumps
    local core_limit
    core_limit=$(ulimit -c)
    if [ "$core_limit" -eq 0 ]; then
        echo "Core dumps are successfully disabled for sudo users."
    else
        echo "Error: Core dumps are not disabled for sudo users."
        return 1
    fi
}


# Check if the script is run as root
if [ "$EUID" -ne 0 ]; then
    echo "Please run this script as root or with sudo."
    exit 1
fi



# Call functions to disable core dumps
modify_limits_conf
modify_sysctl_conf
disable_sudo_coredumps

echo -e "${green}Core dumps have been disabled successfully at boot time.${reset}"


status_success 16