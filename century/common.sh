#!/bin/bash

SCRIPT_DIR="~/Linux/$SCRIPT_NAME"

SCRIPT_NAME="century"

primary="$SUDO_USER"

primary_directory="/home/$primary"

function user_continue()
{
    echo "Press any key to continue"
    read -r
}

function separator()
{
    echo " "
    echo "##############################################"
    echo " "
}

function YN_prompt()
{
    while true
    do
        read -p "$1 [Y/n]" ans
        case $ans in
            [Yy])return 0;;
            [Nn]) return 1;;
            *)
            echo "ERR:Invalid Input! Please enter in Y or N.";;
        esac
    done
}

function toggle_service() {
    if [ "$(systemctl is-enabled $1)" == "enabled" ]; then
        echo "Disabling $1..."
        systemctl disable $1.service
    else
        echo "Enabling $1..."
        systemctl enable $1.service
    fi
}

function list_sudoers { # separator
    echo " "
    echo "##############################################"
    echo " "
    
    sudo awk -F: '$1 == "adm" {print}' /etc/group
    echo ""
    sudo awk -F: '$1 == "sudo" {print}' /etc/group
    
    # separator
    echo " "
    echo "##############################################"
    echo " "
}

