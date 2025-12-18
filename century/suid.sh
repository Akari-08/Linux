#!/bin/bash
################################################################################
# Century Scripts - SUID/SGID/Capabilities Auditing & Privilege Escalation Detection
# Enhanced for CyberPatriot with comprehensive privilege escalation checks
# Covers: SUID abuse, SGID abuse, Linux capabilities, world-writable PATH dirs
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Privilege Escalation Auditing${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Initialize counters
SUID_COUNT=0
SGID_COUNT=0
SUSPICIOUS_COUNT=0
CAP_COUNT=0
PRIV_ESC_FINDINGS=0

################################################################################
# FUNCTION: Log privilege escalation finding
################################################################################
log_privesc_finding() {
    local severity="$1"
    local type="$2"
    local file="$3"
    local reason="$4"
    
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] [$type] $file" >> "${LOGGING_DIR}/privesc_audit.txt"
    [ -n "$reason" ] && echo "    Reason: $reason" >> "${LOGGING_DIR}/privesc_audit.txt"
}

################################################################################
# CHECK: Linux Capabilities (often overlooked!)
################################################################################
check_capabilities() {
    echo -e "${red}${bold}[CRITICAL] Checking Linux Capabilities${reset}"
    echo -e "${cyan}Capabilities can grant root-like powers without SUID...${reset}"
    echo ""
    
    if ! command -v getcap &>/dev/null; then
        echo -e "${yellow}getcap not found - install libcap2-bin${reset}"
        return
    fi
    
    # Dangerous capabilities
    local dangerous_caps="cap_setuid cap_setgid cap_dac_override cap_dac_read_search cap_sys_admin cap_sys_ptrace cap_chown cap_net_raw cap_net_admin"
    
    # Find all files with capabilities
    local cap_files=$(getcap -r / 2>/dev/null)
    
    if [ -n "$cap_files" ]; then
        echo -e "${cyan}Files with capabilities:${reset}"
        echo "$cap_files" | while read -r line; do
            local file=$(echo "$line" | awk '{print $1}')
            local caps=$(echo "$line" | cut -d'=' -f2-)
            
            # Check if has dangerous capabilities
            local is_dangerous=false
            for dcap in $dangerous_caps; do
                if echo "$caps" | grep -qi "$dcap"; then
                    is_dangerous=true
                    break
                fi
            done
            
            if $is_dangerous; then
                echo -e "${red}⚠ DANGEROUS: $file${reset}"
                echo -e "${red}    Capabilities: $caps${reset}"
                log_privesc_finding "CRITICAL" "CAPABILITY" "$file" "Has dangerous capability: $caps"
                ((PRIV_ESC_FINDINGS++))
                ((CAP_COUNT++))
                
                # Check specific dangerous binaries with caps
                local basename=$(basename "$file")
                case "$basename" in
                    python*|perl*|ruby*|php*|vim*|nano*|less*|tar*|node*)
                        echo -e "${red}    ⚠ SHELL ESCAPE VULNERABLE - Immediate privesc risk!${reset}"
                        ;;
                esac
            else
                echo -e "${yellow}  $file: $caps${reset}"
                ((CAP_COUNT++))
            fi
        done
    else
        echo -e "${green}✓ No files with capabilities found${reset}"
    fi
    echo ""
}

################################################################################
# CHECK: World-writable directories in PATH
################################################################################
check_path_hijacking() {
    echo -e "${yellow}${bold}[HIGH] Checking for PATH Hijacking Vulnerabilities${reset}"
    echo ""
    
    # Check each PATH directory
    IFS=':' read -ra PATH_DIRS <<< "$PATH"
    
    for dir in "${PATH_DIRS[@]}"; do
        [ ! -d "$dir" ] && continue
        
        # Check if world-writable
        local perms=$(stat -c "%a" "$dir" 2>/dev/null)
        if [ -n "$perms" ]; then
            local world_write=$((perms % 10))
            if [ $((world_write & 2)) -ne 0 ]; then
                echo -e "${red}⚠ CRITICAL: World-writable PATH directory: $dir${reset}"
                log_privesc_finding "CRITICAL" "PATH_HIJACK" "$dir" "World-writable directory in PATH"
                ((PRIV_ESC_FINDINGS++))
            fi
        fi
        
        # Check for writable files in PATH directories
        local writable_in_path=$(find "$dir" -type f -writable 2>/dev/null | head -5)
        if [ -n "$writable_in_path" ]; then
            echo -e "${yellow}⚠ Writable files in PATH directory $dir:${reset}"
            echo "$writable_in_path" | while read -r f; do
                echo -e "    $f"
            done
        fi
    done
    
    echo -e "${green}✓ PATH audit complete${reset}"
    echo ""
}

