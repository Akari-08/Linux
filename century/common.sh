#!/bin/bash

SCRIPT_DIR="~/Linux/$SCRIPT_NAME"

SCRIPT_NAME="century"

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