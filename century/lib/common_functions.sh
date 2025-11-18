#!/bin/bash
################################################################################
# Century Scripts - Enhanced Common Functions Library
# Provides reusable bash functions for CyberPatriot competition hardening
# Features: logging, error handling, user interaction, backup/restore
################################################################################

# Determine script directory
if [ -n "$BASH_SOURCE" ]; then
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    CENTURY_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
else
    CENTURY_ROOT="$HOME/Linux/century"
fi

# Configuration
LOG_DIR="${CENTURY_ROOT}/logging"
BACKUP_DIR="${CENTURY_ROOT}/backups"
REPORT_DIR="${CENTURY_ROOT}/reports"
STATUS_FILE="${CENTURY_ROOT}/status.txt"

# Create necessary directories
mkdir -p "$LOG_DIR" "$BACKUP_DIR" "$REPORT_DIR"

# Get primary user (real user if using sudo)
PRIMARY_USER="${SUDO_USER:-$USER}"
PRIMARY_HOME="/home/$PRIMARY_USER"

# Session timestamp for unique log/backup files
SESSION_TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
CURRENT_LOG_FILE="${LOG_DIR}/session_${SESSION_TIMESTAMP}.log"

# Initialize tracking arrays
declare -a ACTIONS_PERFORMED
declare -a ERRORS_OCCURRED
declare -a WARNINGS_ISSUED
declare -a FILES_MODIFIED
declare -a FINDINGS_FOUND

################################################################################
# Color Codes - ANSI escape sequences for colored output
################################################################################

# Foreground colors
readonly COLOR_BLACK="\e[30m"
readonly COLOR_RED="\e[31m"
readonly COLOR_GREEN="\e[32m"
readonly COLOR_YELLOW="\e[33m"
readonly COLOR_BLUE="\e[34m"
readonly COLOR_MAGENTA="\e[35m"
readonly COLOR_CYAN="\e[36m"
readonly COLOR_WHITE="\e[37m"

# Bright colors
readonly COLOR_BRIGHT_BLACK="\e[90m"
readonly COLOR_BRIGHT_RED="\e[91m"
readonly COLOR_BRIGHT_GREEN="\e[92m"
readonly COLOR_BRIGHT_YELLOW="\e[93m"
readonly COLOR_BRIGHT_BLUE="\e[94m"
readonly COLOR_BRIGHT_MAGENTA="\e[95m"
readonly COLOR_BRIGHT_CYAN="\e[96m"
readonly COLOR_BRIGHT_WHITE="\e[97m"

# Background colors
readonly COLOR_BG_RED="\e[41m"
readonly COLOR_BG_GREEN="\e[42m"
readonly COLOR_BG_YELLOW="\e[43m"
readonly COLOR_BG_BLUE="\e[44m"

# Text formatting
readonly FORMAT_BOLD="\e[1m"
readonly FORMAT_DIM="\e[2m"
readonly FORMAT_UNDERLINE="\e[4m"
readonly FORMAT_BLINK="\e[5m"
readonly FORMAT_RESET="\e[0m"

################################################################################
# Logging Functions
################################################################################

# Initialize logging system
init_logging() {
    local module_name="${1:-century}"
    
    # Create log file with header
    {
        echo "================================================================================"
        echo "Century Scripts Execution Log - Module: $module_name"
        echo "Session Started: $(date '+%Y-%m-%d %H:%M:%S')"
        echo "User: $PRIMARY_USER"
        echo "================================================================================"
        echo ""
    } > "$CURRENT_LOG_FILE"
    
    log_info "Logging initialized: $CURRENT_LOG_FILE"
}

# Log message with timestamp and level
log_message() {
    local level="$1"
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Write to log file
    echo "[$timestamp] [$level] $message" >> "$CURRENT_LOG_FILE"
}

# Log info message (blue)
log_info() {
    local message="$*"
    echo -e "${COLOR_BLUE}[INFO]${FORMAT_RESET} $message"
    log_message "INFO" "$message"
}

# Log success message (green)
log_success() {
    local message="$*"
    echo -e "${COLOR_BRIGHT_GREEN}[SUCCESS]${FORMAT_RESET} $message"
    log_message "SUCCESS" "$message"
}