################################################################################
# CHECK: Unowned files (orphaned - potentially from removed backdoor user)
################################################################################
check_unowned_files() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for Unowned Files${reset}"
    echo ""
    
    # Files with no valid owner
    local nouser=$(find / -xdev -nouser 2>/dev/null | head -20)
    local nogroup=$(find / -xdev -nogroup 2>/dev/null | head -20)
    
    if [ -n "$nouser" ]; then
        echo -e "${yellow}⚠ Files with no owner (possible backdoor remnants):${reset}"
        echo "$nouser" | while read -r f; do
            echo -e "    $f"
        done
        log_privesc_finding "MEDIUM" "UNOWNED" "Multiple files" "No valid owner"
    fi
    
    if [ -n "$nogroup" ]; then
        echo -e "${yellow}⚠ Files with no group:${reset}"
        echo "$nogroup" | while read -r f; do
            echo -e "    $f"
        done
    fi
    
    [ -z "$nouser" ] && [ -z "$nogroup" ] && echo -e "${green}✓ No unowned files found${reset}"
    echo ""
}

################################################################################
# CHECK: World-writable files in sensitive locations
################################################################################
check_world_writable() {
    echo -e "${yellow}${bold}[HIGH] Checking for World-Writable System Files${reset}"
    echo ""
    
    # Critical files that should NEVER be world-writable
    local critical_files="/etc/passwd /etc/shadow /etc/group /etc/gshadow /etc/sudoers /etc/crontab /etc/ssh/sshd_config"
    
    for file in $critical_files; do
        [ ! -f "$file" ] && continue
        
        local perms=$(stat -c "%a" "$file" 2>/dev/null)
        local world=$((perms % 10))
        
        if [ $((world & 2)) -ne 0 ]; then
            echo -e "${red}⚠ CRITICAL: $file is WORLD-WRITABLE!${reset}"
            log_privesc_finding "CRITICAL" "WORLD_WRITABLE" "$file" "Critical file is world-writable"
            ((PRIV_ESC_FINDINGS++))
            
            if YN_prompt "  Fix permissions for $file?" Y; then
                chmod o-w "$file"
                echo -e "  ${green}✓ Fixed${reset}"
            fi
        fi
    done
    
    # Check /etc for world-writable files
    local etc_writable=$(find /etc -type f -perm -o+w 2>/dev/null)
    if [ -n "$etc_writable" ]; then
        echo -e "${yellow}⚠ World-writable files in /etc:${reset}"
        echo "$etc_writable" | head -10 | while read -r f; do
            echo -e "    $f"
        done
    fi
    
    echo -e "${green}✓ World-writable check complete${reset}"
    echo ""
}

################################################################################
# CHECK: Sticky bit missing on world-writable directories
################################################################################
check_sticky_bit() {
    echo -e "${yellow}${bold}[HIGH] Checking for Missing Sticky Bit${reset}"
    echo ""
    
    # Find world-writable directories without sticky bit
    local missing_sticky=$(find / -xdev -type d -perm -0002 ! -perm -1000 2>/dev/null | head -20)
    
    if [ -n "$missing_sticky" ]; then
        echo -e "${red}⚠ World-writable directories without sticky bit:${reset}"
        echo "$missing_sticky" | while read -r dir; do
            echo -e "${red}  • $dir${reset}"
        done
        log_privesc_finding "HIGH" "STICKY_BIT" "Missing sticky bit" ""
        ((PRIV_ESC_FINDINGS++))
        
        if YN_prompt "Set sticky bit on these directories?" Y; then
            echo "$missing_sticky" | while read -r dir; do
                chmod +t "$dir" 2>/dev/null && echo -e "${green}✓ Fixed: $dir${reset}"
            done
        fi
    else
        echo -e "${green}✓ No world-writable directories missing sticky bit${reset}"
    fi
    echo ""
}

