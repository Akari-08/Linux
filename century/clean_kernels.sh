#!/bin/bash
# CyberPatriot: Keep only the current kernel
# Removes old kernels safely and updates GRUB
# Must be run as root

source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"


# Ensure running as root
if [[ $EUID -ne 0 ]]; then
    echo -e "${red}This script must be run as root.${reset}"
    exit 1
fi

# Get current kernel
current_kernel=$(uname -r)
echo -e "${blue}Current running kernel: $current_kernel${reset}"

# List installed kernels excluding current
old_kernels=$(dpkg --list | awk '/ii/ && /linux-image-[0-9]/ {print $2}' | grep -v "$current_kernel")
old_headers=$(dpkg --list | awk '/ii/ && /linux-headers-[0-9]/ {print $2}' | grep -v "$current_kernel")

if [ -z "$old_kernels" ] && [ -z "$old_headers" ]; then
    echo -e "${green}No old kernels to remove.${reset}"
else
    echo -e "${blue}Removing old kernels...${reset}"
    for k in $old_kernels; do
        echo "Removing $k"
        apt --purge remove -y "$k"
    done
    for h in $old_headers; do
        echo "Removing $h"
        apt --purge remove -y "$h"
    done
fi

# Purge residual configs (rc) kernels
rc_kernels=$(dpkg --list | awk '/rc/ && /linux-image-[0-9]/ {print $2}')
if [ -n "$rc_kernels" ]; then
    echo -e "${blue}Purging residual kernel configs...${reset}"
    for rc in $rc_kernels; do
        echo "Purging $rc"
        dpkg --purge "$rc"
    done
fi

# Update GRUB
echo -e "${blue}Updating GRUB...${reset}"
update-grub

# Hold current kernel to prevent automatic updates
echo -e "${blue}Holding current kernel packages to prevent upgrades...${reset}"
apt-mark hold "linux-image-$current_kernel" "linux-headers-$current_kernel" "linux-image-generic-hwe-22.04" "linux-headers-generic-hwe-22.04"

echo -e "${green}Kernel cleanup complete. Only $current_kernel remains.${reset}"
