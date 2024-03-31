#!/bin/bash

# Syntax: echo -e "\e[COLORmTEXT\e[0m"
# Where COLOR is one of the following:
# 30-37: for foreground (text) colors
# 40-47: for background colors

# Regular colors
echo -e "\e[31mThis is red text\e[0m"   # Red
echo -e "\e[32mThis is green text\e[0m" # Green
echo -e "\e[33mThis is yellow text\e[0m" # Yellow
echo -e "\e[34mThis is blue text\e[0m" # Blue
echo -e "\e[35mThis is magenta text\e[0m" # Magenta
echo -e "\e[36mThis is cyan text\e[0m" # Cyan
echo -e "\e[37mThis is white text\e[0m" # White

# Bright colors
echo -e "\e[91mThis is bright red text\e[0m"   # Bright Red
echo -e "\e[92mThis is bright green text\e[0m" # Bright Green
echo -e "\e[93mThis is bright yellow text\e[0m" # Bright Yellow
echo -e "\e[94mThis is bright blue text\e[0m" # Bright Blue
echo -e "\e[95mThis is bright magenta text\e[0m" # Bright Magenta
echo -e "\e[96mThis is bright cyan text\e[0m" # Bright Cyan
echo -e "\e[97mThis is bright white text\e[0m" # Bright White

# Background colors
echo -e "\e[41mThis has red background\e[0m"   # Red background
echo -e "\e[42mThis has green background\e[0m" # Green background
echo -e "\e[43mThis has yellow background\e[0m" # Yellow background
echo -e "\e[44mThis has blue background\e[0m" # Blue background
echo -e "\e[45mThis has magenta background\e[0m" # Magenta background
echo -e "\e[46mThis has cyan background\e[0m" # Cyan background
echo -e "\e[47mThis has white background\e[0m" # White background