################################################################################
# CHECK: Writable scripts in root crontabs
################################################################################
check_writable_cron_scripts() {
    echo -e "${yellow}${bold}[HIGH] Checking for Writable Cron Scripts${reset}"
    echo ""
    
    # Check crontab and cron.d for scripts that are writable
    local cron_files="/etc/crontab"
    
    # Add cron.d files
    if [ -d /etc/cron.d ]; then
        cron_files="$cron_files $(ls /etc/cron.d/* 2>/dev/null)"
    fi
    
    for cron_file in $cron_files; do
        [ ! -f "$cron_file" ] && continue
        
        # Extract commands from crontab
        local cmds=$(grep -v "^#" "$cron_file" 2>/dev/null | awk '{for(i=6;i<=NF;i++) printf $i" "; print ""}' | grep -v "^$")
        
        echo "$cmds" | while read -r cmd; do
            [ -z "$cmd" ] && continue
            
            # Extract the first word (script/command)
            local script=$(echo "$cmd" | awk '{print $1}')
            
            # Skip shell builtins and common commands using case statement
            case "$script" in
                test|\[|if|then|else|fi|cd|echo) continue ;;
            esac
            
            # Check if it's a file and if it's writable by others
            if [ -f "$script" ]; then
                local perms=$(stat -c "%a" "$script" 2>/dev/null)
                local world_write=$((perms % 10))
                local group_write=$((perms / 10 % 10))
                
                if [ $((world_write & 2)) -ne 0 ]; then
                    echo -e "${red}⚠ World-writable script in cron: $script${reset}"
                    log_privesc_finding "CRITICAL" "WRITABLE_CRON" "$script" "world-writable"
                    ((PRIV_ESC_FINDINGS++))
                elif [ $((group_write & 2)) -ne 0 ]; then
                    local group=$(stat -c "%G" "$script" 2>/dev/null)
                    echo -e "${yellow}⚠ Group-writable script in cron: $script (group: $group)${reset}"
                fi
            fi
        done
    done
    
    echo -e "${green}✓ Cron script writability check complete${reset}"
    echo ""
}

################################################################################
# CHECK: NFS shares with no_root_squash
################################################################################
check_nfs_root_squash() {
    echo -e "${cyan}${bold}[MEDIUM] Checking NFS Exports${reset}"
    echo ""
    
    if [ -f /etc/exports ]; then
        local no_root=$(grep -v "^#" /etc/exports 2>/dev/null | grep "no_root_squash")
        
        if [ -n "$no_root" ]; then
            echo -e "${red}⚠ NFS exports with no_root_squash (privilege escalation risk):${reset}"
            echo "$no_root"
            log_privesc_finding "HIGH" "NFS" "no_root_squash" "$no_root"
            ((PRIV_ESC_FINDINGS++))
        else
            echo -e "${green}✓ No dangerous NFS exports found${reset}"
        fi
    else
        echo -e "${dim}NFS exports not configured${reset}"
    fi
    echo ""
}

################################################################################
# CHECK: Docker socket access
################################################################################
check_docker_socket() {
    echo -e "${red}${bold}[CRITICAL] Checking Docker Socket Access${reset}"
    echo ""
    
    local docker_sock="/var/run/docker.sock"
    
    if [ -S "$docker_sock" ]; then
        local perms=$(stat -c "%a" "$docker_sock" 2>/dev/null)
        local group=$(stat -c "%G" "$docker_sock" 2>/dev/null)
        
        echo -e "${cyan}Docker socket exists: $docker_sock${reset}"
        echo -e "${cyan}Permissions: $perms, Group: $group${reset}"
        
        # Check who can access docker
        if [ "$group" = "docker" ]; then
            local docker_users=$(getent group docker 2>/dev/null | cut -d: -f4)
            if [ -n "$docker_users" ]; then
                echo -e "${cyan}ℹ Users with docker access (note: equivalent to root privileges):${reset}"
                echo -e "${cyan}    $docker_users${reset}"
                echo -e "${cyan}    (This may be intentional - verify with scenario requirements)${reset}"
                log_privesc_finding "INFO" "DOCKER" "docker group members" "$docker_users"
            fi
        fi
        
        # Check if world-readable/writable
        if [ $((perms % 10 & 6)) -ne 0 ]; then
            echo -e "${red}⚠ CRITICAL: Docker socket is world-accessible!${reset}"
            log_privesc_finding "CRITICAL" "DOCKER" "world-accessible docker socket" ""
            ((PRIV_ESC_FINDINGS++))
        fi
    else
        echo -e "${dim}Docker socket not found${reset}"
    fi
    
    # Check for LXC/LXD
    if [ -S "/var/lib/lxd/unix.socket" ]; then
        echo -e "${yellow}⚠ LXD socket found - users in lxd group can escalate${reset}"
        local lxd_users=$(getent group lxd 2>/dev/null | cut -d: -f4)
        if [ -n "$lxd_users" ]; then
            echo -e "${yellow}    LXD users: $lxd_users${reset}"
        fi
    fi
    echo ""
}

