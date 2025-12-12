#!/bin/bash
################################################################################
# Century Scripts - Common Library
# Provides shared functions and variables for CyberPatriot hardening scripts
# Modernized with proper error handling and bash best practices
################################################################################

# Enable strict error handling
set -euo pipefail
IFS=$'\n\t'

# Trap errors for better debugging
trap 'echo "Error on line $LINENO. Exit code: $?" >&2' ERR

# Determine script directory dynamically
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export SCRIPT_DIR
export CENTURY_ROOT="$SCRIPT_DIR"
export SCRIPT_NAME="century"

# Get primary user (handle both sudo and non-sudo execution)
export primary="${SUDO_USER:-$USER}"
if [ -z "$primary" ] || [ "$primary" = "root" ]; then
    # If running as root without SUDO_USER, try to detect actual user
    primary=$(who | awk '{print $1}' | grep -v root | head -1)
    [ -z "$primary" ] && primary="$USER"
fi
export primary_directory="/home/$primary"

# Ensure logging directory exists
export LOGGING_DIR="$CENTURY_ROOT/logging"
mkdir -p "$LOGGING_DIR"

################################################################################
# ANSI Color Codes - Exported for use in all scripts
################################################################################

# Foreground colors
export black="\e[30m"
export red="\e[31m"
export green="\e[32m"
export yellow="\e[33m"
export blue="\e[34m"
export magenta="\e[35m"
export cyan="\e[36m"
export white="\e[37m"

# Bright (high intensity) foreground colors
export bright_black="\e[90m"
export bright_red="\e[91m"
export bright_green="\e[92m"
export bright_yellow="\e[93m"
export bright_blue="\e[94m"
export bright_magenta="\e[95m"
export bright_cyan="\e[96m"
export bright_white="\e[97m"

# Background colors
export black_background="\e[40m"
export red_background="\e[41m"
export green_background="\e[42m"
export yellow_background="\e[43m"
export blue_background="\e[44m"
export magenta_background="\e[45m"
export cyan_background="\e[46m"
export white_background="\e[47m"

# Bright (high intensity) background colors
export bright_black_background="\e[100m"
export bright_red_background="\e[101m"
export bright_green_background="\e[102m"
export bright_yellow_background="\e[103m"
export bright_blue_background="\e[104m"
export bright_magenta_background="\e[105m"
export bright_cyan_background="\e[106m"
export bright_white_background="\e[107m"

# Text formatting
export blink="\e[5m"
export dim="\e[2m"
export bold="\e[1m"
export reset="\e[0m"

################################################################################
# User Interaction Functions
################################################################################

# Pause execution for user to review output
user_continue() {
    echo -e "${cyan}Press any key to continue...${reset}"
    read -r -n 1 -s
    echo ""
}

# Print a visual separator
separator() {
    echo ""
    echo -e "${blue}##############################################${reset}"
    echo ""
}

# Prompt user for Yes/No confirmation with validation
# Usage: YN_prompt "Continue with operation?"
# Returns: 0 for Yes, 1 for No
YN_prompt() {
    local prompt="$1"
    local default="${2:-Y}"  # Default to Yes if not specified
    
    while true; do
        if [ "$default" = "Y" ]; then
            read -r -p "$prompt [Y/n]: " ans
        else
            read -r -p "$prompt [y/N]: " ans
        fi
        
        # Handle empty response (use default)
        [ -z "$ans" ] && ans="$default"
        
        case "${ans,,}" in  # Convert to lowercase
            y|yes) return 0 ;;
            n|no) return 1 ;;
            *) echo -e "${red}Invalid input. Please enter Y (yes) or N (no).${reset}" ;;
        esac
    done
}

################################################################################
# Service Management Functions
################################################################################

# Toggle service enabled/disabled state
# Usage: toggle_service "service_name"
toggle_service() {
    local service="$1"
    
    if [ -z "$service" ]; then
        echo -e "${red}Error: Service name required${reset}" >&2
        return 1
    fi
    
    # Check if service exists
    if ! systemctl list-unit-files "${service}.service" &>/dev/null; then
        echo -e "${yellow}Warning: Service '${service}' not found${reset}" >&2
        return 1
    fi
    
    if systemctl is-enabled --quiet "${service}.service" 2>/dev/null; then
        echo -e "${blue}Disabling ${service}...${reset}"
        systemctl disable "${service}.service" 2>/dev/null || true
    else
        echo -e "${blue}Enabling ${service}...${reset}"
        systemctl enable "${service}.service" 2>/dev/null || true
    fi
}

# Safely stop and disable a service
# Usage: disable_service "service_name"
disable_service() {
    local service="$1"
    
    if [ -z "$service" ]; then
        echo -e "${red}Error: Service name required${reset}" >&2
        return 1
    fi
    
    # Check if service exists
    if ! systemctl list-unit-files "${service}.service" &>/dev/null; then
        echo -e "${yellow}Service '${service}' not found (may already be removed)${reset}"
        return 0
    fi
    
    # Stop service if running
    if systemctl is-active --quiet "${service}.service" 2>/dev/null; then
        echo -e "${blue}Stopping ${service}...${reset}"
        systemctl stop "${service}.service" 2>/dev/null || true
    fi
    
    # Disable service if enabled
    if systemctl is-enabled --quiet "${service}.service" 2>/dev/null; then
        echo -e "${blue}Disabling ${service}...${reset}"
        systemctl disable "${service}.service" 2>/dev/null || true
    fi
    
    echo -e "${green}Service '${service}' stopped and disabled${reset}"
    return 0
}

