#!/bin/bash

####################################################################################################

UFW_status() {
    if command -v ufw &> /dev/null; then
        color_echo "$blue" "Basic status of UFW..."
        color_echo "$blue" "####################################################################################################" 
        sudo ufw status
        color_echo "$blue" "####################################################################################################" 
        color_echo "$blue" "Verbose status of UFW..."
        color_echo "$blue" "####################################################################################################"
        sudo ufw status verbose
        color_echo "$blue" "####################################################################################################"
        color_echo "$blue" "App List of UFW..."
        color_echo "$blue" "####################################################################################################"
        sudo ufw app list
        color_echo "$blue" "####################################################################################################"
}

####################################################################################################

UFW_status

sudo apt update
sudo apt install -y ufw

sudo ufw disable
sudo ufw enable

sudo ufw deny incoming
sudo ufw allow outgoing

sudo ufw logging on
sudo ufw logging HIGH

sudo ufw reload

UFW_status