################################################################################
# CHECK: Setuid/setgid on scripts
################################################################################
check_suid_scripts() {
    echo -e "${red}${bold}[CRITICAL] Checking for SUID/SGID Scripts${reset}"
    echo ""
    
    # SUID on scripts is extremely dangerous
    local suid_scripts=$(find / -xdev -type f \( -perm -4000 -o -perm -2000 \) -exec file {} \; 2>/dev/null | grep -iE "script|text" | cut -d: -f1)
    
    if [ -n "$suid_scripts" ]; then
        echo -e "${red}⚠ CRITICAL: SUID/SGID scripts found!${reset}"
        echo "$suid_scripts" | while read -r script; do
            echo -e "${red}  • $script${reset}"
        done
        log_privesc_finding "CRITICAL" "SUID_SCRIPT" "SUID/SGID on scripts" "$suid_scripts"
        ((PRIV_ESC_FINDINGS++))
        
        if YN_prompt "Remove SUID/SGID from scripts?" Y; then
            echo "$suid_scripts" | while read -r script; do
                chmod u-s,g-s "$script" 2>/dev/null && echo -e "${green}✓ Fixed: $script${reset}"
            done
        fi
    else
        echo -e "${green}✓ No SUID/SGID scripts found${reset}"
    fi
    echo ""
}