# Log warning message (yellow)
log_warning() {
    local message="$*"
    echo -e "${COLOR_YELLOW}[WARNING]${FORMAT_RESET} $message"
    log_message "WARNING" "$message"
    WARNINGS_ISSUED+=("$message")
}

# Log error message (red)
log_error() {
    local message="$*"
    echo -e "${COLOR_BRIGHT_RED}[ERROR]${FORMAT_RESET} $message"
    log_message "ERROR" "$message"
    ERRORS_OCCURRED+=("$message")
}

# Log critical message (magenta background)
log_critical() {
    local message="$*"
    echo -e "${COLOR_BG_RED}${COLOR_WHITE}[CRITICAL]${FORMAT_RESET} $message"
    log_message "CRITICAL" "$message"
    ERRORS_OCCURRED+=("CRITICAL: $message")
}

# Log action performed
log_action() {
    local action_type="$1"
    local description="$2"
    local details="${3:-}"
    
    local message="[$action_type] $description"
    if [ -n "$details" ]; then
        message="$message | Details: $details"
    fi
    
    log_success "$message"
    ACTIONS_PERFORMED+=("$message")
}

# Log security finding
log_finding() {
    local severity="$1"    # LOW, MEDIUM, HIGH, CRITICAL
    local finding_type="$2"
    local description="$3"
    local details="${4:-}"
    
    local message="[$severity] [$finding_type] $description"
    if [ -n "$details" ]; then
        message="$message | Details: $details"
    fi
    
    case "$severity" in
        CRITICAL|HIGH)
            log_error "$message"
            ;;
        MEDIUM)
            log_warning "$message"
            ;;
        LOW)
            log_info "$message"
            ;;
    esac
    
    FINDINGS_FOUND+=("$message")
}

################################################################################
# Display Functions
################################################################################

# Print a banner with text
print_banner() {
    local text="$1"
    local color="${2:-$COLOR_BLUE}"
    local width=80
    
    echo ""
    echo -e "${color}$(printf '=%.0s' {1..80})${FORMAT_RESET}"
    printf "${color}%*s${FORMAT_RESET}\n" $(((${#text}+$width)/2)) "$text"
    echo -e "${color}$(printf '=%.0s' {1..80})${FORMAT_RESET}"
    echo ""
}

# Print a section header
print_section() {
    local title="$1"
    local color="${2:-$COLOR_CYAN}"
    
    echo ""
    echo -e "${color}$(printf '─%.0s' {1..80})${FORMAT_RESET}"
    echo -e "${color}▶ ${title}${FORMAT_RESET}"
    echo -e "${color}$(printf '─%.0s' {1..80})${FORMAT_RESET}"
    echo ""
}

# Print status with icon
print_status() {
    local message="$1"
    local status="${2:-info}"  # success, error, warning, info
    
    case "$status" in
        success)
            echo -e "${COLOR_BRIGHT_GREEN}✓${FORMAT_RESET} $message"
            ;;
        error)
            echo -e "${COLOR_BRIGHT_RED}✗${FORMAT_RESET} $message"
            ;;
        warning)
            echo -e "${COLOR_YELLOW}⚠${FORMAT_RESET} $message"
            ;;
        info)
            echo -e "${COLOR_BLUE}ℹ${FORMAT_RESET} $message"
            ;;
        *)
            echo -e "• $message"
            ;;
    esac
}

# Print separator line
print_separator() {
    echo ""
    echo -e "${COLOR_BLUE}$(printf '█%.0s' {1..80})${FORMAT_RESET}"
    echo ""
}

################################################################################
# User Interaction Functions
################################################################################

# Prompt user for yes/no confirmation
confirm_action() {
    local prompt="$1"
    local default="${2:-n}"  # y or n
    
    local suffix
    if [ "$default" = "y" ]; then
        suffix="[Y/n]"
    else
        suffix="[y/N]"
    fi
    
    while true; do
        read -p "$(echo -e "${COLOR_CYAN}${prompt} ${suffix}:${FORMAT_RESET} ")" response
        
        # Use default if empty response
        if [ -z "$response" ]; then
            response="$default"
        fi
        
        case "${response,,}" in  # Convert to lowercase
            y|yes)
                return 0
                ;;
            n|no)
                return 1
                ;;
            *)
                echo -e "${COLOR_YELLOW}Please enter 'yes' or 'no'${FORMAT_RESET}"
                ;;
        esac
    done
}