################################################################################
# Status Tracking Functions
################################################################################

# Update status file to mark module as successful
# Usage: status_success LINE_NUMBER
status_success() {
    local line_number="$1"
    local status_file="${CENTURY_ROOT}/status.txt"
    
    if [ -z "$line_number" ]; then
        echo -e "${red}Error: Line number required for status update${reset}" >&2
        return 1
    fi
    
    if [ ! -f "$status_file" ]; then
        echo -e "${yellow}Warning: Status file not found, creating...${reset}"
        touch "$status_file"
    fi
    
    sed -i "${line_number}s/.*/0/" "$status_file" 2>/dev/null || {
        echo -e "${yellow}Warning: Could not update status file${reset}" >&2
        return 1
    }
}

################################################################################
# Logging and Command Execution Functions
################################################################################

# Execute command with logging and error handling
# Usage: logging_command "command" "success_msg" "error_msg" "log_file_prefix"
logging_command() {
    local command="$1"
    local success_msg="$2"
    local error_msg="$3"
    local log_prefix="${4:-logging}"
    local log_file="${LOGGING_DIR}/${log_prefix}.txt"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Ensure log directory exists
    mkdir -p "$LOGGING_DIR"
    
    # Log the command being executed
    echo "[$timestamp] Executing: $command" >> "$log_file"
    
    # Execute command and capture result
    if eval "$command" >> "$log_file" 2>&1; then
        echo -e "${green}✓ ${success_msg}${reset}" | tee -a "$log_file"
        echo "[$timestamp] SUCCESS: $success_msg" >> "$log_file"
        return 0
    else
        local exit_code=$?
        echo -e "${red}✗ ${error_msg}${reset}" | tee -a "$log_file"
        echo "[$timestamp] ERROR: $error_msg (exit code: $exit_code)" >> "$log_file"
        return 1
    fi
}

# Execute command without exiting on failure
# Usage: safe_execute "command" "description"
safe_execute() {
    local command="$1"
    local description="${2:-command}"
    
    echo -e "${blue}Executing: ${description}...${reset}"
    
    if eval "$command" 2>&1; then
        echo -e "${green}✓ ${description} completed${reset}"
        return 0
    else
        echo -e "${yellow}⚠ ${description} failed (continuing)${reset}"
        return 1
    fi
}

################################################################################
# Backup Functions
################################################################################

# Create backup of a file before modification
# Usage: backup_file "/path/to/file"
backup_file() {
    local file="$1"
    local backup_dir="${CENTURY_ROOT}/backups"
    local timestamp
    timestamp=$(date '+%Y%m%d_%H%M%S')
    
    if [ -z "$file" ]; then
        echo -e "${red}Error: File path required${reset}" >&2
        return 1
    fi
    
    if [ ! -f "$file" ]; then
        echo -e "${yellow}Warning: File '${file}' does not exist, skipping backup${reset}"
        return 0
    fi
    
    mkdir -p "$backup_dir"
    
    local filename
    filename=$(basename "$file")
    local backup_path="${backup_dir}/${filename}.${timestamp}.bak"
    
    if cp -p "$file" "$backup_path" 2>/dev/null; then
        echo -e "${green}✓ Backup created: ${backup_path}${reset}"
        return 0
    else
        echo -e "${red}✗ Failed to create backup of ${file}${reset}" >&2
        return 1
    fi
}

################################################################################
# Validation Functions
################################################################################

# Check if running as root
require_root() {
    if [ "$(id -u)" -ne 0 ]; then
        echo -e "${red}Error: This script must be run as root${reset}" >&2
        echo -e "${yellow}Please run with: sudo $0${reset}" >&2
        exit 1
    fi
}

# Check if a command exists
command_exists() {
    command -v "$1" &>/dev/null
}

# Verify file has expected permissions
check_permissions() {
    local file="$1"
    local expected="$2"
    
    if [ ! -e "$file" ]; then
        return 1
    fi
    
    local actual
    actual=$(stat -c "%a" "$file" 2>/dev/null)
    [ "$actual" = "$expected" ]
}

# Define a reusable yes/no prompt function
YN_prompt() {
    local prompt_msg="$1"
    local default="$2"
    local answer

    while true; do
        if [ -n "$default" ]; then
            read -rp "$prompt_msg [Y/n]: " answer
            answer="${answer:-$default}"
        else
            read -rp "$prompt_msg [y/n]: " answer
        fi

        case "$answer" in
            [Yy]|[Yy][Ee][Ss])
                return 0  # yes
                ;;
            [Nn]|[Nn][Oo])
                return 1  # no
                ;;
            *)
                echo "Please enter y or n."
                ;;
        esac
    done
}

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

require_root() {
    if [ "$(id -u)" -ne 0 ]; then
        echo -e "[ERROR] This action requires root privileges. Please run with sudo."
        exit 1
    fi
}