################################################################################
# CHECK: Shared library injection paths
################################################################################
check_library_injection() {
    echo -e "${red}${bold}[CRITICAL] Checking for Library Injection Vectors${reset}"
    echo ""
    
    # Check /etc/ld.so.preload
    if [ -f /etc/ld.so.preload ]; then
        local content=$(cat /etc/ld.so.preload 2>/dev/null | grep -v "^#" | grep -v "^$")
        if [ -n "$content" ]; then
            echo -e "${red}⚠ CRITICAL: /etc/ld.so.preload has entries:${reset}"
            echo "$content"
            log_privesc_finding "CRITICAL" "LD_PRELOAD" "/etc/ld.so.preload" "$content"
            ((PRIV_ESC_FINDINGS++))
        fi
    fi
    
    # Check /etc/ld.so.conf.d for suspicious entries
    if [ -d /etc/ld.so.conf.d ]; then
        for conf in /etc/ld.so.conf.d/*.conf; do
            [ ! -f "$conf" ] && continue
            
            local paths=$(cat "$conf" 2>/dev/null | grep -v "^#")
            
            # Check for non-standard paths
            echo "$paths" | while read -r path; do
                [ -z "$path" ] && continue
                
                if ! echo "$path" | grep -qE "^/usr/|^/lib"; then
                    echo -e "${yellow}⚠ Non-standard library path in $conf: $path${reset}"
                    
                    # Check if path is writable
                    if [ -d "$path" ]; then
                        local perms=$(stat -c "%a" "$path" 2>/dev/null)
                        if [ $((perms % 10 & 2)) -ne 0 ]; then
                            echo -e "${red}    ⚠ Path is world-writable!${reset}"
                            log_privesc_finding "CRITICAL" "LIB_PATH" "Writable library path" "$path"
                            ((PRIV_ESC_FINDINGS++))
                        fi
                    fi
                fi
            done
        done
    fi
    
    # Check LD_LIBRARY_PATH in environment files
    local ld_env=$(grep -rn "LD_LIBRARY_PATH\|LD_PRELOAD" /etc/environment /etc/profile /etc/profile.d/* /etc/bash.bashrc 2>/dev/null | grep -v "^#")
    if [ -n "$ld_env" ]; then
        echo -e "${red}⚠ LD_* variables in system environment:${reset}"
        echo "$ld_env"
        log_privesc_finding "HIGH" "LD_ENV" "LD_* in environment" "$ld_env"
        ((PRIV_ESC_FINDINGS++))
    fi
    
    echo -e "${green}✓ Library injection check complete${reset}"
    echo ""
}

################################################################################
# CHECK: Kernel module loading permissions
################################################################################
check_module_loading() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Kernel Module Loading${reset}"
    echo ""
    
    # Check if modules can be loaded
    local modules_disabled=$(sysctl -n kernel.modules_disabled 2>/dev/null)
    if [ "$modules_disabled" = "1" ]; then
        echo -e "${green}✓ Kernel module loading is disabled${reset}"
    else
        echo -e "${cyan}Kernel module loading is enabled (normal for most systems)${reset}"
        
        # Check who can load modules
        # Typically only root, but check for unusual configurations
        
        # Check for modprobe.d blacklist bypasses
        local install_cmds=$(grep -rn "install.*modprobe" /etc/modprobe.d/ 2>/dev/null | grep -v "install.*\/bin\/true\|install.*\/bin\/false")
        if [ -n "$install_cmds" ]; then
            echo -e "${yellow}⚠ Unusual module install directives:${reset}"
            echo "$install_cmds"
        fi
    fi
    echo ""
}

################################################################################
# Run all privilege escalation checks first
################################################################################

echo -e "${cyan}Scanning for privilege escalation vectors...${reset}"
echo ""

check_capabilities
check_path_hijacking
check_world_writable
check_unowned_files

# Enhanced checks
check_sticky_bit
check_writable_cron_scripts
check_nfs_root_squash
check_docker_socket
check_suid_scripts
check_library_injection
check_module_loading

separator

################################################################################
# Comprehensive SUID/SGID Whitelist (Known Safe Binaries)
################################################################################

declare -a SUID_WHITELIST=(
    # Core authentication and sudo
    "/usr/bin/sudo"
    "/usr/bin/pkexec"
    "/usr/lib/policykit-1/polkit-agent-helper-1"
    
    # Password management
    "/usr/bin/passwd"
    "/usr/bin/chfn"
    "/usr/bin/chsh"
    "/usr/bin/newgrp"
    "/usr/bin/gpasswd"
    
    # Network utilities
    "/bin/ping"
    "/bin/ping6"
    "/usr/bin/ping"
    "/usr/bin/traceroute6.iputils"
    
    # System utilities
    "/bin/su"
    "/usr/bin/su"
    "/bin/mount"
    "/bin/umount"
    "/usr/bin/mount"
    "/usr/bin/umount"
    
    # Filesystem utilities
    "/usr/bin/fusermount"
    "/usr/bin/fusermount3"
    "/usr/lib/dbus-1.0/dbus-daemon-launch-helper"
    
    # X11 and desktop
    "/usr/lib/xorg/Xorg.wrap"
    "/usr/bin/at"
    "/usr/bin/crontab"
    
    # Systemd
    "/usr/bin/systemctl"
    "/usr/bin/journalctl"
    
    # Other common
    "/usr/bin/chage"
    "/usr/bin/expiry"
    "/usr/lib/openssh/ssh-keysign"
)

declare -a SGID_WHITELIST=(
    "/usr/bin/wall"
    "/usr/bin/write"
    "/usr/bin/ssh-agent"
    "/usr/bin/locate"
    "/usr/bin/mlocate"
    "/usr/bin/chage"
    "/usr/bin/expiry"
    "/usr/bin/crontab"
    "/usr/bin/dotlockfile"
    "/usr/bin/mail-lock"
    "/usr/bin/mail-unlock"
    "/usr/bin/mail-touchlock"
)

################################################################################
# Known Dangerous SUID Binaries (GTFOBins - Immediate Security Risk)
################################################################################

declare -a DANGEROUS_SUID=(
    # Shells
    "bash" "sh" "dash" "zsh" "ksh" "csh" "tcsh" "fish"
    # Text editors (shell escape)
    "vim" "vi" "nvim" "nano" "emacs" "pico" "ed" "ex"
    # Interpreters
    "python" "python2" "python3" "perl" "ruby" "php" "lua" "node"
    # Compilers
    "gcc" "g++" "cc" "clang"
    # Text processing (shell escape)
    "awk" "gawk" "mawk" "nawk" "sed"
    # File viewers (shell escape)
    "less" "more" "most" "view"
    # File operations
    "cp" "mv" "dd" "cat" "tee" "head" "tail"
    # Archive tools
    "tar" "zip" "unzip" "gzip" "gunzip" "bzip2" "7z"
    # Network tools
    "nc" "ncat" "netcat" "socat" "wget" "curl" "ftp" "tftp"
    "nmap" "tcpdump" "wireshark" "tshark"
    # System tools with privesc potential
    "find" "xargs" "time" "timeout" "strace" "ltrace"
    "docker" "lxc" "snap"
    # Package managers
    "apt" "apt-get" "dpkg" "yum" "rpm" "pip" "pip3" "gem" "npm"
    # Misc dangerous
    "env" "nice" "ionice" "taskset"
    "screen" "tmux" "script"
    "git" "hg" "svn"
    "make" "cmake"
    "man" "info"
    "journalctl" "systemctl"
    "mysql" "psql" "sqlite3"
    "flock" "xdg-open"
)

separator

echo -e "${cyan}${bold}Scanning for SUID/SGID files...${reset}"
echo ""

# Use mapfile to handle all filenames safely
mapfile -t suid_array < <(find / -type f -perm -4000 2>/dev/null)
SUID_COUNT=${#suid_array[@]}

if [ $SUID_COUNT -eq 0 ]; then
    echo -e "${green}✓ No SUID files found${reset}"
else
    echo -e "${cyan}Found ${SUID_COUNT} SUID file(s)${reset}"
    echo ""
    
    echo -e "${cyan}Analyzing SUID files...${reset}"
    echo ""
    
    # Save all SUID files to log
    printf "%s\n" "${suid_array[@]}" > "${LOGGING_DIR}/suid_files.txt"
    
    # Check each SUID file
    for suid_file in "${suid_array[@]}"; do
        [ -z "$suid_file" ] && continue
        
        # Get file info
        perms=$(ls -l "$suid_file" 2>/dev/null | awk '{print $1}')
        owner=$(ls -l "$suid_file" 2>/dev/null | awk '{print $3}')
        
        # Check if it's in whitelist
        is_whitelisted=false
        for safe in "${SUID_WHITELIST[@]}"; do
            if [ "$suid_file" = "$safe" ]; then
                is_whitelisted=true
                break
            fi
        done
        
        # Check if it's dangerous
        is_dangerous=false
        filename=$(basename "$suid_file")
        for dangerous in "${DANGEROUS_SUID[@]}"; do
            if [[ "$filename" == "$dangerous"* ]]; then
                is_dangerous=true
                break
            fi
        done
        
        if $is_dangerous; then
            SUSPICIOUS_COUNT=$((SUSPICIOUS_COUNT + 1))
            echo -e "${red}⚠ DANGEROUS: $suid_file${reset}"
            echo -e "  ${red}Permissions: $perms | Owner: $owner${reset}"
            echo -e "  ${red}This binary with SUID is a privilege escalation risk!${reset}"
            echo "$suid_file" >> "${LOGGING_DIR}/dangerous_suid.txt"
            echo ""
        elif ! $is_whitelisted; then
            SUSPICIOUS_COUNT=$((SUSPICIOUS_COUNT + 1))
            echo -e "${yellow}⚠ Unusual: $suid_file${reset}"
            echo -e "  ${yellow}Permissions: $perms | Owner: $owner${reset}"
            echo "$suid_file" >> "${LOGGING_DIR}/unusual_suid.txt"
            echo ""
        else
            echo -e "${dim}✓ $suid_file (whitelisted)${reset}"
        fi
    done <<< "$suid_files"
fi

separator

################################################################################
# Scan for SGID Files
################################################################################

echo -e "${cyan}${bold}Scanning for SGID files...${reset}"
echo ""

# Find all SGID files into array
mapfile -t sgid_array < <(find / -type f -perm -2000 2>/dev/null)
SGID_COUNT=${#sgid_array[@]}

if [ $SGID_COUNT -eq 0 ]; then
    echo -e "${green}✓ No SGID files found${reset}"
else
    echo -e "${cyan}Found ${SGID_COUNT} SGID file(s)${reset}"
    echo ""
    
    # Save all SGID files to log
    printf "%s\n" "${sgid_array[@]}" > "${LOGGING_DIR}/sgid_files.txt"
    
    # Check unusual SGID files
    for sgid_file in "${sgid_array[@]}"; do
        [ -z "$sgid_file" ] && continue
        
        # Check if it's in whitelist
        is_whitelisted=false
        for safe in "${SGID_WHITELIST[@]}"; do
            if [ "$sgid_file" = "$safe" ]; then
                is_whitelisted=true
                break
            fi
        done
        
        if ! $is_whitelisted; then
            perms=$(ls -l "$sgid_file" 2>/dev/null | awk '{print $1}')
            group=$(ls -l "$sgid_file" 2>/dev/null | awk '{print $4}')
            echo -e "${yellow}⚠ Unusual SGID: $sgid_file${reset}"
            echo -e "  ${yellow}Permissions: $perms | Group: $group${reset}"
            echo ""
        fi
    done
fi

separator

################################################################################
# Interactive Remediation
################################################################################

if [ $SUSPICIOUS_COUNT -gt 0 ]; then
    echo -e "${red}${bold}Found ${SUSPICIOUS_COUNT} suspicious SUID/SGID file(s)!${reset}"
    echo ""
    
    if [ -f "${LOGGING_DIR}/dangerous_suid.txt" ]; then
        echo -e "${red}Dangerous SUID binaries found:${reset}"
        while read -r file; do
            [ -z "$file" ] && continue
            echo -e "  ${red}• $file${reset}"
        done < "${LOGGING_DIR}/dangerous_suid.txt"
        echo ""
        
        if YN_prompt "Remove SUID bit from dangerous binaries?" Y; then
            while read -r file; do
                [ -z "$file" ] && continue
                if [ -f "$file" ]; then
                    echo -e "${blue}Removing SUID from: $file${reset}"
                    if chmod u-s "$file" 2>/dev/null; then
                        echo -e "${green}✓ SUID removed${reset}"
                        echo "$(date '+%Y-%m-%d %H:%M:%S') - Removed SUID: $file" >> "${LOGGING_DIR}/suid_removed.txt"
                    else
                        echo -e "${red}✗ Failed to remove SUID${reset}"
                    fi
                fi
            done < "${LOGGING_DIR}/dangerous_suid.txt"
        fi
    fi
fi

separator

################################################################################
# Summary
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        SUID/SGID Audit Summary${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

echo -e "${cyan}Total SUID files: ${SUID_COUNT}${reset}"
echo -e "${cyan}Total SGID files: ${SGID_COUNT}${reset}"
echo -e "${red}Suspicious files: ${SUSPICIOUS_COUNT}${reset}"
echo ""

if [ $SUSPICIOUS_COUNT -eq 0 ]; then
    echo -e "${green}✓ No suspicious SUID/SGID files found${reset}"
else
    echo -e "${yellow}⚠ Review suspicious files manually${reset}"
fi

echo ""
echo -e "${cyan}Logs saved to:${reset}"
echo -e "  ${cyan}• ${LOGGING_DIR}/suid_files.txt${reset}"
echo -e "  ${cyan}• ${LOGGING_DIR}/sgid_files.txt${reset}"
echo -e "  ${cyan}• ${LOGGING_DIR}/dangerous_suid.txt${reset}"
echo -e "  ${cyan}• ${LOGGING_DIR}/unusual_suid.txt${reset}"
echo ""

echo -e "${yellow}Common SUID exploitation commands to check:${reset}"
echo -e "  ${cyan}• GTFOBins: https://gtfobins.github.io/${reset}"
echo -e "  ${cyan}• Check each unusual binary for escalation vectors${reset}"
echo ""

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

exit 0
