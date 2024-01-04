#!/bin/bash

echo "          _____                    _____                    _____                    _____          ";
echo "         /\    \                  /\    \                  /\    \                  /\    \         ";
echo "        /::\    \                /::\    \                /::\____\                /::\    \        ";
echo "        \:::\    \              /::::\    \              /:::/    /               /::::\    \       ";
echo "         \:::\    \            /::::::\    \            /:::/    /               /::::::\    \      ";
echo "          \:::\    \          /:::/\:::\    \          /:::/    /               /:::/\:::\    \     ";
echo "           \:::\    \        /:::/__\:::\    \        /:::/    /               /:::/__\:::\    \    ";
echo "            \:::\    \      /::::\   \:::\    \      /:::/    /                \:::\   \:::\    \   ";
echo "             \:::\    \    /::::::\   \:::\    \    /:::/    /      _____    ___\:::\   \:::\    \  ";
echo "              \:::\    \  /:::/\:::\   \:::\    \  /:::/____/      /\    \  /\   \:::\   \:::\    \ ";
echo "_______________\:::\____\/:::/__\:::\   \:::\____\|:::|    /      /::\____\/::\   \:::\   \:::\____\ ";
echo "\::::::::::::::::::/    /\:::\   \:::\   \::/    /|:::|____\     /:::/    /\:::\   \:::\   \::/    /";
echo " \::::::::::::::::/____/  \:::\   \:::\   \/____/  \:::\    \   /:::/    /  \:::\   \:::\   \/____/ ";
echo "  \:::\~~~~\~~~~~~         \:::\   \:::\    \       \:::\    \ /:::/    /    \:::\   \:::\    \     ";
echo "   \:::\    \               \:::\   \:::\____\       \:::\    /:::/    /      \:::\   \:::\____\    ";
echo "    \:::\    \               \:::\   \::/    /        \:::\__/:::/    /        \:::\  /:::/    /    ";
echo "     \:::\    \               \:::\   \/____/          \::::::::/    /          \:::\/:::/    /     ";
echo "      \:::\    \               \:::\    \               \::::::/    /            \::::::/    /      ";
echo "       \:::\____\               \:::\____\               \::::/    /              \::::/    /       ";
echo "        \::/    /                \::/    /                \::/____/                \::/    /        ";
echo "         \/____/                  \/____/                  ~~                       \/____/         ";
echo "                                                                                                    ";

sudo apt update

 if command -v firefox &> /dev/null; then
        echo "Firefox is installed. Updating Firefox"
        sudo apt upgrade firefox
    # Check if Google Chrome is installed
    elif command -v google-chrome-stable &> /dev/null; then
        echo "Google Chrome is installed. Updating Google Chrome "
        sudo apt upgrade google-chrome-stable
    else
        echo "Neither Firefox nor Google Chrome is installed. Please install one of them."
    fi
