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

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional core dump hardening from bigBrainStrat (harbian-audit)
echo -e "${blue}Applying additional core dump restrictions from bigBrainStrat...${reset}"

# Disable apport (Ubuntu crash reporting) if it exists
if systemctl list-unit-files | grep -q "^apport.service"; then
    echo -e "${blue}Checking apport service...${reset}"
    if systemctl is-active --quiet apport 2>/dev/null; then
        read -p "Apport (crash reporting) is active. Disable it? [y/n]: " disable_apport
        if [[ "$disable_apport" =~ ^[Yy]$ ]]; then
            echo -e "${blue}Stopping and disabling apport...${reset}"
            sudo systemctl stop apport 2>/dev/null
            sudo systemctl disable apport 2>/dev/null
            sudo systemctl mask apport 2>/dev/null
            echo -e "${green}Apport has been disabled${reset}"
            logging_command "echo 'Disabled apport'" "Successfully disabled apport" "Error: Failed to disable apport" "logging"
        fi
    else
        echo -e "${green}Apport is already disabled${reset}"
    fi
fi

# Disable coredump service if it exists (from bigBrainStrat harbian-audit)
if systemctl list-unit-files | grep -q "systemd-coredump"; then
    echo -e "${blue}Checking systemd-coredump service...${reset}"
    read -p "Do you want to disable systemd-coredump service? [y/n]: " disable_coredump
    if [[ "$disable_coredump" =~ ^[Yy]$ ]]; then
        echo -e "${blue}Disabling systemd-coredump...${reset}"
        
        # Create systemd-coredump override to disable it
        sudo mkdir -p /etc/systemd/coredump.conf.d/
        echo "[Coredump]" | sudo tee /etc/systemd/coredump.conf.d/disable.conf > /dev/null
        echo "Storage=none" | sudo tee -a /etc/systemd/coredump.conf.d/disable.conf > /dev/null
        echo "ProcessSizeMax=0" | sudo tee -a /etc/systemd/coredump.conf.d/disable.conf > /dev/null
        
        sudo systemctl daemon-reload
        echo -e "${green}systemd-coredump has been configured to store no core dumps${reset}"
        logging_command "echo 'Disabled systemd-coredump'" "Successfully disabled systemd-coredump" "Error: Failed to disable systemd-coredump" "logging"
    fi
fi

# Ensure kernel.core_uses_pid is set (from bigBrainStrat)
echo -e "${blue}Configuring kernel.core_uses_pid...${reset}"
if ! grep -q "kernel.core_uses_pid" /etc/sysctl.conf /etc/sysctl.d/* 2>/dev/null; then
    echo "kernel.core_uses_pid=1" | sudo tee -a /etc/sysctl.d/9999-disable-core-dump.conf > /dev/null
    sudo sysctl -w kernel.core_uses_pid=1
    echo -e "${green}Set kernel.core_uses_pid=1${reset}"
fi

# Verify all core dump settings
echo
echo -e "${blue}Verifying core dump settings...${reset}"
echo -e "${blue}fs.suid_dumpable: $(sysctl -n fs.suid_dumpable)${reset}"
echo -e "${blue}kernel.core_pattern: $(sysctl -n kernel.core_pattern)${reset}"
echo -e "${blue}kernel.core_uses_pid: $(sysctl -n kernel.core_uses_pid)${reset}"
echo -e "${blue}Current ulimit -c: $(ulimit -c)${reset}"
echo

echo -e "${green}All core dump restrictions applied successfully${reset}"

status_success 16