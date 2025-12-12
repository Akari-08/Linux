#!/bin/bash
source common.sh

# File containing the list of apps to be removed
APPS_FILE="lists/malicious_apps.txt"

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

# Check if the file exists
if [ ! -f "$APPS_FILE" ]; then
    echo "File $APPS_FILE does not exist."
    exit 1
fi

# Read the file into an array
mapfile -t apps < "$APPS_FILE"

echo -e "${blue}Removing hacking tools...${reset}"

# Loop through each app in the array
for app in "${apps[@]}"; do
    # Trim leading and trailing whitespace
    app=$(echo "$app" | xargs)
    
    # Skip empty lines
    [ -z "$app" ] && continue
    
    # Check if the app is installed
    if dpkg -l | grep -E "^ii\s+$app\s" >/dev/null; then
        # Ask the user if they want to remove the app
        echo -e "Do you want to remove ${blue}$app${reset}? (y/n): \c"
        read -r choice
        case "$choice" in
            y|Y )
                echo "Removing $app..."
                logging_command "sudo apt-get remove --purge -y $app" "$app has been removed" "Error: Failed to remove $app" "apps"
            ;;
            * )
                echo "Skipping $app."
            ;;
        esac
    else
        echo "$app is not installed."
    fi
done

GAMES_FILE="lists/games.txt"

# Check if the file exists
if [ ! -f "$GAMES_FILE" ]; then
    echo "File $GAMES_FILE does not exist."
    exit 1
fi

# Read the file into an array
mapfile -t games < "$GAMES_FILE"

echo -e "${blue}Removing games...${reset}"

# Loop through each game in the array
for game in "${games[@]}"; do
    # Trim leading and trailing whitespace
    game=$(echo "$game" | tr -d '\r' | xargs)
    
    # Skip empty lines
    [ -z "$game" ] && continue
    
    # Check if the game is installed
    if dpkg -l | grep -qw "^ii  $game "; then
        # Ask the user if they want to remove the game
        echo -e "Do you want to remove ${blue}$game${reset}? (y/n): \c"
        read -r choice
        case "$choice" in
            y|Y )
                echo "Removing $game..."
                logging_command "sudo apt-get remove --purge -y $game" "$game has been removed" "Error: Failed to remove $game" "apps"
            ;;
            * )
                echo "Skipping $game."
            ;;
        esac
    else
        echo "$game is not installed."
    fi
done

echo -e "${blue}Auto removing...${reset}"

# Optionally, clean up any unused dependencies
logging_command "sudo apt-get autoremove -y" "Autoremoved successfully" "Error: Failed to Autoremove" "apps"

echo -e "${blue}Cleaning...${reset}"

# Clean up the package cache
logging_command "sudo apt-get clean" "Cleaned successfully" "Error: Failed to Clean" "apps"

status_success 9

echo -e "${green}Hacking tools have been removed.${reset}" | tee -a "/home/$SUDO_USER/Linux/century/logging/apps.txt"

exit 0
