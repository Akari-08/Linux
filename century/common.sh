#!/bin/bash

SCRIPT_DIR="$HOME/Linux/$SCRIPT_NAME"

SCRIPT_NAME="century"

primary="$SUDO_USER"

primary_directory="/home/$primary"

# Foreground colors
black="\e[30m"
red="\e[31m"
green="\e[32m"
yellow="\e[33m"
blue="\e[34m"
magenta="\e[35m"
cyan="\e[36m"
white="\e[37m"

# Bright (high intensity) foreground colors
bright_black="\e[90m"
bright_red="\e[91m"
bright_green="\e[92m"
bright_yellow="\e[93m"
bright_blue="\e[94m"
bright_magenta="\e[95m"
bright_cyan="\e[96m"
bright_white="\e[97m"

# Background colors
black_background="\e[40m"
red_background="\e[41m"
green_background="\e[42m"
yellow_background="\e[43m"
blue_background="\e[44m"
magenta_background="\e[45m"
cyan_background="\e[46m"
white_background="\e[47m"

# Bright (high intensity) background colors
bright_black_background="\e[100m"
bright_red_background="\e[101m"
bright_green_background="\e[102m"
bright_yellow_background="\e[103m"
bright_blue_background="\e[104m"
bright_magenta_background="\e[105m"
bright_cyan_background="\e[106m"
bright_white_background="\e[107m"

# Blink code
blink="\e[5m"

# Dim code
dim="\e[2m"

# Reset code
reset="\e[0m"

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
    if [ "$(systemctl is-enabled "$1")" == "enabled" ]; then
        echo "Disabling $1..."
        systemctl disable "$1".service
    else
        echo "Enabling $1..."
        systemctl enable "$1".service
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

