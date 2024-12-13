#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

####################################################################################################

# Function to locate and save files with given extension
save_files() {
    local extension=$1
    local file_name=$2
    sudo locate --regex "\.$extension$" | sudo tee "$file_name" > /dev/null
}

####################################################################################################

# Function to display the number of files in a category
display_file_count() {
    local file_name=$1
    echo "Number of files in $file_name:"
    < "$file_name"  wc -l
}

####################################################################################################

# Update the package list and install necessary packages
if ! command -v locate &> /dev/null; then
    sudo apt update
    sudo apt install -y locate
fi

# Navigate to the logged-in user's home directory and create a "files" directory
USER_HOME=$(eval echo ~${SUDO_USER:-$USER})
echo "Navigating to $USER_HOME"
cd "$USER_HOME"
mkdir -p "$USER_HOME/files"
cd "$USER_HOME/files"

# Update the locate database
echo " "
echo "Updating Database..."
sudo updatedb
echo "Database Updated!"
echo " "
# List of file extensions and corresponding file names
#
echo "finding files..."
extensions=("aif" "avi" "bat" "bmp" "cda" "cmd" "com" "conf" "dll" "docx" "exe" "gif" "ico" "jar" "java" "jpeg" "jpg" "js" "jse" "midi" "mid" "mov" "mp3" "mp4" "mpa" "mpeg" "msi" "ogg" "pdf" "png" "pptx" "ps1" "psm1" "py" "sh" "svg" "tif" "tiff" "txt" "vbs" "wav" "wma" "wpl" "ws" "wsf" "xlsx" "zip")
file_names=("${extensions[@]/%/.txt}")

# Locate and save files with specified extensions
for ((i=0; i<${#extensions[@]}; i++)); do
    save_files "${extensions[i]}" "${file_names[i]}"
done

# Display the number of files in each category
for file_name in "${file_names[@]}"; do
    display_file_count "$file_name"
done

# Display a summary of the total number of files
total_files=$(cat "${file_names[@]}" | wc -l)
echo "Total number of files: $total_files"

read -p "Do you want to view all *.mp3 files? (y/n): " view_files
if [ "$view_files" == "y" ]; then
    sudo find / -name *.mp3 2>/dev/null
fi

status_success 17

exit 0
