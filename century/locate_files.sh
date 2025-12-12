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
sudo updatedb 2>/dev/null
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

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional file searching from bigBrainStrat (rosefish script)
echo -e "${blue}Performing additional file searches from bigBrainStrat...${reset}"

# Search for media files that might be unauthorized (from rosefish-master)
echo -e "${blue}Searching for potentially unauthorized media files...${reset}"

read -p "Search for additional media file types? [y/n]: " search_media
if [[ "$search_media" =~ ^[Yy]$ ]]; then
    echo -e "${blue}Searching for video files...${reset}"
    video_files="$USER_HOME/files/all_videos.txt"
    sudo locate -iq --regex '/.*\.(3g2|3gp|flv|h264|m4v|mkv|mpg|rm|swf|vob|wmv)$' > "$video_files" 2>/dev/null
    echo -e "${green}Found $(wc -l < "$video_files") video files${reset}"
    
    echo -e "${blue}Searching for audio files...${reset}"
    audio_files="$USER_HOME/files/all_audio.txt"
    sudo locate -iq --regex '/.*\.(aif|iff|m3u|m4a|mpa|wma|wpl|flac)$' > "$audio_files" 2>/dev/null
    echo -e "${green}Found $(wc -l < "$audio_files") audio files${reset}"
    
    echo -e "${blue}Searching for image files...${reset}"
    image_files="$USER_HOME/files/all_images.txt"
    sudo locate -iq --regex '/.*\.(bmp|ps|psd|tif|tiff|gif|gifv|svg)$' > "$image_files" 2>/dev/null
    echo -e "${green}Found $(wc -l < "$image_files") image files${reset}"
fi

# Search for potentially dangerous files
echo -e "${blue}Searching for potentially dangerous executable and script files...${reset}"

read -p "Search for dangerous file types? [y/n]: " search_dangerous
if [[ "$search_dangerous" =~ ^[Yy]$ ]]; then
    # Search for shell scripts
    echo -e "${blue}Searching for shell scripts...${reset}"
    shell_scripts="$USER_HOME/files/shell_scripts.txt"
    sudo find / -type f -name "*.sh" ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null > "$shell_scripts"
    echo -e "${green}Found $(wc -l < "$shell_scripts") shell scripts${reset}"
    
    # Search for Python scripts
    echo -e "${blue}Searching for Python scripts...${reset}"
    python_scripts="$USER_HOME/files/python_scripts.txt"
    sudo find / -type f -name "*.py" ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null > "$python_scripts"
    echo -e "${green}Found $(wc -l < "$python_scripts") Python scripts${reset}"
    
    # Search for compiled executables
    echo -e "${blue}Searching for executable files...${reset}"
    executables="$USER_HOME/files/executables.txt"
    sudo find / -type f -executable ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null | head -1000 > "$executables"
    echo -e "${green}Found executables (first 1000 listed)${reset}"
    
    # Search for SUID/SGID files (potential security risk)
    echo -e "${blue}Searching for SUID/SGID files...${reset}"
    suid_files="$USER_HOME/files/suid_files.txt"
    sudo find / -type f \( -perm -4000 -o -perm -2000 \) ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null > "$suid_files"
    echo -e "${red}Found $(wc -l < "$suid_files") SUID/SGID files${reset}"
    echo -e "${blue}Review these files carefully - saved to files/suid_files.txt${reset}"
fi

# Search for configuration files that might contain passwords
echo -e "${blue}Searching for configuration files...${reset}"

read -p "Search for configuration files? [y/n]: " search_config
if [[ "$search_config" =~ ^[Yy]$ ]]; then
    config_files="$USER_HOME/files/config_files.txt"
    sudo find /etc /home -type f -name "*.conf" -o -name "*.config" -o -name ".env" 2>/dev/null > "$config_files"
    echo -e "${green}Found $(wc -l < "$config_files") configuration files${reset}"
    echo -e "${blue}Saved to files/config_files.txt${reset}"
fi

# Search for backup files that might contain sensitive data
echo -e "${blue}Searching for backup files...${reset}"

read -p "Search for backup files? [y/n]: " search_backup
if [[ "$search_backup" =~ ^[Yy]$ ]]; then
    backup_files="$USER_HOME/files/backup_files.txt"
    sudo find / -type f \( -name "*.bak" -o -name "*.backup" -o -name "*~" -o -name "*.old" \) ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null > "$backup_files"
    echo -e "${green}Found $(wc -l < "$backup_files") backup files${reset}"
    echo -e "${blue}Saved to files/backup_files.txt${reset}"
fi

echo -e "${green}All file searches complete. Results saved to $USER_HOME/files/${reset}"

status_success 17

exit 0