# Prompt user for confirmation with explicit yes/no (no default)
confirm_action_explicit() {
    local prompt="$1"
    
    while true; do
        read -p "$(echo -e "${COLOR_CYAN}${prompt} [yes/no]:${FORMAT_RESET} ")" response
        
        case "${response,,}" in
            yes|y)
                return 0
                ;;
            no|n)
                return 1
                ;;
            *)
                echo -e "${COLOR_YELLOW}Please explicitly enter 'yes' or 'no'${FORMAT_RESET}"
                ;;
        esac
    done
}

# Prompt user to continue
prompt_continue() {
    local message="${1:-Press any key to continue}"
    read -n 1 -s -r -p "$(echo -e "${COLOR_CYAN}${message}...${FORMAT_RESET}")"
    echo ""
}

# Display a menu and get user selection
display_menu() {
    local title="$1"
    shift
    local options=("$@")
    
    print_section "$title"
    
    local i=1
    for option in "${options[@]}"; do
        echo -e "  ${COLOR_YELLOW}${i}.${FORMAT_RESET} $option"
        ((i++))
    done
    echo -e "  ${COLOR_YELLOW}0.${FORMAT_RESET} Cancel/Go back"
    echo ""
}

# Get numeric input with validation
get_numeric_input() {
    local prompt="$1"
    local min="${2:-0}"
    local max="${3:-999}"
    
    while true; do
        read -p "$(echo -e "${COLOR_CYAN}${prompt}:${FORMAT_RESET} ")" response
        
        if [[ "$response" =~ ^[0-9]+$ ]] && [ "$response" -ge "$min" ] && [ "$response" -le "$max" ]; then
            echo "$response"
            return 0
        else
            echo -e "${COLOR_YELLOW}Please enter a number between $min and $max${FORMAT_RESET}"
        fi
    done
}

################################################################################
# Backup and Recovery Functions
################################################################################

# Create backup of a file
backup_file() {
    local file_path="$1"
    local description="${2:-backup}"
    
    if [ ! -f "$file_path" ]; then
        log_warning "Cannot backup $file_path - file does not exist"
        return 1
    fi
    
    local filename=$(basename "$file_path")
    local backup_path="${BACKUP_DIR}/${filename}.backup_${SESSION_TIMESTAMP}"
    
    if cp -p "$file_path" "$backup_path" 2>/dev/null; then
        log_success "Backed up $file_path to $backup_path"
        
        # Create metadata file
        {
            echo "Original: $file_path"
            echo "Backup: $backup_path"
            echo "Timestamp: $SESSION_TIMESTAMP"
            echo "Description: $description"
        } > "${backup_path}.meta"
        
        FILES_MODIFIED+=("$file_path")
        return 0
    else
        log_error "Failed to backup $file_path"
        return 1
    fi
}

# Restore file from backup
restore_file() {
    local backup_path="$1"
    
    if [ ! -f "$backup_path" ]; then
        log_error "Backup file not found: $backup_path"
        return 1
    fi
    
    # Read original path from metadata
    local meta_file="${backup_path}.meta"
    if [ -f "$meta_file" ]; then
        local original_path=$(grep "^Original:" "$meta_file" | cut -d' ' -f2-)
        
        if cp -p "$backup_path" "$original_path" 2>/dev/null; then
            log_success "Restored $original_path from backup"
            return 0
        else
            log_error "Failed to restore $original_path"
            return 1
        fi
    else
        log_error "Metadata file not found for backup: $backup_path"
        return 1
    fi
}

