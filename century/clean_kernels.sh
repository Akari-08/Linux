#!/bin/bash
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

# Detect current running kernel
current_kernel=$(uname -r)
echo -e "${blue}Current running kernel: $current_kernel${reset}"

# Detect all installed kernel images
installed_kernels=$(dpkg --list | awk '/ii/ && /linux-image-[0-9]/ {print $2}')

# Remove all kernels except the current one
for kernel in $installed_kernels; do
    if [[ "$kernel" != *"$current_kernel"* ]]; then
        echo -e "${blue}Removing old kernel: $kernel${reset}"
        apt --purge remove -y "$kernel"
    fi
done

# Detect all installed kernel headers
installed_headers=$(dpkg --list | awk '/ii/ && /linux-headers-[0-9]/ {print $2}')

# Remove headers not matching current kernel
for header in $installed_headers; do
    if [[ "$header" != *"$current_kernel"* ]]; then
        echo -e "${blue}Removing old header: $header${reset}"
        apt --purge remove -y "$header"
    fi
done

# Purge residual kernel configs (rc)
rc_kernels=$(dpkg --list | awk '/rc/ && /linux-(image|headers)-[0-9]/ {print $2}')
for rc in $rc_kernels; do
    echo -e "${blue}Purging residual config: $rc${reset}"
    dpkg --purge "$rc"
done

# Update GRUB to reflect remaining kernel
echo -e "${blue}Updating GRUB...${reset}"
update-grub

# Optionally hold current kernel packages
echo -e "${blue}Holding current kernel packages to prevent automatic upgrades...${reset}"
apt-mark hold "linux-image-$current_kernel" "linux-headers-$current_kernel"

echo -e "${green}Kernel cleanup complete. Only $current_kernel remains.${reset}"
