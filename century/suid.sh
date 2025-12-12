#!/bin/bash
################################################################################
# Century Scripts - SUID/SGID File Auditing
# Enhanced for CyberPatriot with comprehensive privilege escalation checks
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century SUID/SGID File Auditing${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""
echo -e "${cyan}Scanning for files with elevated privileges...${reset}"
echo ""

# Initialize counters
SUID_COUNT=0
SGID_COUNT=0
SUSPICIOUS_COUNT=0

# Initialize file variables
suid_files=""
sgid_files=""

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
# Known Dangerous SUID Binaries (Immediate Security Risk)
################################################################################

declare -a DANGEROUS_SUID=(
    "nmap"
    "vim"
    "vi"
    "nano"
    "emacs"
    "find"
    "nc"
    "netcat"
    "python"
    "python2"
    "python3"
    "perl"
    "ruby"
    "php"
    "gcc"
    "g++"
    "awk"
    "gawk"
    "sed"
    "bash"
    "sh"
    "dash"
    "zsh"
    "ksh"
    "tar"
    "zip"
    "unzip"
    "gzip"
    "gunzip"
    "less"
    "more"
    "cat"
    "cp"
    "mv"
    "dd"
    "wget"
    "curl"
    "ftp"
    "socat"
    "tcpdump"
)

separator

################################################################################
# Scan for SUID Files
################################################################################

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
