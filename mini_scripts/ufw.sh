#!/bin/bash

# Install the firewall
sudo apt install ufw
# Disable firewall 
sudo ufw disable
# Enable firewall 
sudo ufw enable
# Status 
sudo ufw status
# Add verbose for more information 
sudo ufw status verbose
# Deny incoming traffic
 sudo ufw default deny incoming
# Done

