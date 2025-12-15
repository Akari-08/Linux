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

################################################################################
# CyberPatriot Shared Detection Functions
# Common patterns used across multiple hardening scripts
################################################################################

# Suspicious command patterns for backdoor detection
export SUSPICIOUS_CMD_PATTERNS="nc |ncat |netcat |/dev/tcp|/dev/udp|curl.*\||wget.*\||python.*-c|perl.*-e|ruby.*-e|bash.*-i|mkfifo|mknod.*p|socat|telnet.*\||base64.*-d|openssl.*s_client|php.*-r"

# Common backdoor ports
export BACKDOOR_PORTS="4444 5555 6666 7777 8888 9999 1337 31337 12345 54321 1234 4321 6667 6697 2222 3333 5000 8000 9000"

# GTFOBins - Commands known to allow shell escapes
export GTFOBINS_CMDS="vim vi nano emacs less more man awk gawk nawk mawk sed perl python python3 ruby php lua node ftp sftp scp rsync tar zip unzip gzip gunzip find env flock git journalctl mysql psql sqlite3 apache2 nginx cpan pip npm gem irb pry tclsh expect ash bash zsh ksh csh dash screen tmux"

# Dangerous SUID binaries
export DANGEROUS_SUID_BINS="bash sh dash zsh ksh csh tcsh fish vim vi nvim nano emacs pico ed ex python python2 python3 perl ruby php lua node gcc g++ cc clang awk gawk mawk nawk sed less more most view cp mv dd cat tee head tail tar zip unzip gzip gunzip bzip2 7z nc ncat netcat socat wget curl ftp tftp nmap tcpdump wireshark tshark find xargs time timeout strace ltrace docker lxc snap apt apt-get dpkg yum rpm pip pip3 gem npm env nice ionice taskset screen tmux script git hg svn make cmake man info journalctl systemctl mysql psql sqlite3 flock xdg-open"

# Privileged groups to audit
export PRIVILEGED_GROUPS="sudo wheel admin root docker lxd disk shadow adm staff"

# Standard login shells
export STANDARD_SHELLS="/bin/bash /bin/sh /usr/bin/bash /bin/dash /usr/sbin/nologin /bin/false /usr/bin/false /sbin/nologin"

# Log a security finding to the central log
log_security_finding() {
    local severity="$1"
    local category="$2"
    local description="$3"
    local details="${4:-}"
    
    local log_file="${LOGGING_DIR}/security_findings.txt"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo "[$timestamp] [$severity] [$category] $description" >> "$log_file"
    [ -n "$details" ] && echo "    Details: $details" >> "$log_file"
}

# Check if a file contains suspicious patterns (backdoor indicators)
check_file_for_backdoors() {
    local file="$1"
    local context="${2:-unknown}"
    
    [ ! -f "$file" ] && return 1
    
    local found=$(grep -EnH "$SUSPICIOUS_CMD_PATTERNS" "$file" 2>/dev/null | grep -v "^#")
    if [ -n "$found" ]; then
        log_security_finding "HIGH" "BACKDOOR" "Suspicious pattern in $context" "$found"
        echo "$found"
        return 0
    fi
    return 1
}

# Check for hidden files in a directory (persistence indicator)
check_hidden_files() {
    local dir="$1"
    local exclude_pattern="${2:-}"
    
    [ ! -d "$dir" ] && return 1
    
    if [ -n "$exclude_pattern" ]; then
        find "$dir" -maxdepth 2 -name ".*" -type f 2>/dev/null | grep -vE "$exclude_pattern"
    else
        find "$dir" -maxdepth 2 -name ".*" -type f 2>/dev/null
    fi
}

# Check if a port is in the backdoor ports list
is_backdoor_port() {
    local port="$1"
    echo "$BACKDOOR_PORTS" | grep -qw "$port"
}

# Check if a binary is in the dangerous SUID list
is_dangerous_suid() {
    local binary="$1"
    local basename=$(basename "$binary")
    echo "$DANGEROUS_SUID_BINS" | grep -qw "$basename"
}

# Check if a group is privileged
is_privileged_group() {
    local group="$1"
    echo "$PRIVILEGED_GROUPS" | grep -qw "$group"
}

# Check if a shell is standard
is_standard_shell() {
    local shell="$1"
    echo "$STANDARD_SHELLS" | grep -qw "$shell"
}

# Get users in a specific group
get_group_members() {
    local group="$1"
    getent group "$group" 2>/dev/null | cut -d: -f4
}

