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
    sudo locate --regex "\.$extension$" 2>/dev/null | sudo tee "$file_name" > /dev/null || true
}

####################################################################################################
# Function to display the number of files in a category
display_file_count() {
    local file_name=$1
    echo "Number of files in $file_name:"
    < "$file_name" wc -l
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
sudo updatedb 2>/dev/null || true
echo "Database Updated!"
echo " "

# List of file extensions and corresponding file names
echo "Finding files..."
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
total_files=$(cat "${file_names[@]}" 2>/dev/null | wc -l)
echo "Total number of files: $total_files"

read -p "Do you want to view all *.mp3 files? (y/n): " view_mp3
if [ "$view_mp3" == "y" ]; then
    sudo find / -name "*.mp3" 2>/dev/null || true
fi

read -p "Do you want to view all *.wav files? (y/n): " view_wav
if [ "$view_wav" == "y" ]; then
    sudo find / -name "*.wav" 2>/dev/null || true
fi

read -p "Do you want to view all *.ogg files? (y/n): " view_ogg
if [ "$view_ogg" == "y" ]; then
    sudo find / -name "*.ogg" 2>/dev/null || true
fi

read -p "Do you want to view all *.flac files? (y/n): " view_flac
if [ "$view_flac" == "y" ]; then
    sudo find / -name "*.flac" 2>/dev/null || true
fi

read -p "Do you want to view all *.m4a files? (y/n): " view_m4a
if [ "$view_m4a" == "y" ]; then
    sudo find / -name "*.m4a" 2>/dev/null || true
fi

read -p "Do you want to view all *.mp4 files? (y/n): " view_mp4
if [ "$view_mp4" == "y" ]; then
    sudo find / -name "*.mp4" 2>/dev/null || true
fi

read -p "Do you want to view all *.mkv files? (y/n): " view_mkv
if [ "$view_mkv" == "y" ]; then
    sudo find / -name "*.mkv" 2>/dev/null || true
fi

read -p "Do you want to view all *.avi files? (y/n): " view_avi
if [ "$view_avi" == "y" ]; then
    sudo find / -name "*.avi" 2>/dev/null || true
fi

read -p "Do you want to view all *.mov files? (y/n): " view_mov
if [ "$view_mov" == "y" ]; then
    sudo find / -name "*.mov" 2>/dev/null || true
fi

read -p "Do you want to view all *.webm files? (y/n): " view_webm
if [ "$view_webm" == "y" ]; then
    sudo find / -name "*.webm" 2>/dev/null || true
fi

read -p "Do you want to view all *.swf files? (y/n): " view_swf
if [ "$view_swf" == "y" ]; then
    sudo find / -name "*.swf" 2>/dev/null || true
fi

read -p "Do you want to view all *.flv files? (y/n): " view_flv
if [ "$view_flv" == "y" ]; then
    sudo find / -name "*.flv" 2>/dev/null || true
fi

read -p "Do you want to view all *.mid files? (y/n): " view_mid
if [ "$view_mid" == "y" ]; then
    sudo find / -name "*.mid" 2>/dev/null || true
fi

read -p "Do you want to view all *.midi files? (y/n): " view_midi
if [ "$view_midi" == "y" ]; then
    sudo find / -name "*.midi" 2>/dev/null || true
fi

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional file searching from bigBrainStrat (rosefish script)
echo -e "${blue}Performing additional file searches from bigBrainStrat...${reset}"

# Search for media files
echo -e "${blue}Searching for potentially unauthorized media files...${reset}"
read -p "Search for additional media file types? [y/n]: " search_media
if [[ "$search_media" =~ ^[Yy]$ ]]; then
    echo -e "${blue}Searching for video files...${reset}"
    video_files="$USER_HOME/files/all_videos.txt"
    sudo locate -iq --regex '/.*\.(3g2|3gp|flv|h264|m4v|mkv|mpg|rm|swf|vob|wmv)$' 2>/dev/null > "$video_files" || true
    echo -e "${green}Found $(wc -l < "$video_files") video files${reset}"
    
    echo -e "${blue}Searching for audio files...${reset}"
    audio_files="$USER_HOME/files/all_audio.txt"
    sudo locate -iq --regex '/.*\.(aif|iff|m3u|m4a|mpa|wma|wpl|flac)$' 2>/dev/null > "$audio_files" || true
    echo -e "${green}Found $(wc -l < "$audio_files") audio files${reset}"
    
    echo -e "${blue}Searching for image files...${reset}"
    image_files="$USER_HOME/files/all_images.txt"
    sudo locate -iq --regex '/.*\.(bmp|ps|psd|tif|tiff|gif|gifv|svg)$' 2>/dev/null > "$image_files" || true
    echo -e "${green}Found $(wc -l < "$image_files") image files${reset}"
fi

############################################################################################################

# Search for potentially dangerous files
echo -e "${blue}Searching for potentially dangerous executable and script files...${reset}"
read -p "Search for dangerous file types? [y/n]: " search_dangerous
if [[ "$search_dangerous" =~ ^[Yy]$ ]]; then
    shell_scripts="$USER_HOME/files/shell_scripts.txt"
    sudo find / -type f -name "*.sh" ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null > "$shell_scripts" || true
    echo -e "${green}Found $(wc -l < "$shell_scripts") shell scripts${reset}"
    
    python_scripts="$USER_HOME/files/python_scripts.txt"
    sudo find / -type f -name "*.py" ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null > "$python_scripts" || true
    echo -e "${green}Found $(wc -l < "$python_scripts") Python scripts${reset}"
    
    executables="$USER_HOME/files/executables.txt"
    sudo find / -type f -executable ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null | head -1000 > "$executables" || true
    echo -e "${green}Found executables (first 1000 listed)${reset}"
    
    suid_files="$USER_HOME/files/suid_files.txt"
    sudo find / -type f \( -perm -4000 -o -perm -2000 \) ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null > "$suid_files" || true
    echo -e "${red}Found $(wc -l < "$suid_files") SUID/SGID files${reset}"
    echo -e "${blue}Review these files carefully - saved to files/suid_files.txt${reset}"
fi

############################################################################################################

echo -e "\n${blue}Scanning for privilege escalation scripts...${reset}"

dirs=(/home /opt /usr/local/bin /usr/bin /root)

mapfile -t pe_files < <(sudo find "${dirs[@]}" -maxdepth 3 -type f -iname "*pe*" 2>/dev/null)
mapfile -t priv_files < <(sudo find "${dirs[@]}" -maxdepth 3 -type f -iname "*priv*" 2>/dev/null)
mapfile -t enum_files < <(sudo find "${dirs[@]}" -maxdepth 3 -type f -iname "*enum*" 2>/dev/null)
mapfile -t esc_files  < <(sudo find "${dirs[@]}" -maxdepth 3 -type f -iname "*esc*" 2>/dev/null)

combined_hits=($(printf "%s\n" \
        "${pe_files[@]}" \
        "${priv_files[@]}" \
        "${enum_files[@]}" \
"${esc_files[@]}" | sort -u))

if [ ${#combined_hits[@]} -eq 0 ]; then
    echo -e "${green}No potential privilege escalation files found.${reset}"
else
    echo -e "${red}Potential privilege escalation files found:${reset}"
    printf " - %s\n" "${combined_hits[@]}"
    
    echo -e "\n${yellow}Delete all these files? (y/n): ${reset}\c"
    read -r del_choice
    if [[ "$del_choice" =~ ^[Yy]$ ]]; then
        for f in "${combined_hits[@]}"; do sudo rm -f "$f"; done
        echo -e "${green}All files removed.${reset}"
    else
        echo -e "${blue}Skipped deletion.${reset}"
    fi
fi


############################################################################################################

# Search for configuration files
echo -e "${blue}Searching for configuration files...${reset}"
read -p "Search for configuration files? [y/n]: " search_config
if [[ "$search_config" =~ ^[Yy]$ ]]; then
    config_files="$USER_HOME/files/config_files.txt"
    sudo find /etc /home -type f \( -name "*.conf" -o -name "*.config" -o -name ".env" \) 2>/dev/null > "$config_files" || true
    echo -e "${green}Found $(wc -l < "$config_files") configuration files${reset}"
    echo -e "${blue}Saved to files/config_files.txt${reset}"
fi

# Search for backup files
echo -e "${blue}Searching for backup files...${reset}"
read -p "Search for backup files? [y/n]: " search_backup
if [[ "$search_backup" =~ ^[Yy]$ ]]; then
    backup_files="$USER_HOME/files/backup_files.txt"
    sudo find / -type f \( -name "*.bak" -o -name "*.backup" -o -name "*~" -o -name "*.old" \) ! -path "/proc/*" ! -path "/sys/*" 2>/dev/null > "$backup_files" || true
    echo -e "${green}Found $(wc -l < "$backup_files") backup files${reset}"
    echo -e "${blue}Saved to files/backup_files.txt${reset}"
fi

echo -e "${green}All file searches complete. Results saved to $USER_HOME/files/${reset}"

status_success 17

exit 0
