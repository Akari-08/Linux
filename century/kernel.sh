#!/bin/bash

# Script to install a new kernel, update GRUB, and reboot on Ubuntu.

set -e  # Exit immediately if a command exits with a non-zero status.

# Function to display usage information
usage() {
    echo "Usage: $0 <kernel_version>"
    echo "Example: $0 5.15.0-86-generic"
    exit 1
}

# Check if a kernel version is provided
if [ -z "$1" ]; then
    echo "Error: No kernel version specified."
    usage
fi

KERNEL_VERSION="$1"

# Confirm kernel installation
echo "You are about to install kernel: $KERNEL_VERSION"
read -p "Do you want to continue? [y/N]: " CONFIRM
if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
    echo "Installation cancelled."
    exit 0
fi

# Install the new kernel
echo "Installing the new kernel: $KERNEL_VERSION"
sudo apt-get update
sudo apt-get install -y linux-image-"$KERNEL_VERSION" linux-headers-"$KERNEL_VERSION"

# Update GRUB
echo "Updating GRUB configuration..."
sudo update-grub

# List the available kernels in GRUB and select the new kernel
echo "Available kernels in GRUB:"
grep -E "menuentry '" /boot/grub/grub.cfg | nl

# Prompt user to confirm setting the new kernel as default
read -p "Enter the number corresponding to the new kernel in the GRUB list: " KERNEL_INDEX
sudo grub-set-default "$KERNEL_INDEX"

# Confirm and reboot
echo "New kernel set as default. Rebooting the system..."
sleep 3
sudo reboot
