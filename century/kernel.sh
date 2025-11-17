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

# Additional kernel hardening from bigBrainStrat
echo "############################################################################################################"
echo "Applying additional kernel hardening configurations from bigBrainStrat..."
echo "############################################################################################################"

# Configure kernel parameters for hardening (from bigBrainStrat)
echo "Setting kernel boot parameters for enhanced security..."

# Check if GRUB configuration file exists
if [ -f /etc/default/grub ]; then
    echo "Backing up GRUB configuration..."
    sudo cp /etc/default/grub /etc/default/grub.backup.$(date +%Y%m%d)
    
    # Add NX (No eXecute) support if not present
    if ! grep -q "noexec=on" /etc/default/grub; then
        echo "Adding NX (No eXecute) protection..."
        sudo sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="/GRUB_CMDLINE_LINUX_DEFAULT="noexec=on /' /etc/default/grub
    fi
    
    # Enable ASLR (Address Space Layout Randomization) via kernel parameter
    if ! grep -q "randomize_kstack_offset=on" /etc/default/grub; then
        echo "Adding ASLR enhancement..."
        sudo sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="/GRUB_CMDLINE_LINUX_DEFAULT="randomize_kstack_offset=on /' /etc/default/grub
    fi
    
    # Disable IPv6 at boot if desired
    read -p "Do you want to disable IPv6 at boot level? [y/N]: " DISABLE_IPV6
    if [[ "$DISABLE_IPV6" =~ ^[Yy]$ ]]; then
        if ! grep -q "ipv6.disable=1" /etc/default/grub; then
            echo "Disabling IPv6 at boot..."
            sudo sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="/GRUB_CMDLINE_LINUX_DEFAULT="ipv6.disable=1 /' /etc/default/grub
        fi
    fi
    
    # Update GRUB with new parameters
    echo "Updating GRUB with security parameters..."
    sudo update-grub
    
    echo "Kernel hardening parameters applied successfully!"
else
    echo "Warning: /etc/default/grub not found. Skipping kernel parameter hardening."
fi

# Set grub.cfg permissions (from bigBrainStrat harbian-audit)
if [ -f /boot/grub/grub.cfg ]; then
    echo "Setting secure permissions for grub.cfg..."
    sudo chmod 600 /boot/grub/grub.cfg
    sudo chown root:root /boot/grub/grub.cfg
fi

# Confirm and reboot
echo "New kernel set as default with enhanced security parameters."
read -p "Do you want to reboot now to apply changes? [y/N]: " REBOOT_NOW
if [[ "$REBOOT_NOW" =~ ^[Yy]$ ]]; then
    echo "Rebooting the system..."
    sleep 3
    sudo reboot
else
    echo "Please reboot manually to apply the new kernel and security settings."
fi
