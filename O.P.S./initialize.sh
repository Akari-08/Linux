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

#!/bin/bash

# Update package list
sudo apt update

# Prompt user for browser choice
read -p "Choose a browser (f = Firefox, g = Google Chrome): " browser

if [ "$browser" == "f" ]; then
    # Check if Firefox is installed
    if command -v firefox &> /dev/null; then
        echo "Firefox is installed. Upgrading..."
        sudo apt upgrade firefox
    else
        echo "Firefox is not installed. Please install it first."
    fi
elif [ "$browser" == "g" ]; then
    # Check if Google Chrome is installed
    if command -v google-chrome-stable &> /dev/null; then
        echo "Google Chrome is installed. Upgrading..."
        sudo apt upgrade google-chrome-stable
    else
        echo "Google Chrome is not installed. Please install it first."
    fi
else
    echo "Invalid choice. Please enter 'f' for Firefox or 'g' for Google Chrome."
fi