# Check for environment variable manipulation in a file
check_env_manipulation() {
    local file="$1"
    
    [ ! -f "$file" ] && return 1
    
    local found=$(grep -En "^export\s*(LD_PRELOAD|LD_LIBRARY_PATH|PATH=|HISTFILE=|HISTSIZE=0|HISTFILESIZE=0)" "$file" 2>/dev/null | grep -v "^#")
    if [ -n "$found" ]; then
        echo "$found"
        return 0
    fi
    return 1
}

# Check if a systemd service has suspicious ExecStart
check_systemd_service_backdoor() {
    local service_file="$1"
    
    [ ! -f "$service_file" ] && return 1
    
    local execstart=$(grep -i "^ExecStart" "$service_file" 2>/dev/null)
    if echo "$execstart" | grep -qiE "$SUSPICIOUS_CMD_PATTERNS|/tmp/|/var/tmp/|/dev/shm/"; then
        echo "$execstart"
        return 0
    fi
    return 1
}

# Safely check if immutable attribute is set
check_immutable() {
    local file="$1"
    
    [ ! -e "$file" ] && return 1
    
    lsattr "$file" 2>/dev/null | grep -q "^....i" && return 0
    return 1
}

# Print a pretty header for sections
print_header() {
    local title="$1"
    echo ""
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        ${title}${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
}

# Check for alias hijacking in a file
check_alias_hijacking() {
    local file="$1"
    
    [ ! -f "$file" ] && return 1
    
    local found=$(grep -En "^alias\s+(sudo|su|ssh|passwd|login|ls|ps|netstat)=" "$file" 2>/dev/null)
    if [ -n "$found" ]; then
        echo "$found"
        return 0
    fi
    return 1
}

# Detection: Check for MOTD/profile.d backdoors
check_profile_backdoors() {
    local findings=0
    
    # Check /etc/profile.d/
    if [ -d /etc/profile.d ]; then
        for script in /etc/profile.d/*.sh; do
            [ ! -f "$script" ] && continue
            if check_file_for_backdoors "$script" "profile.d script" >/dev/null; then
                ((findings++))
            fi
        done
    fi
    
    # Check /etc/update-motd.d/
    if [ -d /etc/update-motd.d ]; then
        for script in /etc/update-motd.d/*; do
            [ ! -f "$script" ] && continue
            if check_file_for_backdoors "$script" "MOTD script" >/dev/null; then
                ((findings++))
            fi
        done
    fi
    
    return $findings
}

# Get all listening ports with process info
get_listening_ports() {
    ss -tlnp 2>/dev/null | grep LISTEN | awk '{print $4 " " $6}' | sed 's/.*://'
}

# Check if a process is running
is_process_running() {
    local process="$1"
    pgrep -x "$process" >/dev/null 2>&1
}

# Safe file permission check and fix
safe_chmod() {
    local file="$1"
    local perms="$2"
    
    [ ! -e "$file" ] && return 1
    
    # Remove immutable flag if present
    chattr -i "$file" 2>/dev/null || true
    chmod "$perms" "$file" 2>/dev/null
}

# Safe ownership check and fix
safe_chown() {
    local file="$1"
    local owner="$2"
    
    [ ! -e "$file" ] && return 1
    
    # Remove immutable flag if present
    chattr -i "$file" 2>/dev/null || true
    chown "$owner" "$file" 2>/dev/null
}

################################################################################
# PHASE II ADVERSARIAL: Cross-subsystem and ultra-obscure detection helpers
# These catch Nationals-level setter tricks exploiting subsystem interactions
################################################################################

# Check if shell inheritance is enabled in a systemd unit
# Returns content if LD_PRELOAD/PATH inherited to child processes
check_systemd_env_inheritance() {
    local unit_file="$1"
    [ ! -f "$unit_file" ] && return 1
    
    # PassEnvironment inherits parent env to service
    # Environment= with dangerous vars
    local inherit=$(grep -E "^(PassEnvironment|Environment)=.*(LD_PRELOAD|LD_LIBRARY_PATH|PATH=)" "$unit_file" 2>/dev/null | grep -v "^#")
    if [ -n "$inherit" ]; then
        echo "$inherit"
        return 0
    fi
    return 1
}

# Check for condition-based activation (time bombs)
# Services that only run under specific conditions
check_conditional_activation() {
    local unit_file="$1"
    [ ! -f "$unit_file" ] && return 1
    
    # Check for activation conditions that could hide persistence
    local conditions=$(grep -E "^(ConditionPathExists|ConditionPathIsDirectory|ConditionHost|ConditionVirtualization|ConditionACPower|ConditionFirstBoot|ConditionKernelCommandLine)" "$unit_file" 2>/dev/null | grep -v "^#")
    if [ -n "$conditions" ]; then
        echo "$conditions"
        return 0
    fi
    return 1
}

# Check for ordering dependency abuse (runs before security services)
check_ordering_abuse() {
    local unit_file="$1"
    [ ! -f "$unit_file" ] && return 1
    
    # Services running before security services could disable them
    local before_security=$(grep -E "^Before=.*(auditd|apparmor|selinux|firewalld|ufw)" "$unit_file" 2>/dev/null | grep -v "^#")
    if [ -n "$before_security" ]; then
        echo "$before_security"
        return 0
    fi
    return 1
}

# Check for binfmt_misc persistence (custom binary format handlers)
check_binfmt_misc() {
    local binfmt_dir="/proc/sys/fs/binfmt_misc"
    [ ! -d "$binfmt_dir" ] && return 1
    
    local custom_handlers=""
    for handler in "$binfmt_dir"/*; do
        [ ! -f "$handler" ] && continue
        local name=$(basename "$handler")
        [ "$name" = "status" ] || [ "$name" = "register" ] && continue
        
        # Check if interpreter is suspicious
        local interpreter=$(grep "^interpreter" "$handler" 2>/dev/null | cut -d' ' -f2)
        if [ -n "$interpreter" ]; then
            if echo "$interpreter" | grep -qE "/tmp/|/var/tmp/|/home/|/dev/shm"; then
                custom_handlers="$custom_handlers$name: $interpreter\n"
            fi
        fi
    done
    
    if [ -n "$custom_handlers" ]; then
        echo -e "$custom_handlers"
        return 0
    fi
    return 1
}

# Check for D-Bus policy backdoors
check_dbus_policy_backdoors() {
    local policy_file="$1"
    [ ! -f "$policy_file" ] && return 1
    
    # Overly permissive allow rules
    local dangerous=$(grep -E '<allow\s+(send_destination|receive_sender|own)="\*"' "$policy_file" 2>/dev/null)
    if [ -n "$dangerous" ]; then
        echo "$dangerous"
        return 0
    fi
    return 1
}

# Check for subtle cron timing tricks (minutes that rarely match)
check_cron_timing_tricks() {
    local cron_entry="$1"
    
    # Cron that runs at very specific times (e.g., Feb 29, minute 59)
    if echo "$cron_entry" | grep -qE "^59\s|29\s+2\s|31\s+[469]|^[0-9]+\s+[0-9]+\s+30\s+2\s"; then
        return 0
    fi
    return 1
}

# Check for namespace escape helpers
check_namespace_isolation() {
    local unit_file="$1"
    [ ! -f "$unit_file" ] && return 1
    
    # Services that explicitly disable namespace isolation
    local ns_disabled=$(grep -E "^(PrivateTmp|PrivateDevices|ProtectSystem|ProtectHome|NoNewPrivileges)=(false|no)" "$unit_file" 2>/dev/null | grep -v "^#")
    if [ -n "$ns_disabled" ]; then
        echo "$ns_disabled"
        return 0
    fi
    return 1
}

# Check if a script sources other files (chain loading)
check_script_chain_loading() {
    local script="$1"
    [ ! -f "$script" ] && return 1
    
    # Source/dot commands that load other scripts
    local chain=$(grep -En "^\s*(\.|source)\s+" "$script" 2>/dev/null | grep -v "^#")
    if [ -n "$chain" ]; then
        echo "$chain"
        return 0
    fi
    return 1
}

# Check for boot parameter manipulation configs
check_boot_params() {
    local grub_cfg="$1"
    [ ! -f "$grub_cfg" ] && return 1
    
    # Dangerous kernel params that weaken security
    local dangerous=$(grep -E "init=|systemd\.unit=|rd\.break|rescue|single|root=" "$grub_cfg" 2>/dev/null | grep -v "^#")
    if [ -n "$dangerous" ]; then
        echo "$dangerous"
        return 0
    fi
    return 1
}

################################################################################
# PHASE III: Linux Mint 21 Specific Detection Helpers
# These catch Mint-specific setter tricks exploiting desktop/session layers
################################################################################

# Detect if running on Linux Mint
is_linux_mint() {
    [ -f /etc/linuxmint/info ] || grep -qi "mint" /etc/os-release 2>/dev/null
}

# Get Mint version info
get_mint_version() {
    if [ -f /etc/linuxmint/info ]; then
        grep "^RELEASE=" /etc/linuxmint/info 2>/dev/null | cut -d= -f2
    else
        grep "VERSION_ID" /etc/os-release 2>/dev/null | cut -d'"' -f2
    fi
}

# Check Cinnamon desktop configuration for backdoors
check_cinnamon_backdoors() {
    local config_dir="$1"
    [ ! -d "$config_dir" ] && return 1
    
    local findings=""
    
    # Check dconf database for malicious autostart
    if [ -d "$config_dir/dconf" ]; then
        local autostart=$(find "$config_dir/dconf" -type f -exec grep -l "autostart\|startup" {} \; 2>/dev/null)
        if [ -n "$autostart" ]; then
            findings="$findings\nAutostart in dconf: $autostart"
        fi
    fi
    
    # Check Cinnamon extensions for suspicious code
    local extensions_dir="$config_dir/cinnamon/extensions"
    if [ -d "$extensions_dir" ]; then
        for ext in "$extensions_dir"/*; do
            [ ! -d "$ext" ] && continue
            # Check extension.js for suspicious patterns
            if [ -f "$ext/extension.js" ]; then
                if grep -qE "eval\(|child_process|spawn|exec\(|XMLHttpRequest|fetch\(" "$ext/extension.js" 2>/dev/null; then
                    findings="$findings\nSuspicious Cinnamon extension: $(basename "$ext")"
                fi
            fi
        done
    fi
    
    if [ -n "$findings" ]; then
        echo -e "$findings"
        return 0
    fi
    return 1
}

# Check LightDM for Mint-specific backdoors
check_lightdm_mint_backdoors() {
    local lightdm_conf="/etc/lightdm/lightdm.conf"
    local slick_conf="/etc/lightdm/slick-greeter.conf"
    local findings=""
    
    # Check lightdm.conf for suspicious settings
    if [ -f "$lightdm_conf" ]; then
        # Check for autologin abuse
        local autologin=$(grep -E "^autologin-user=" "$lightdm_conf" 2>/dev/null | grep -v "^#")
        if [ -n "$autologin" ]; then
            findings="$findings\nAutologin configured: $autologin"
        fi
        
        # Check for session wrapper scripts
        local session_wrapper=$(grep -E "^session-wrapper=|^greeter-wrapper=" "$lightdm_conf" 2>/dev/null | grep -v "^#")
        if [ -n "$session_wrapper" ]; then
            findings="$findings\nSession wrapper: $session_wrapper"
        fi
        
        # Check for display setup script
        local display_setup=$(grep -E "^display-setup-script=" "$lightdm_conf" 2>/dev/null | grep -v "^#")
        if [ -n "$display_setup" ]; then
            findings="$findings\nDisplay setup script: $display_setup"
        fi
    fi
    
    # Check slick-greeter for backdoors
    if [ -f "$slick_conf" ]; then
        local background_script=$(grep -E "background=.*\.sh|background=.*\.py" "$slick_conf" 2>/dev/null)
        if [ -n "$background_script" ]; then
            findings="$findings\nSlick-greeter background script: $background_script"
        fi
    fi
    
    # Check lightdm.conf.d directory
    if [ -d /etc/lightdm/lightdm.conf.d ]; then
        for conf in /etc/lightdm/lightdm.conf.d/*.conf; do
            [ ! -f "$conf" ] && continue
            if grep -qE "session-wrapper|display-setup-script|greeter-setup-script" "$conf" 2>/dev/null; then
                findings="$findings\nLightDM override with scripts: $(basename "$conf")"
            fi
        done
    fi
    
    if [ -n "$findings" ]; then
        echo -e "$findings"
        return 0
    fi
    return 1
}

# Check Mint system tools for abuse (mintupdate, mintsources, etc.)
check_mint_tools_abuse() {
    local findings=""
    
    # Check mintupdate automation configuration
    if [ -f /etc/mintupdate.conf ] || [ -d /etc/mintupdate ]; then
        # mintupdate can be configured to run scripts
        local scripts=$(grep -rE "^script=|^pre_.*=|^post_.*=" /etc/mintupdate* 2>/dev/null | grep -v "^#")
        if [ -n "$scripts" ]; then
            findings="$findings\nmintupdate hooks: $scripts"
        fi
    fi
    
    # Check apt hooks that Mint uses
    if [ -d /etc/apt/apt.conf.d ]; then
        for hook in /etc/apt/apt.conf.d/*mintupdate* /etc/apt/apt.conf.d/*mint*; do
            [ ! -f "$hook" ] && continue
            if grep -qE "Pre-Invoke|Post-Invoke|DPkg::Post-Invoke" "$hook" 2>/dev/null; then
                local cmd=$(grep -E "(Pre-Invoke|Post-Invoke|DPkg::Post-Invoke)[^;]*" "$hook" 2>/dev/null)
                if echo "$cmd" | grep -qE "curl|wget|nc |bash|python|perl"; then
                    findings="$findings\nSuspicious Mint apt hook: $(basename "$hook")"
                fi
            fi
        done
    fi
    
    # Check Mint welcome/first-boot scripts
    if [ -d /usr/share/linuxmint/mintwelcome ]; then
        for script in /usr/share/linuxmint/mintwelcome/*.py /usr/share/linuxmint/mintwelcome/*.sh; do
            [ ! -f "$script" ] && continue
            if grep -qE "subprocess|os\.system|exec\(|eval\(" "$script" 2>/dev/null; then
                if grep -qE "curl|wget|nc |netcat|/dev/tcp" "$script" 2>/dev/null; then
                    findings="$findings\nSuspicious mintwelcome script: $(basename "$script")"
                fi
            fi
        done
    fi
    
    if [ -n "$findings" ]; then
        echo -e "$findings"
        return 0
    fi
    return 1
}

# Check Nemo file manager actions for backdoors
check_nemo_actions_backdoors() {
    local findings=""
    
    # System-wide Nemo actions
    if [ -d /usr/share/nemo/actions ]; then
        for action in /usr/share/nemo/actions/*.nemo_action; do
            [ ! -f "$action" ] && continue
            local exec=$(grep "^Exec=" "$action" 2>/dev/null | cut -d= -f2-)
            if echo "$exec" | grep -qE "bash|python|perl|nc |curl|wget|/tmp/|/var/tmp/"; then
                findings="$findings\nSuspicious system Nemo action: $(basename "$action") -> $exec"
            fi
        done
    fi
    
    # User Nemo actions
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user_actions="$home/.local/share/nemo/actions"
        if [ -d "$user_actions" ]; then
            for action in "$user_actions"/*.nemo_action; do
                [ ! -f "$action" ] && continue
                local exec=$(grep "^Exec=" "$action" 2>/dev/null | cut -d= -f2-)
                if [ -n "$exec" ]; then
                    findings="$findings\nUser Nemo action in $(basename "$home"): $(basename "$action") -> $exec"
                fi
            done
        fi
    done
    
    if [ -n "$findings" ]; then
        echo -e "$findings"
        return 0
    fi
    return 1
}

# Check NetworkManager dispatcher scripts (Mint uses NM by default)
check_nm_dispatcher_backdoors() {
    local dispatcher_dir="/etc/NetworkManager/dispatcher.d"
    local findings=""
    
    if [ -d "$dispatcher_dir" ]; then
        for script in "$dispatcher_dir"/* "$dispatcher_dir"/pre-up.d/* "$dispatcher_dir"/pre-down.d/*; do
            [ ! -f "$script" ] && continue
            [ ! -x "$script" ] && continue
            
            # Check for suspicious content
            if grep -qE "curl|wget|nc |netcat|python.*-c|perl.*-e|base64|/dev/tcp" "$script" 2>/dev/null; then
                findings="$findings\nSuspicious NM dispatcher: $(basename "$script")"
            fi
            
            # Check for scripts that run on specific interfaces (could target specific networks)
            if grep -qE "if.*\[.*IFACE.*=.*wlan|if.*\[.*IFACE.*=.*eth" "$script" 2>/dev/null; then
                if grep -qE "curl|wget|nc " "$script" 2>/dev/null; then
                    findings="$findings\nInterface-specific backdoor: $(basename "$script")"
                fi
            fi
        done
    fi
    
    if [ -n "$findings" ]; then
        echo -e "$findings"
        return 0
    fi
    return 1
}

# Check Mint-specific XDG paths and desktop files
check_mint_xdg_backdoors() {
    local findings=""
    
    # Check Mint-specific application directories
    local mint_apps="/usr/share/applications/mint-*.desktop /usr/share/applications/mintinstall.desktop"
    
    for desktop in $mint_apps; do
        [ ! -f "$desktop" ] && continue
        # Check if Exec line has been tampered
        local exec=$(grep "^Exec=" "$desktop" 2>/dev/null | head -1 | cut -d= -f2-)
        if echo "$exec" | grep -qE "bash.*-c|python.*-c|perl.*-e|nc |curl |wget "; then
            findings="$findings\nTampered Mint desktop file: $(basename "$desktop") -> $exec"
        fi
    done
    
    # Check for fake Mint applications in user dirs
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user_apps="$home/.local/share/applications"
        if [ -d "$user_apps" ]; then
            for desktop in "$user_apps"/mint*.desktop "$user_apps"/Mint*.desktop; do
                [ ! -f "$desktop" ] && continue
                findings="$findings\nUser-created Mint app in $(basename "$home"): $(basename "$desktop")"
            done
        fi
    done
    
    if [ -n "$findings" ]; then
        echo -e "$findings"
        return 0
    fi
    return 1
}

# Check xed (Mint's text editor) plugins for backdoors
check_xed_plugins_backdoors() {
    local findings=""
    
    # System xed plugins
    if [ -d /usr/lib/x86_64-linux-gnu/xed/plugins ]; then
        for plugin in /usr/lib/x86_64-linux-gnu/xed/plugins/*.py; do
            [ ! -f "$plugin" ] && continue
            if grep -qE "subprocess|os\.system|exec\(|eval\(|import socket" "$plugin" 2>/dev/null; then
                if grep -qE "connect|bind|listen|urllib|requests" "$plugin" 2>/dev/null; then
                    findings="$findings\nSuspicious xed plugin: $(basename "$plugin")"
                fi
            fi
        done
    fi
    
    # User xed plugins
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user_plugins="$home/.local/share/xed/plugins"
        if [ -d "$user_plugins" ]; then
            for plugin in "$user_plugins"/*.py; do
                [ ! -f "$plugin" ] && continue
                if grep -qE "subprocess|os\.system|exec\(|eval\(" "$plugin" 2>/dev/null; then
                    findings="$findings\nUser xed plugin in $(basename "$home"): $(basename "$plugin")"
                fi
            done
        fi
    done
    
    if [ -n "$findings" ]; then
        echo -e "$findings"
        return 0
    fi
    return 1
}

# Check Mint system reports for data exfiltration abuse
check_mintreport_abuse() {
    local findings=""
    
    # Check mintreport configuration
    if [ -f /etc/linuxmint/mintreport.conf ]; then
        if grep -qE "upload_server|remote_url|http|ftp" /etc/linuxmint/mintreport.conf 2>/dev/null; then
            local remote=$(grep -E "upload_server|remote_url|http|ftp" /etc/linuxmint/mintreport.conf 2>/dev/null)
            findings="$findings\nmintreport remote config: $remote"
        fi
    fi
    
    # Check for custom crash handlers
    if [ -d /etc/apport/crashdb.conf.d ]; then
        for conf in /etc/apport/crashdb.conf.d/*.conf; do
            [ ! -f "$conf" ] && continue
            if grep -qE "http|ftp|scp|rsync" "$conf" 2>/dev/null; then
                findings="$findings\nCustom crash database: $(basename "$conf")"
            fi
        done
    fi
    
    if [ -n "$findings" ]; then
        echo -e "$findings"
        return 0
    fi
    return 1
}

################################################################################
# PHASE IV: Scoring-Engine & Competition-Aware Detection Functions
# These catch scoring traps, over-hardening penalties, and config conflicts
################################################################################

# Check if a config value appears in multiple files (last one wins trap)
# Usage: check_config_conflict "setting_name" "file1" "file2" ...
check_config_conflict() {
    local setting="$1"
    shift
    local files=("$@")
    local found_in=""
    local count=0
    
    for file in "${files[@]}"; do
        [ ! -f "$file" ] && continue
        if grep -qE "^[^#]*${setting}" "$file" 2>/dev/null; then
            found_in="${found_in}$file "
            ((count++))
        fi
    done
    
    if [ "$count" -gt 1 ]; then
        echo "CONFLICT: $setting defined in multiple files: $found_in"
        return 0
    fi
    return 1
}

# Check if a setting is in the WRONG file (scoring won't count)
# Usage: check_setting_wrong_file "setting" "expected_file" "wrong_file"
check_setting_wrong_file() {
    local setting="$1"
    local expected_file="$2"
    local wrong_file="$3"
    
    # Check if setting is in wrong file but not in expected file
    if [ -f "$wrong_file" ] && grep -qE "^[^#]*${setting}" "$wrong_file" 2>/dev/null; then
        if [ ! -f "$expected_file" ] || ! grep -qE "^[^#]*${setting}" "$expected_file" 2>/dev/null; then
            echo "WRONG_FILE: $setting is in $wrong_file but should be in $expected_file"
            return 0
        fi
    fi
    return 1
}

# Check if a setting is commented when it should be active (scoring trap)
# Usage: check_setting_commented "file" "setting"
check_setting_commented() {
    local file="$1"
    local setting="$2"
    
    [ ! -f "$file" ] && return 1
    
    # Check if setting is commented but not active
    local commented=$(grep -E "^#.*${setting}" "$file" 2>/dev/null | head -1)
    local active=$(grep -E "^[^#]*${setting}" "$file" 2>/dev/null | head -1)
    
    if [ -n "$commented" ] && [ -z "$active" ]; then
        echo "COMMENTED: $setting appears commented in $file"
        return 0
    fi
    return 1
}

# Check if a service is enabled but masked (appears enabled, won't start)
# Usage: check_service_masked_enabled "service_name"
check_service_masked_enabled() {
    local service="$1"
    
    local is_masked=$(systemctl is-enabled "$service" 2>/dev/null | grep -q "masked" && echo "yes")
    local is_linked=$(systemctl show "$service" -p LoadState 2>/dev/null | grep -q "masked" && echo "yes")
    
    if [ "$is_masked" = "yes" ] || [ "$is_linked" = "yes" ]; then
        # Check if there's also an enable symlink
        if [ -L "/etc/systemd/system/multi-user.target.wants/${service}.service" ]; then
            echo "MASKED_BUT_LINKED: $service is masked but has enable symlink"
            return 0
        fi
    fi
    return 1
}

# Check for required system users that should NOT be disabled/removed
# Usage: check_required_user "username"
check_required_user() {
    local user="$1"
    
    # Known system users that should never be removed
    local required_users="root daemon bin sys sync games man lp mail news uucp proxy www-data backup list irc gnats nobody systemd-network systemd-resolve messagebus syslog"
    
    if echo "$required_users" | grep -qw "$user"; then
        return 0  # Is a required user
    fi
    return 1  # Not a required user
}

# Check if a user is required for scoring (competition admin)
# Usage: is_scoring_admin "username"
is_scoring_admin() {
    local user="$1"
    
    # CyberPatriot scoring users (common patterns)
    local scoring_patterns="cyberpatriot cp_ cpad admin sysadmin"
    
    for pattern in $scoring_patterns; do
        if echo "$user" | grep -qi "$pattern"; then
            return 0  # Likely a scoring admin
        fi
    done
    
    # Check if user is in sudo/admin group
    if groups "$user" 2>/dev/null | grep -qE "sudo|admin|wheel"; then
        # Could be required admin
        echo "POTENTIAL_REQUIRED_ADMIN"
        return 0
    fi
    
    return 1
}

# Check if disabling a service would break required functionality
# Usage: check_service_dependency "service_to_disable"
check_service_dependency() {
    local service="$1"
    
    # Services that are typically required for CyberPatriot
    local required_services="ssh sshd networking NetworkManager systemd-resolved dbus lightdm gdm"
    
    for req in $required_services; do
        if [ "$service" = "$req" ]; then
            echo "REQUIRED_SERVICE: $service is typically required for competition"
            return 0
        fi
    done
    
    # Check if other services depend on this one
    local dependents=$(systemctl list-dependencies --reverse "$service" 2>/dev/null | grep -v "^$service")
    if [ -n "$dependents" ]; then
        echo "HAS_DEPENDENTS: $service has dependent services"
        return 0
    fi
    
    return 1
}

# Check for duplicate config entries (last one wins trap)
# Usage: check_duplicate_config "file" "setting"
check_duplicate_config() {
    local file="$1"
    local setting="$2"
    
    [ ! -f "$file" ] && return 1
    
    local count=$(grep -cE "^[^#]*${setting}" "$file" 2>/dev/null)
    
    if [ "$count" -gt 1 ]; then
        local lines=$(grep -nE "^[^#]*${setting}" "$file" 2>/dev/null)
        echo "DUPLICATE: $setting appears $count times in $file"
        echo "Lines: $lines"
        return 0
    fi
    return 1
}

# Check if GUI settings match system config
# Usage: check_gui_config_mismatch "setting" "expected_value" "gui_source"
check_gui_config_mismatch() {
    local setting="$1"
    local sys_value="$2"
    local gui_cmd="$3"
    
    local gui_value=$(eval "$gui_cmd" 2>/dev/null)
    
    if [ -n "$gui_value" ] && [ "$gui_value" != "$sys_value" ]; then
        echo "GUI_MISMATCH: $setting: GUI=$gui_value, System=$sys_value"
        return 0
    fi
    return 1
}

# Warn before potentially dangerous operation
# Usage: warn_before_action "action" "potential_issue"
warn_before_action() {
    local action="$1"
    local issue="$2"
    
    echo -e "${yellow}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${yellow}⚠ WARNING: Potential Scoring Impact${reset}"
    echo -e "${yellow}  Action: $action${reset}"
    echo -e "${yellow}  Risk: $issue${reset}"
    echo -e "${yellow}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
}

# Check if over-hardening would break sudo access
# Usage: check_sudo_access_risk "action"
check_sudo_access_risk() {
    local action="$1"
    
    # Get current sudo users
    local sudo_users=$(getent group sudo 2>/dev/null | cut -d: -f4)
    local admin_users=$(getent group admin 2>/dev/null | cut -d: -f4)
    
    if [ -z "$sudo_users" ] && [ -z "$admin_users" ]; then
        echo "RISK: No users in sudo/admin groups - removing sudoers entries could lock out access"
        return 0
    fi
    
    return 1
}

# Check if package management would be broken
# Usage: check_apt_functionality
check_apt_functionality() {
    # Quick apt check
    if ! apt-get check &>/dev/null; then
        echo "APT_BROKEN: apt-get check failed - package management may be broken"
        return 0
    fi
    
    # Check if dpkg is in a good state
    if [ -f /var/lib/dpkg/lock-frontend ]; then
        if fuser /var/lib/dpkg/lock-frontend &>/dev/null; then
            echo "APT_LOCKED: dpkg is locked - another process may be using it"
            return 0
        fi
    fi
    
    return 0
}

# Check for config override that would negate a fix (sshd_config.d, sudoers.d, etc)
# Usage: check_dropin_override "config_dir" "setting" "expected_value"
check_dropin_override() {
    local config_dir="$1"
    local setting="$2"
    local expected_value="$3"
    
    [ ! -d "$config_dir" ] && return 1
    
    for conf in "$config_dir"/*; do
        [ ! -f "$conf" ] && continue
        
        local override=$(grep -E "^[^#]*${setting}" "$conf" 2>/dev/null | tail -1)
        if [ -n "$override" ]; then
            # Check if it contradicts expected value
            if ! echo "$override" | grep -qE "${expected_value}"; then
                echo "OVERRIDE: $conf overrides $setting with different value"
                echo "Override: $override"
                return 0
            fi
        fi
    done
    
    return 1
}

# Comprehensive pre-action safety check
# Usage: pre_action_safety_check "action_type" "target"
pre_action_safety_check() {
    local action_type="$1"
    local target="$2"
    local warnings=""
    
    case "$action_type" in
        "disable_user")
            if check_required_user "$target"; then
                warnings="${warnings}System user should not be disabled\n"
            fi
            if is_scoring_admin "$target"; then
                warnings="${warnings}May be a required admin account\n"
            fi
            ;;
        "disable_service")
            local dep_check=$(check_service_dependency "$target")
            if [ -n "$dep_check" ]; then
                warnings="${warnings}${dep_check}\n"
            fi
            ;;
        "modify_sudoers")
            local sudo_check=$(check_sudo_access_risk "$target")
            if [ -n "$sudo_check" ]; then
                warnings="${warnings}${sudo_check}\n"
            fi
            ;;
        "modify_pam")
            warnings="${warnings}PAM changes can lock out all authentication - test first\n"
            ;;
        "modify_ssh")
            local override=$(check_dropin_override "/etc/ssh/sshd_config.d" "$target" "")
            if [ -n "$override" ]; then
                warnings="${warnings}${override}\n"
            fi
            ;;
    esac
    
    if [ -n "$warnings" ]; then
        echo -e "$warnings"
        return 0
    fi
    return 1
}

# Log scoring-related warning
log_scoring_warning() {
    local category="$1"
    local description="$2"
    local recommendation="$3"
    
    local log_file="${LOGGING_DIR}/scoring_warnings.txt"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo "[$timestamp] [$category] $description" >> "$log_file"
    [ -n "$recommendation" ] && echo "    Recommendation: $recommendation" >> "$log_file"
}

# Validate sshd_config syntax before restart
validate_sshd_config() {
    if command_exists sshd; then
        if ! sshd -t &>/dev/null; then
            echo "SSHD_CONFIG_INVALID: sshd_config has syntax errors"
            sshd -t 2>&1
            return 1
        fi
    fi
    return 0
}

# Validate sudoers syntax before applying
validate_sudoers_syntax() {
    if command_exists visudo; then
        if ! visudo -c &>/dev/null; then
            echo "SUDOERS_INVALID: sudoers has syntax errors"
            visudo -c 2>&1
            return 1
        fi
    fi
    return 0
}

# Check for settings that look secure but lose points
check_false_security_settings() {
    local findings=""
    
    # ASLR set to 1 instead of 2 (looks secure but weak)
    local aslr=$(sysctl -n kernel.randomize_va_space 2>/dev/null)
    if [ "$aslr" = "1" ]; then
        findings="${findings}ASLR set to 1 (partial) - should be 2 (full)\n"
    fi
    
    # Password max days set too high (looks like it's set, but too permissive)
    local pass_max=$(grep "^PASS_MAX_DAYS" /etc/login.defs 2>/dev/null | awk '{print $2}')
    if [ -n "$pass_max" ] && [ "$pass_max" -gt 90 ]; then
        findings="${findings}PASS_MAX_DAYS=$pass_max (>90 may not get points)\n"
    fi
    
    # PermitRootLogin set to 'prohibit-password' instead of 'no'
    local root_login=$(grep -E "^PermitRootLogin" /etc/ssh/sshd_config 2>/dev/null | awk '{print $2}')
    if [ "$root_login" = "prohibit-password" ] || [ "$root_login" = "without-password" ]; then
        findings="${findings}PermitRootLogin=$root_login (may need 'no' for points)\n"
    fi
    
    if [ -n "$findings" ]; then
        echo -e "$findings"
        return 0
    fi
    return 1
}