# List all backups from current session
list_backups() {
    echo -e "${COLOR_BLUE}Backups from current session:${FORMAT_RESET}"
    ls -lh "${BACKUP_DIR}"/*_${SESSION_TIMESTAMP} 2>/dev/null | awk '{print $9, "("$5")"}'
}

################################################################################
# System Check Functions
################################################################################

# Check if script is running as root
check_root() {
    if [ "$EUID" -ne 0 ]; then
        log_error "This script must be run as root or with sudo"
        return 1
    fi
    return 0
}

# Require root access or exit
require_root() {
    if ! check_root; then
        echo -e "${COLOR_BRIGHT_RED}Please run with sudo: sudo $0${FORMAT_RESET}"
        exit 1
    fi
}

# Check if command exists
command_exists() {
    local command="$1"
    command -v "$command" >/dev/null 2>&1
}

# Check if package is installed
package_installed() {
    local package="$1"
    dpkg -l | grep -q "^ii  $package "
}

# Install package with confirmation
install_package() {
    local package="$1"
    local auto_confirm="${2:-false}"
    
    if package_installed "$package"; then
        log_info "Package $package is already installed"
        return 0
    fi
    
    if [ "$auto_confirm" != "true" ]; then
        if ! confirm_action "Install package '$package'?" y; then
            log_info "Skipped installation of $package"
            return 1
        fi
    fi
    
    log_info "Installing $package..."
    if apt-get install -y "$package" >> "$CURRENT_LOG_FILE" 2>&1; then
        log_success "Successfully installed $package"
        log_action "PACKAGE_INSTALLED" "$package"
        return 0
    else
        log_error "Failed to install $package"
        return 1
    fi
}

################################################################################
# Command Execution Functions
################################################################################

# Execute command with logging and error handling
execute_command() {
    local command="$1"
    local success_msg="${2:-Command executed successfully}"
    local error_msg="${3:-Command failed}"
    local log_file="${4:-$CURRENT_LOG_FILE}"
    
    log_info "Executing: $command"
    
    if eval "$command" >> "$log_file" 2>&1; then
        log_success "$success_msg"
        return 0
    else
        log_error "$error_msg"
        return 1
    fi
}

# Execute command with retry logic
execute_with_retry() {
    local command="$1"
    local max_retries="${2:-3}"
    local retry_delay="${3:-2}"
    
    local attempt=1
    while [ $attempt -le $max_retries ]; do
        log_info "Attempt $attempt of $max_retries: $command"
        
        if eval "$command" >> "$CURRENT_LOG_FILE" 2>&1; then
            log_success "Command succeeded on attempt $attempt"
            return 0
        fi
        
        if [ $attempt -lt $max_retries ]; then
            log_warning "Command failed, retrying in ${retry_delay}s..."
            sleep "$retry_delay"
        fi
        
        ((attempt++))
    done
    
    log_error "Command failed after $max_retries attempts"
    return 1
}

################################################################################
# Status and Reporting Functions
################################################################################

# Update status file for century.py integration
update_status() {
    local line_number="$1"
    local status="$2"  # 0=success, 1=failed, 2=not tried
    
    if [ -f "$STATUS_FILE" ]; then
        sed -i "${line_number}s/.*/$status/" "$STATUS_FILE"
        log_info "Updated status line $line_number to $status"
    else
        log_warning "Status file not found: $STATUS_FILE"
    fi
}

# Mark operation as successful in status file
status_success() {
    local line_number="$1"
    update_status "$line_number" "0"
}

# Mark operation as failed in status file
status_failed() {
    local line_number="$1"
    update_status "$line_number" "1"
}

# Generate execution summary report
generate_summary_report() {
    local module_name="${1:-century}"
    local report_file="${REPORT_DIR}/${module_name}_summary_${SESSION_TIMESTAMP}.txt"
    
    {
        echo "================================================================================"
        echo "CENTURY SCRIPTS EXECUTION SUMMARY - $module_name"
        echo "Generated: $(date '+%Y-%m-%d %H:%M:%S')"
        echo "================================================================================"
        echo ""
        
        echo "ACTIONS PERFORMED: ${#ACTIONS_PERFORMED[@]}"
        if [ ${#ACTIONS_PERFORMED[@]} -gt 0 ]; then
            for action in "${ACTIONS_PERFORMED[@]}"; do
                echo "  - $action"
            done
        fi
        echo ""
        
        echo "SECURITY FINDINGS: ${#FINDINGS_FOUND[@]}"
        if [ ${#FINDINGS_FOUND[@]} -gt 0 ]; then
            for finding in "${FINDINGS_FOUND[@]}"; do
                echo "  - $finding"
            done
        fi
        echo ""
        
        echo "ERRORS: ${#ERRORS_OCCURRED[@]}"
        if [ ${#ERRORS_OCCURRED[@]} -gt 0 ]; then
            for error in "${ERRORS_OCCURRED[@]}"; do
                echo "  - $error"
            done
        fi
        echo ""
        
        echo "WARNINGS: ${#WARNINGS_ISSUED[@]}"
        if [ ${#WARNINGS_ISSUED[@]} -gt 0 ]; then
            for warning in "${WARNINGS_ISSUED[@]}"; do
                echo "  - $warning"
            done
        fi
        echo ""
        
        echo "FILES MODIFIED: ${#FILES_MODIFIED[@]}"
        if [ ${#FILES_MODIFIED[@]} -gt 0 ]; then
            for file in "${FILES_MODIFIED[@]}"; do
                echo "  - $file"
            done
        fi
        echo ""
        
        echo "LOG FILE: $CURRENT_LOG_FILE"
        echo "REPORT FILE: $report_file"
        echo ""
        echo "================================================================================"
    } > "$report_file"
    
    # Display summary
    cat "$report_file"
    
    log_info "Summary report saved to: $report_file"
}

################################################################################
# Service Management Functions
################################################################################

# Check if service is active
service_is_active() {
    local service="$1"
    systemctl is-active --quiet "$service" 2>/dev/null
}

# Check if service is enabled
service_is_enabled() {
    local service="$1"
    systemctl is-enabled --quiet "$service" 2>/dev/null
}

# Stop and disable service with confirmation
disable_service() {
    local service="$1"
    local auto_confirm="${2:-false}"
    
    if ! systemctl list-unit-files | grep -q "^${service}.service"; then
        log_info "Service $service not found"
        return 1
    fi
    
    if [ "$auto_confirm" != "true" ]; then
        if ! confirm_action "Disable and stop service '$service'?" n; then
            log_info "Skipped disabling $service"
            return 1
        fi
    fi
    
    log_info "Stopping and disabling $service..."
    
    if systemctl stop "$service" 2>/dev/null && systemctl disable "$service" 2>/dev/null; then
        log_success "Successfully disabled $service"
        log_action "SERVICE_DISABLED" "$service"
        return 0
    else
        log_error "Failed to disable $service"
        return 1
    fi
}

################################################################################
# File Operations Functions
################################################################################

# Set file permissions safely with backup
set_file_permissions() {
    local file_path="$1"
    local permissions="$2"
    local description="${3:-permission change}"
    
    if [ ! -e "$file_path" ]; then
        log_warning "Cannot set permissions - file does not exist: $file_path"
        return 1
    fi
    
    # Backup before modifying
    backup_file "$file_path" "$description"
    
    if chmod "$permissions" "$file_path" 2>/dev/null; then
        log_success "Set permissions $permissions on $file_path"
        log_action "PERMISSION_CHANGED" "$file_path" "mode=$permissions"
        return 0
    else
        log_error "Failed to set permissions on $file_path"
        return 1
    fi
}

# Set file ownership safely with backup
set_file_ownership() {
    local file_path="$1"
    local owner="$2"
    local group="${3:-$owner}"
    local description="${4:-ownership change}"
    
    if [ ! -e "$file_path" ]; then
        log_warning "Cannot set ownership - file does not exist: $file_path"
        return 1
    fi
    
    # Backup before modifying
    backup_file "$file_path" "$description"
    
    if chown "$owner:$group" "$file_path" 2>/dev/null; then
        log_success "Set ownership $owner:$group on $file_path"
        log_action "PERMISSION_CHANGED" "$file_path" "owner=$owner:$group"
        return 0
    else
        log_error "Failed to set ownership on $file_path"
        return 1
    fi
}

################################################################################
# Initialization
################################################################################

# Auto-initialize logging if not already done
if [ ! -f "$CURRENT_LOG_FILE" ]; then
    init_logging "common_functions"
fi

# Export important variables
export CENTURY_ROOT
export LOG_DIR
export BACKUP_DIR
export REPORT_DIR
export PRIMARY_USER
export SESSION_TIMESTAMP
export CURRENT_LOG_FILE
