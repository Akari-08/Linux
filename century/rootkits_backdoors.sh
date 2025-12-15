#!/bin/bash
################################################################################
# Century Scripts - Comprehensive Rootkit, Backdoor & Persistence Detection
# Enhanced for CyberPatriot with full persistence mechanism coverage
# Covers: Rootkits, trojans, library injection, kernel modules, hidden files
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Rootkit & Persistence Detection${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Create scan results directory
SCAN_DIR="${LOGGING_DIR}/security_scans"
mkdir -p "$SCAN_DIR"

# Initialize counters
TOOLS_AVAILABLE=0
SCANS_COMPLETED=0
THREATS_FOUND=0

################################################################################
# FUNCTION: Check for LD_PRELOAD persistence
################################################################################
check_ld_preload() {
    echo -e "${red}${bold}[CRITICAL] Checking for LD_PRELOAD Persistence${reset}"
    
    # Check /etc/ld.so.preload
    if [ -f /etc/ld.so.preload ]; then
        local content=$(cat /etc/ld.so.preload 2>/dev/null | grep -v "^#" | grep -v "^$")
        if [ -n "$content" ]; then
            echo -e "${red}⚠ CRITICAL: /etc/ld.so.preload contains libraries:${reset}"
            echo "$content"
            echo "$content" >> "$SCAN_DIR/ld_preload.txt"
            ((THREATS_FOUND++))
        else
            echo -e "${green}✓ /etc/ld.so.preload is empty${reset}"
        fi
    else
        echo -e "${green}✓ /etc/ld.so.preload does not exist${reset}"
    fi
    
    # Check LD_PRELOAD environment variable system-wide
    local env_preload=$(grep -r "LD_PRELOAD" /etc/environment /etc/profile /etc/profile.d/* /etc/bash.bashrc 2>/dev/null | grep -v "^#")
    if [ -n "$env_preload" ]; then
        echo -e "${red}⚠ LD_PRELOAD set in environment files:${reset}"
        echo "$env_preload"
        ((THREATS_FOUND++))
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for library path manipulation
################################################################################
check_library_path() {
    echo -e "${yellow}${bold}[HIGH] Checking Library Path Manipulation${reset}"
    
    # Check /etc/ld.so.conf.d/ for suspicious entries
    if [ -d /etc/ld.so.conf.d ]; then
        echo -e "${cyan}Library paths configured:${reset}"
        for conf in /etc/ld.so.conf.d/*.conf; do
            [ ! -f "$conf" ] && continue
            local content=$(cat "$conf" | grep -v "^#")
            
            # Flag non-standard paths
            if echo "$content" | grep -vq "^/usr/\|^/lib"; then
                echo -e "${yellow}⚠ Unusual path in $conf:${reset}"
                echo "$content"
            fi
        done
    fi
    
    # Check for LD_LIBRARY_PATH in environment
    local lib_path=$(grep -r "LD_LIBRARY_PATH" /etc/environment /etc/profile /etc/profile.d/* 2>/dev/null | grep -v "^#")
    if [ -n "$lib_path" ]; then
        echo -e "${yellow}⚠ LD_LIBRARY_PATH set in environment:${reset}"
        echo "$lib_path"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for kernel module persistence
################################################################################
check_kernel_modules() {
    echo -e "${yellow}${bold}[HIGH] Checking Kernel Module Persistence${reset}"
    
    # List loaded modules
    echo -e "${cyan}Currently loaded modules (review for anomalies):${reset}"
    local module_count=$(lsmod | wc -l)
    echo -e "${cyan}Total modules: $((module_count - 1))${reset}"
    
    # Check for modules loaded from unusual locations
    local unusual_modules=$(cat /proc/modules | awk '{print $1}' | while read mod; do
        modinfo "$mod" 2>/dev/null | grep -E "^filename:" | grep -v "/lib/modules"
    done)
    
    if [ -n "$unusual_modules" ]; then
        echo -e "${red}⚠ Modules from unusual locations:${reset}"
        echo "$unusual_modules"
        ((THREATS_FOUND++))
    fi
    
    # Check /etc/modules-load.d/ for persistence
    if [ -d /etc/modules-load.d ]; then
        echo -e "${cyan}Modules configured to load at boot:${reset}"
        for modfile in /etc/modules-load.d/*.conf /etc/modules; do
            [ ! -f "$modfile" ] && continue
            local mods=$(cat "$modfile" | grep -v "^#" | grep -v "^$")
            if [ -n "$mods" ]; then
                echo -e "  $modfile:"
                echo "$mods" | while read m; do echo "    • $m"; done
            fi
        done
    fi
    
    # Check for module blacklist bypasses
    local whitelist=$(grep -r "install.*modprobe" /etc/modprobe.d/ 2>/dev/null | grep -v "install.*\/bin\/true\|install.*\/bin\/false")
    if [ -n "$whitelist" ]; then
        echo -e "${yellow}⚠ Unusual module install directives:${reset}"
        echo "$whitelist"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for binary replacement/trojans
################################################################################
check_binary_trojans() {
    echo -e "${yellow}${bold}[HIGH] Checking for Binary Trojans/Replacements${reset}"
    
    # Use debsums if available
    if command_exists debsums; then
        echo -e "${cyan}Running debsums to verify package integrity...${reset}"
        local changed=$(debsums -c 2>/dev/null | head -20)
        if [ -n "$changed" ]; then
            echo -e "${red}⚠ Modified files detected (first 20):${reset}"
            echo "$changed"
            echo "$changed" > "$SCAN_DIR/modified_binaries.txt"
            ((THREATS_FOUND++))
        else
            echo -e "${green}✓ No modified package files detected${reset}"
        fi
    else
        echo -e "${yellow}debsums not installed - consider: apt install debsums${reset}"
    fi
    
    # Check for suspicious binaries in PATH directories
    echo -e "${cyan}Checking for suspicious files in PATH directories...${reset}"
    
    for dir in /usr/local/bin /usr/local/sbin /bin /sbin /usr/bin /usr/sbin; do
        [ ! -d "$dir" ] && continue
        
        # Look for recently modified executables
        local recent=$(find "$dir" -type f -mtime -7 -executable 2>/dev/null)
        if [ -n "$recent" ]; then
            echo -e "${yellow}Recently modified executables in $dir (last 7 days):${reset}"
            echo "$recent" | while read f; do
                echo -e "  • $f ($(stat -c '%y' "$f" 2>/dev/null | cut -d'.' -f1))"
            done
        fi
        
        # Check for scripts masquerading as binaries
        for bin in ls ps netstat ss lsof top htop who w id; do
            local binpath="$dir/$bin"
            [ ! -f "$binpath" ] && continue
            if file "$binpath" 2>/dev/null | grep -qi "script\|text"; then
                echo -e "${red}⚠ $binpath appears to be a script (possible trojan)!${reset}"
                ((THREATS_FOUND++))
            fi
        done
    done
    echo ""
}

################################################################################
# FUNCTION: Check for hidden files in critical directories
################################################################################
check_hidden_files() {
    echo -e "${yellow}${bold}[MEDIUM] Checking for Hidden Files in Critical Directories${reset}"
    
    local critical_dirs="/usr/bin /usr/sbin /bin /sbin /etc /var /boot"
    
    for dir in $critical_dirs; do
        [ ! -d "$dir" ] && continue
        
        local hidden=$(find "$dir" -maxdepth 2 -name ".*" -type f 2>/dev/null | grep -v ".gitignore\|.placeholder")
        if [ -n "$hidden" ]; then
            echo -e "${yellow}Hidden files in $dir:${reset}"
            echo "$hidden" | head -10 | while read f; do
                echo -e "  • $f"
            done
            echo "$hidden" >> "$SCAN_DIR/hidden_system_files.txt"
        fi
    done
    
    # Check /tmp, /var/tmp, /dev/shm for hidden files
    echo -e "${cyan}Checking temporary directories...${reset}"
    local tmp_hidden=$(find /tmp /var/tmp /dev/shm -type f -name ".*" 2>/dev/null)
    if [ -n "$tmp_hidden" ]; then
        echo -e "${yellow}⚠ Hidden files in temp directories:${reset}"
        echo "$tmp_hidden" | while read f; do
            echo -e "  • $f"
        done
        ((THREATS_FOUND++))
    else
        echo -e "${green}✓ No hidden files in temp directories${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for immutable file attribute abuse
################################################################################
check_immutable_files() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for Immutable File Attribute Abuse${reset}"
    
    # Check critical files for immutable attribute
    local critical="/etc/passwd /etc/shadow /etc/group /etc/sudoers /etc/ssh/sshd_config"
    
    for file in $critical; do
        [ ! -f "$file" ] && continue
        if lsattr "$file" 2>/dev/null | grep -q "i"; then
            echo -e "${yellow}⚠ Immutable attribute set on: $file${reset}"
        fi
    done
    
    # Look for immutable files that shouldn't be
    echo -e "${cyan}Scanning for unusual immutable files...${reset}"
    local immutable=$(find / -xdev -type f -exec lsattr {} \; 2>/dev/null | grep -E "^....i" | head -20)
    if [ -n "$immutable" ]; then
        echo -e "${yellow}Files with immutable attribute:${reset}"
        echo "$immutable"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for /etc/rc.local backdoors
################################################################################
check_rc_local() {
    echo -e "${yellow}${bold}[HIGH] Checking rc.local for Backdoors${reset}"
    
    if [ -f /etc/rc.local ]; then
        local content=$(cat /etc/rc.local | grep -v "^#" | grep -v "^$" | grep -v "^exit 0")
        if [ -n "$content" ]; then
            echo -e "${yellow}⚠ Commands in /etc/rc.local:${reset}"
            echo "$content"
            
            # Check for suspicious patterns
            if echo "$content" | grep -qiE "nc |ncat|netcat|/dev/tcp|curl.*\||wget.*\||python|perl|ruby|bash.*-i"; then
                echo -e "${red}⚠ SUSPICIOUS: Potential reverse shell or downloader!${reset}"
                ((THREATS_FOUND++))
            fi
        else
            echo -e "${green}✓ rc.local is empty/default${reset}"
        fi
    else
        echo -e "${green}✓ rc.local does not exist${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for XDG autostart persistence
################################################################################
check_xdg_autostart() {
    echo -e "${cyan}${bold}[MEDIUM] Checking XDG Autostart Persistence${reset}"
    
    local autostart_dirs="/etc/xdg/autostart /home/*/.config/autostart"
    
    for dir in $autostart_dirs; do
        for autodir in $dir; do
            [ ! -d "$autodir" ] && continue
            
            local entries=$(ls "$autodir"/*.desktop 2>/dev/null)
            if [ -n "$entries" ]; then
                echo -e "${cyan}Autostart entries in $autodir:${reset}"
                for entry in $entries; do
                    local name=$(grep -m1 "^Name=" "$entry" 2>/dev/null | cut -d= -f2)
                    local exec=$(grep -m1 "^Exec=" "$entry" 2>/dev/null | cut -d= -f2)
                    echo -e "  • ${name:-Unknown}: $exec"
                    
                    # Flag suspicious exec commands
                    if echo "$exec" | grep -qiE "nc |ncat|python|perl|bash|curl|wget"; then
                        echo -e "${yellow}    ⚠ Suspicious command in autostart!${reset}"
                        ((THREATS_FOUND++))
                    fi
                done
            fi
        done
    done
    echo ""
}

################################################################################
# FUNCTION: Check for network backdoor listeners
################################################################################
check_network_backdoors() {
    echo -e "${red}${bold}[CRITICAL] Checking for Network Backdoor Listeners${reset}"
    
    # Common backdoor ports
    local backdoor_ports="4444 5555 6666 7777 8888 9999 1337 31337 12345 54321 1234 4321 6667 6697 2222 3333"
    
    echo -e "${cyan}Checking for listeners on suspicious ports...${reset}"
    for port in $backdoor_ports; do
        local listener=$(ss -tlnp 2>/dev/null | grep ":$port ")
        if [ -n "$listener" ]; then
            echo -e "${red}⚠ CRITICAL: Listener on backdoor port $port:${reset}"
            echo "$listener"
            ((THREATS_FOUND++))
        fi
    done
    
    # Check for unusual LISTEN states
    echo -e "${cyan}All listening services:${reset}"
    ss -tlnp 2>/dev/null | grep LISTEN | while read line; do
        echo "  $line"
    done > "$SCAN_DIR/listening_services.txt"
    
    # Check for netcat/socat listeners
    local nc_proc=$(ps aux | grep -E "[n]cat|[n]c.*-l|[s]ocat" | grep -v grep)
    if [ -n "$nc_proc" ]; then
        echo -e "${red}⚠ Netcat/Socat processes found (possible backdoors):${reset}"
        echo "$nc_proc"
        ((THREATS_FOUND++))
    fi
    echo ""
}

################################################################################
# FUNCTION: Check PAM backdoors
################################################################################
check_pam_backdoors() {
    echo -e "${yellow}${bold}[HIGH] Checking for PAM Configuration Backdoors${reset}"
    
    # Check for pam_permit (always allows)
    local pam_permit=$(grep -rn "pam_permit.so" /etc/pam.d/ 2>/dev/null | grep -v "^#")
    if [ -n "$pam_permit" ]; then
        echo -e "${red}⚠ pam_permit.so found (bypasses authentication):${reset}"
        echo "$pam_permit"
        ((THREATS_FOUND++))
    fi
    
    # Check for unusual PAM modules
    local unusual_pam=$(find /lib/*/security /lib/security /usr/lib/*/security -name "*.so" 2>/dev/null | while read mod; do
        # Check if module is from a package
        if ! dpkg -S "$mod" &>/dev/null && ! rpm -qf "$mod" &>/dev/null; then
            echo "$mod"
        fi
    done)
    
    if [ -n "$unusual_pam" ]; then
        echo -e "${yellow}⚠ Non-package PAM modules found:${reset}"
        echo "$unusual_pam"
    fi
    
    # Check for nullok in PAM config
    local nullok=$(grep -rn "nullok" /etc/pam.d/ 2>/dev/null | grep -v "^#")
    if [ -n "$nullok" ]; then
        echo -e "${yellow}⚠ nullok found (allows empty passwords):${reset}"
        echo "$nullok"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for history file manipulation
################################################################################
check_history_manipulation() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for History File Manipulation${reset}"
    
    # Check HISTFILE, HISTSIZE settings
    local hist_disable=$(grep -rE "HISTFILE=/dev/null|HISTSIZE=0|HISTFILESIZE=0|unset HISTFILE" /etc/profile /etc/profile.d/* /etc/bash.bashrc /home/*/.bashrc /root/.bashrc 2>/dev/null)
    
    if [ -n "$hist_disable" ]; then
        echo -e "${yellow}⚠ History file manipulation detected:${reset}"
        echo "$hist_disable"
    fi
    
    # Check for .bash_history symlinks
    for home in /home/* /root; do
        [ ! -d "$home" ] && continue
        local hist="$home/.bash_history"
        if [ -L "$hist" ]; then
            local target=$(readlink "$hist")
            echo -e "${yellow}⚠ $hist is symlink to: $target${reset}"
            if [ "$target" = "/dev/null" ]; then
                ((THREATS_FOUND++))
            fi
        fi
    done
    echo ""
}

################################################################################
# Install Security Tools (existing functionality)
################################################################################

echo -e "${cyan}${bold}Checking Security Tools${reset}"
echo ""

declare -A SECURITY_TOOLS=(
    ["rkhunter"]="Rootkit Hunter - Scans for known rootkits"
    ["chkrootkit"]="Check Rootkit - Alternative rootkit scanner"
    ["lynis"]="Lynis - Security auditing tool"
    ["clamav"]="ClamAV - Antivirus scanner"
)

# Check which tools are installed
for tool in "${!SECURITY_TOOLS[@]}"; do
    if command_exists "$tool"; then
        echo -e "${green}✓ $tool: Installed${reset}"
        ((TOOLS_AVAILABLE++))
    else
        echo -e "${yellow}⚠ $tool: Not installed${reset}"
    fi
done

echo ""

if [ $TOOLS_AVAILABLE -eq 0 ]; then
    echo -e "${red}No security tools found!${reset}"
    echo ""
    
    if YN_prompt "Install security scanning tools?" Y; then
        echo -e "${cyan}Installing rkhunter, chkrootkit, lynis, clamav...${reset}"
        
        apt update -qq
        apt install -y rkhunter chkrootkit lynis clamav clamav-daemon &>/dev/null
        
        # Update ClamAV database
        echo -e "${cyan}Updating virus definitions...${reset}"
        freshclam &>/dev/null &
        
        echo -e "${green}✓ Security tools installed${reset}"
        TOOLS_AVAILABLE=4
    fi
fi

separator

################################################################################
# FUNCTION: Check for MOTD/update-motd.d backdoors
################################################################################
check_motd_backdoors() {
    echo -e "${yellow}${bold}[HIGH] Checking MOTD Scripts for Backdoors${reset}"
    
    if [ -d /etc/update-motd.d ]; then
        for script in /etc/update-motd.d/*; do
            [ ! -f "$script" ] && continue
            
            # Check for backdoor patterns
            local suspicious=$(grep -E "$SUSPICIOUS_PATTERNS" "$script" 2>/dev/null | grep -v "^#")
            if [ -n "$suspicious" ]; then
                echo -e "${red}⚠ BACKDOOR in MOTD script: $script${reset}"
                echo "$suspicious"
                ((THREATS_FOUND++))
            fi
            
            # Check permissions - should be root-owned
            local owner=$(stat -c "%U" "$script" 2>/dev/null)
            if [ "$owner" != "root" ]; then
                echo -e "${yellow}⚠ MOTD script not owned by root: $script (owner: $owner)${reset}"
                ((THREATS_FOUND++))
            fi
        done
    fi
    
    # Check /etc/motd for script execution
    if [ -f /etc/motd ]; then
        if head -1 /etc/motd | grep -q "^#!"; then
            echo -e "${red}⚠ /etc/motd appears to be a script!${reset}"
            ((THREATS_FOUND++))
        fi
    fi
    
    echo -e "${green}✓ MOTD check complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for bashrc/profile backdoors system-wide
################################################################################
check_profile_backdoors() {
    echo -e "${yellow}${bold}[HIGH] Checking Profile Scripts for Backdoors${reset}"
    
    local profile_files="/etc/profile /etc/bash.bashrc /etc/zsh/zshrc"
    
    for file in $profile_files; do
        [ ! -f "$file" ] && continue
        
        local suspicious=$(grep -E "$SUSPICIOUS_PATTERNS" "$file" 2>/dev/null | grep -v "^#")
        if [ -n "$suspicious" ]; then
            echo -e "${red}⚠ Suspicious content in $file:${reset}"
            echo "$suspicious"
            ((THREATS_FOUND++))
        fi
        
        # Check for alias hijacking
        local alias_hijack=$(grep -E "^alias\s+(sudo|su|ssh|passwd|login|ls|ps|netstat|ss)=" "$file" 2>/dev/null)
        if [ -n "$alias_hijack" ]; then
            echo -e "${red}⚠ Command alias hijacking in $file:${reset}"
            echo "$alias_hijack"
            ((THREATS_FOUND++))
        fi
        
        # Check for function hijacking
        local func_hijack=$(grep -E "^(sudo|su|ssh|passwd)\s*\(\)" "$file" 2>/dev/null)
        if [ -n "$func_hijack" ]; then
            echo -e "${red}⚠ Function hijacking in $file:${reset}"
            echo "$func_hijack"
            ((THREATS_FOUND++))
        fi
    done
    
    # Check profile.d
    if [ -d /etc/profile.d ]; then
        for script in /etc/profile.d/*.sh; do
            [ ! -f "$script" ] && continue
            
            local suspicious=$(grep -E "$SUSPICIOUS_PATTERNS" "$script" 2>/dev/null | grep -v "^#")
            if [ -n "$suspicious" ]; then
                echo -e "${red}⚠ Backdoor in profile.d: $script${reset}"
                echo "$suspicious"
                ((THREATS_FOUND++))
            fi
        done
    fi
    
    echo -e "${green}✓ Profile scripts check complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for /dev filesystem abuse
################################################################################
check_dev_abuse() {
    echo -e "${yellow}${bold}[HIGH] Checking /dev for Hidden Files${reset}"
    
    # /dev should only have device files, not regular files
    local regular_files=$(find /dev -type f 2>/dev/null | grep -v "^/dev/null\|^/dev/zero\|^/dev/urandom\|^/dev/random")
    
    if [ -n "$regular_files" ]; then
        echo -e "${red}⚠ Regular files found in /dev:${reset}"
        echo "$regular_files" | while read -r f; do
            echo -e "${red}  • $f${reset}"
        done
        echo "$regular_files" >> "$SCAN_DIR/dev_files.txt"
        ((THREATS_FOUND++))
    else
        echo -e "${green}✓ No suspicious files in /dev${reset}"
    fi
    
    # Check for world-writable device files
    local writable_dev=$(find /dev -type c -perm -o+w 2>/dev/null | grep -v "null\|zero\|full\|tty\|pts")
    if [ -n "$writable_dev" ]; then
        echo -e "${yellow}⚠ World-writable device files:${reset}"
        echo "$writable_dev" | head -10
    fi
    
    echo ""
}

################################################################################
# FUNCTION: Check for bootkit indicators
################################################################################
check_bootkit_indicators() {
    echo -e "${red}${bold}[CRITICAL] Checking for Bootkit Indicators${reset}"
    
    # Check MBR signature (if accessible)
    if [ -r /dev/sda ]; then
        local mbr_sig=$(dd if=/dev/sda bs=1 skip=510 count=2 2>/dev/null | xxd -p)
        if [ "$mbr_sig" != "55aa" ]; then
            echo -e "${red}⚠ CRITICAL: Invalid MBR signature!${reset}"
            ((THREATS_FOUND++))
        else
            echo -e "${green}✓ MBR signature valid${reset}"
        fi
    fi
    
    # Check GRUB integrity
    if [ -f /boot/grub/grub.cfg ]; then
        local grub_perms=$(stat -c "%a" /boot/grub/grub.cfg 2>/dev/null)
        local grub_owner=$(stat -c "%U" /boot/grub/grub.cfg 2>/dev/null)
        
        if [ "$grub_owner" != "root" ]; then
            echo -e "${red}⚠ GRUB config not owned by root: $grub_owner${reset}"
            ((THREATS_FOUND++))
        fi
        
        # Check for suspicious entries in GRUB
        local grub_suspicious=$(grep -E "init=/bin|single|recovery" /boot/grub/grub.cfg 2>/dev/null | grep -v "^#")
        if [ -n "$grub_suspicious" ]; then
            echo -e "${yellow}⚠ GRUB has recovery/single user entries (review if unexpected)${reset}"
        fi
    fi
    
    # Check for EFI/UEFI modifications
    if [ -d /boot/efi ]; then
        local efi_modified=$(find /boot/efi -mtime -7 -type f 2>/dev/null)
        if [ -n "$efi_modified" ]; then
            echo -e "${yellow}⚠ Recently modified EFI files:${reset}"
            echo "$efi_modified"
        fi
    fi
    
    echo ""
}

################################################################################
# FUNCTION: Check for process hiding
################################################################################
check_process_hiding() {
    echo -e "${yellow}${bold}[HIGH] Checking for Process Hiding${reset}"
    
    # Compare ps output with /proc
    local ps_pids=$(ps -e --no-headers -o pid | sort -n)
    local proc_pids=$(ls -d /proc/[0-9]* 2>/dev/null | xargs -n1 basename | sort -n)
    
    # Find PIDs in /proc but not in ps (possible hiding)
    local hidden=$(comm -13 <(echo "$ps_pids") <(echo "$proc_pids") 2>/dev/null)
    
    if [ -n "$hidden" ]; then
        echo -e "${red}⚠ PIDs in /proc but not in ps (possible rootkit):${reset}"
        echo "$hidden" | while read -r pid; do
            local cmd=$(cat "/proc/$pid/cmdline" 2>/dev/null | tr '\0' ' ')
            echo -e "${red}  PID $pid: $cmd${reset}"
        done
        ((THREATS_FOUND++))
    else
        echo -e "${green}✓ No hidden processes detected${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for socket hiding
################################################################################
check_socket_hiding() {
    echo -e "${yellow}${bold}[HIGH] Checking for Socket Hiding${reset}"
    
    # Compare ss/netstat output with /proc/net
    local ss_count=$(ss -tlnp 2>/dev/null | grep -c LISTEN || echo 0)
    local proc_count=$(grep -c "0A " /proc/net/tcp 2>/dev/null || echo 0)  # 0A = LISTEN
    
    if [ "$proc_count" -gt $((ss_count + 5)) ]; then
        echo -e "${yellow}⚠ Possible socket hiding: ss shows $ss_count, /proc shows $proc_count${reset}"
    else
        echo -e "${green}✓ No socket hiding detected${reset}"
    fi
    echo ""
}

################################################################################
# FUNCTION: Check for /etc/passwd and /etc/shadow tampering
################################################################################
check_passwd_shadow_tampering() {
    echo -e "${red}${bold}[CRITICAL] Checking for passwd/shadow Tampering${reset}"
    
    # Check for duplicate UID 0
    local dup_root=$(awk -F: '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)
    if [ -n "$dup_root" ]; then
        echo -e "${red}⚠ CRITICAL: Additional UID 0 accounts:${reset}"
        echo "$dup_root"
        ((THREATS_FOUND++))
    fi
    
    # Check for users with empty password field in shadow
    local empty_pass=$(awk -F: '$2 == "" {print $1}' /etc/shadow 2>/dev/null)
    if [ -n "$empty_pass" ]; then
        echo -e "${red}⚠ CRITICAL: Users with empty passwords:${reset}"
        echo "$empty_pass"
        ((THREATS_FOUND++))
    fi
    
    # Check for unusual shells
    local unusual_shells=$(awk -F: '$7 !~ /(bash|sh|nologin|false|sync|halt|shutdown)$/ && $3 >= 1000 {print $1 ": " $7}' /etc/passwd)
    if [ -n "$unusual_shells" ]; then
        echo -e "${yellow}⚠ Users with unusual shells:${reset}"
        echo "$unusual_shells"
    fi
    
    # Check passwd/shadow permissions
    local passwd_perms=$(stat -c "%a" /etc/passwd 2>/dev/null)
    local shadow_perms=$(stat -c "%a" /etc/shadow 2>/dev/null)
    
    if [ "$passwd_perms" != "644" ]; then
        echo -e "${yellow}⚠ /etc/passwd has unusual permissions: $passwd_perms${reset}"
    fi
    
    if [ "$shadow_perms" != "640" ] && [ "$shadow_perms" != "600" ]; then
        echo -e "${yellow}⚠ /etc/shadow has unusual permissions: $shadow_perms${reset}"
    fi
    
    echo -e "${green}✓ passwd/shadow check complete${reset}"
    echo ""
}

################################################################################
# FUNCTION: Check for SSHD PAM backdoors
################################################################################
check_sshd_pam_backdoors() {
    echo -e "${yellow}${bold}[HIGH] Checking SSHD PAM for Backdoors${reset}"
    
    local sshd_pam="/etc/pam.d/sshd"
    if [ -f "$sshd_pam" ]; then
        # Check for pam_permit
        if grep -q "pam_permit" "$sshd_pam" 2>/dev/null; then
            echo -e "${red}⚠ CRITICAL: pam_permit in SSHD PAM (allows login without password)!${reset}"
            ((THREATS_FOUND++))
        fi
        
        # Check for unusual PAM modules
        local unusual=$(grep "^[^#]" "$sshd_pam" 2>/dev/null | grep -vE "pam_unix|pam_deny|pam_env|pam_limits|pam_nologin|pam_loginuid|pam_keyinit|pam_motd|pam_mail|pam_lastlog|pam_selinux|pam_systemd")
        if [ -n "$unusual" ]; then
            echo -e "${yellow}⚠ Unusual PAM modules in SSHD:${reset}"
            echo "$unusual"
        fi
    fi
    
    echo ""
}

# Define suspicious patterns
SUSPICIOUS_PATTERNS="nc |ncat |netcat |/dev/tcp|/dev/udp|curl.*\||wget.*\||python.*-c|perl.*-e|ruby.*-e|bash.*-i|mkfifo|mknod.*p|socat|telnet.*\||base64.*-d|openssl.*s_client"

################################################################################
# Run all persistence checks
################################################################################

check_ld_preload
check_library_path
check_kernel_modules
check_binary_trojans
check_hidden_files
check_immutable_files
check_rc_local
check_xdg_autostart
check_network_backdoors
check_pam_backdoors
check_history_manipulation

# Enhanced checks
check_motd_backdoors
check_profile_backdoors
check_dev_abuse
check_bootkit_indicators
check_process_hiding
check_socket_hiding
check_passwd_shadow_tampering
check_sshd_pam_backdoors

################################################################################
# ADVERSARIAL: rescue.target / emergency.target backdoors
# Why setters use it: Runs in recovery mode, bypasses normal security
# Why teams miss it: Recovery targets rarely audited, seem system-critical
################################################################################
check_rescue_emergency_backdoors() {
    echo -e "${red}${bold}[CRITICAL] Checking Rescue/Emergency Target Backdoors${reset}"
    
    local targets="rescue.target emergency.target"
    
    for target in $targets; do
        # Check if target has been modified
        local svc_file="/lib/systemd/system/$target"
        local override_dir="/etc/systemd/system/${target}.d"
        
        if [ -d "$override_dir" ]; then
            echo -e "${red}⚠ Override directory exists for $target:${reset}"
            ls -la "$override_dir"
            
            for conf in "$override_dir"/*.conf; do
                [ ! -f "$conf" ] && continue
                echo -e "    Content of $(basename "$conf"):"
                cat "$conf" | sed 's/^/      /'
                
                if grep -qE "ExecStart|ExecStartPre" "$conf" 2>/dev/null; then
                    echo -e "${red}    ⚠ SUSPICIOUS: Modifies execution in recovery mode!${reset}"
                    ((THREATS_FOUND++))
                fi
            done
        fi
        
        # Check for associated service modifications
        local assoc_svc="${target%.target}.service"
        if [ -f "/etc/systemd/system/$assoc_svc" ]; then
            echo -e "${yellow}⚠ Custom $assoc_svc exists${reset}"
        fi
    done
    echo ""
}

################################################################################
# ADVERSARIAL: PATH poisoning via /etc/environment and profile.d
# Why setters use it: Hijacks command execution system-wide
# Why teams miss it: PATH changes look like configuration, not backdoors
################################################################################
check_path_poisoning() {
    echo -e "${red}${bold}[CRITICAL] Checking for PATH Poisoning${reset}"
    
    # Check /etc/environment
    if [ -f /etc/environment ]; then
        local path_env=$(grep "^PATH=" /etc/environment 2>/dev/null)
        if [ -n "$path_env" ]; then
            echo -e "${cyan}/etc/environment PATH: $path_env${reset}"
            
            # Check for suspicious directories in PATH
            if echo "$path_env" | grep -qE "/tmp|/var/tmp|/dev/shm|/home/|\."; then
                echo -e "${red}⚠ SUSPICIOUS: PATH includes dangerous directories!${reset}"
                ((THREATS_FOUND++))
            fi
            
            # Check for PATH starting with : (prepends current dir)
            if echo "$path_env" | grep -q "^PATH=:"; then
                echo -e "${red}⚠ CRITICAL: PATH starts with : (current directory first)!${reset}"
                ((THREATS_FOUND++))
            fi
        fi
    fi
    
    # Check profile.d for PATH modifications
    if [ -d /etc/profile.d ]; then
        for script in /etc/profile.d/*.sh; do
            [ ! -f "$script" ] && continue
            
            local path_mod=$(grep -E "^export\s+PATH=|^PATH=" "$script" 2>/dev/null | grep -v "^#")
            if [ -n "$path_mod" ]; then
                echo -e "${yellow}PATH modification in $(basename "$script"):${reset}"
                echo "$path_mod" | sed 's/^/    /'
                
                if echo "$path_mod" | grep -qE "/tmp|/var/tmp|/home/|^\.|:\."; then
                    echo -e "${red}    ⚠ SUSPICIOUS PATH modification!${reset}"
                    ((THREATS_FOUND++))
                fi
            fi
        done
    fi
    echo ""
}

################################################################################
# ADVERSARIAL: XDG_DATA_DIRS autostart masking
# Why setters use it: Masks legitimate autostart with malicious versions
# Why teams miss it: XDG variables rarely audited, seem like desktop config
################################################################################
check_xdg_autostart_masking() {
    echo -e "${yellow}${bold}[HIGH] Checking XDG Autostart Masking${reset}"
    
    # Check for XDG_DATA_DIRS manipulation
    local xdg_vars=$(grep -rE "XDG_DATA_DIRS|XDG_CONFIG_DIRS" /etc/environment /etc/profile /etc/profile.d/* 2>/dev/null | grep -v "^#")
    
    if [ -n "$xdg_vars" ]; then
        echo -e "${yellow}⚠ XDG directory variables modified:${reset}"
        echo "$xdg_vars" | sed 's/^/    /'
        
        # Check if it includes unusual directories
        if echo "$xdg_vars" | grep -qE "/tmp|/home/|/var/tmp"; then
            echo -e "${red}    ⚠ Points to suspicious locations!${reset}"
            ((THREATS_FOUND++))
        fi
    fi
    
    # Check for autostart overrides in user-writable locations
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user=$(basename "$home")
        local autostart="$home/.local/share/applications"
        
        if [ -d "$autostart" ]; then
            # Check for .desktop files that override system apps
            for desktop in "$autostart"/*.desktop; do
                [ ! -f "$desktop" ] && continue
                
                local app_name=$(basename "$desktop")
                # Check if this overrides a system application
                if [ -f "/usr/share/applications/$app_name" ]; then
                    echo -e "${yellow}⚠ $user has local override for: $app_name${reset}"
                    
                    # Check Exec line for differences
                    local sys_exec=$(grep "^Exec=" "/usr/share/applications/$app_name" 2>/dev/null | head -1)
                    local usr_exec=$(grep "^Exec=" "$desktop" 2>/dev/null | head -1)
                    
                    if [ "$sys_exec" != "$usr_exec" ]; then
                        echo -e "${red}    Different Exec: $usr_exec${reset}"
                    fi
                fi
            done
        fi
    done
    echo ""
}

################################################################################
# ADVERSARIAL: Fake compliance comments that trick humans
# Why setters use it: Makes backdoors look like legitimate hardening
# Why teams miss it: Trust comments like "# security hardening" 
################################################################################
check_fake_compliance_comments() {
    echo -e "${yellow}${bold}[HIGH] Checking for Deceptive Compliance Comments${reset}"
    
    # Patterns that might be used to hide backdoors
    local deceptive_patterns="security|hardening|compliance|CIS|NIST|audit|fix|patch|remediation"
    
    # Check sudoers for deceptive comments
    local sudoers_deceptive=$(grep -rn "^#.*$deceptive_patterns" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | head -10)
    if [ -n "$sudoers_deceptive" ]; then
        echo -e "${cyan}Comments in sudoers mentioning security (verify context):${reset}"
        echo "$sudoers_deceptive" | while read -r line; do
            # Get the next non-comment line after the comment
            local file=$(echo "$line" | cut -d: -f1)
            local linenum=$(echo "$line" | cut -d: -f2)
            local nextline=$(sed -n "$((linenum+1))p" "$file" 2>/dev/null)
            
            if [ -n "$nextline" ] && ! echo "$nextline" | grep -q "^#"; then
                echo -e "  Comment: $(echo "$line" | cut -d: -f3-)"
                echo -e "  Followed by: $nextline"
                
                # Check if the actual rule is suspicious
                if echo "$nextline" | grep -qiE "NOPASSWD|ALL.*ALL|!authenticate"; then
                    echo -e "${red}    ⚠ SUSPICIOUS: Security comment precedes dangerous rule!${reset}"
                    ((THREATS_FOUND++))
                fi
            fi
        done
    fi
    echo ""
}

################################################################################
# ADVERSARIAL: at.allow/cron.allow whitelist abuse
# Why setters use it: Whitelist files can lock out defenders
# Why teams miss it: Allow files seem security-positive
################################################################################
check_at_cron_whitelist_abuse() {
    echo -e "${yellow}${bold}[HIGH] Checking at.allow/cron.allow Whitelist Abuse${reset}"
    
    # Check cron.allow
    if [ -f /etc/cron.allow ]; then
        local cron_users=$(cat /etc/cron.allow 2>/dev/null)
        echo -e "${cyan}cron.allow restricts cron to:${reset}"
        echo "$cron_users" | sed 's/^/    /'
        
        # Check if root is excluded (would break things)
        if ! echo "$cron_users" | grep -q "^root$"; then
            echo -e "${yellow}    Note: root not explicitly listed${reset}"
        fi
        
        # Check for unusual users
        echo "$cron_users" | while read -r user; do
            [ -z "$user" ] && continue
            if ! id "$user" &>/dev/null; then
                echo -e "${red}    ⚠ Non-existent user in cron.allow: $user${reset}"
                ((THREATS_FOUND++))
            fi
        done
    fi
    
    # Check at.allow
    if [ -f /etc/at.allow ]; then
        echo -e "${cyan}at.allow restricts at to:${reset}"
        cat /etc/at.allow 2>/dev/null | sed 's/^/    /'
    fi
    
    # Check if deny files have suspicious entries
    if [ -f /etc/cron.deny ]; then
        local denied=$(cat /etc/cron.deny 2>/dev/null)
        if echo "$denied" | grep -qE "^root$|admin"; then
            echo -e "${red}⚠ CRITICAL: root or admin in cron.deny!${reset}"
            ((THREATS_FOUND++))
        fi
    fi
    echo ""
}

################################################################################
# ADVERSARIAL: Auditd rule overflow/suppression attacks
# Why setters use it: Prevents logging of malicious activity
# Why teams miss it: Audit rules seem complex, rarely fully reviewed
################################################################################
check_auditd_suppression() {
    echo -e "${red}${bold}[CRITICAL] Checking for Auditd Suppression Attacks${reset}"
    
    if [ -d /etc/audit/rules.d ]; then
        for rules_file in /etc/audit/rules.d/*.rules; do
            [ ! -f "$rules_file" ] && continue
            
            # Check for exclude rules
            local excludes=$(grep -E "^-a\s+(never|exclude)" "$rules_file" 2>/dev/null | grep -v "^#")
            if [ -n "$excludes" ]; then
                echo -e "${yellow}⚠ Audit exclusion rules in $(basename "$rules_file"):${reset}"
                echo "$excludes" | sed 's/^/    /'
                
                # Check if excluding important syscalls
                if echo "$excludes" | grep -qE "execve|connect|open|unlink"; then
                    echo -e "${red}    ⚠ Excludes critical syscalls!${reset}"
                    ((THREATS_FOUND++))
                fi
            fi
            
            # Check for rate limiting that could cause loss
            local rate=$(grep -E "^-r\s+[0-9]|^-b\s+[0-9]" "$rules_file" 2>/dev/null)
            if [ -n "$rate" ]; then
                # Extract rate value
                local rate_val=$(echo "$rate" | grep -oP '\-r\s+\K[0-9]+' | head -1)
                if [ -n "$rate_val" ] && [ "$rate_val" -lt 100 ]; then
                    echo -e "${yellow}⚠ Low audit rate limit: $rate_val (may drop events)${reset}"
                fi
            fi
        done
    fi
    
    # Check for -D (delete all rules) in unexpected places
    local delete_rules=$(grep -rn "^-D" /etc/audit/rules.d/ 2>/dev/null | grep -v "^#")
    if [ -n "$delete_rules" ]; then
        local delete_count=$(echo "$delete_rules" | wc -l)
        if [ "$delete_count" -gt 1 ]; then
            echo -e "${yellow}⚠ Multiple -D (delete rules) found - could be hiding rule deletion${reset}"
        fi
    fi
    echo ""
}

# Run adversarial checks
check_rescue_emergency_backdoors
check_path_poisoning
check_xdg_autostart_masking
check_fake_compliance_comments
check_at_cron_whitelist_abuse
check_auditd_suppression

################################################################################
# PHASE II ADVERSARIAL: Login Shell Environment Chain Loading
# Why setters use it: Source commands in bashrc/profile load hidden scripts
# Why teams miss it: Focus on direct content, miss sourced/dotted files
################################################################################
check_shell_chain_loading() {
    echo -e "${red}${bold}[CRITICAL] Checking Shell Environment Chain Loading${reset}"
    
    local shell_files="/etc/profile /etc/bash.bashrc /etc/bashrc /etc/zsh/zshrc"
    
    for file in $shell_files; do
        [ ! -f "$file" ] && continue
        
        # Check for source/dot commands
        local sources=$(grep -En '^\s*(\.|source)\s+' "$file" 2>/dev/null | grep -v "^#")
        
        if [ -n "$sources" ]; then
            echo "$sources" | while read -r line; do
                local sourced_file=$(echo "$line" | sed -n 's/.*\(\.\|source\)\s*//p' | awk '{print $1}' | tr -d '"' | tr -d "'")
                
                # Skip variable expansion for safety (no eval) - just check literal paths
                # Variable-based sources are suspicious anyway
                if echo "$sourced_file" | grep -qE '^\$|^\{'; then
                    echo -e "${yellow}⚠ Chain-loads via variable: $sourced_file${reset}"
                    continue
                fi
                
                if [ -n "$sourced_file" ]; then
                    # Check if sourced file exists and has suspicious content
                    if [ -f "$sourced_file" ]; then
                        if grep -qE "$SUSPICIOUS_CMD_PATTERNS" "$sourced_file" 2>/dev/null; then
                            echo -e "${red}⚠ Chain-loaded file contains backdoor: $sourced_file${reset}"
                            echo -e "    Loaded from: $(basename "$file"):$(echo "$line" | cut -d: -f1)"
                            ((THREATS_FOUND++))
                        fi
                    elif echo "$sourced_file" | grep -qE "/tmp/|/var/tmp/|/dev/shm/"; then
                        echo -e "${red}⚠ Chain-loads from temp directory: $sourced_file${reset}"
                        ((THREATS_FOUND++))
                    fi
                fi
            done
        fi
    done
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: Non-Interactive Shell Backdoors
# Why setters use it: Only triggers on non-interactive shells (scp, rsync, cron)
# Why teams miss it: Test interactively, miss non-interactive behavior
################################################################################
check_noninteractive_shell_backdoors() {
    echo -e "${yellow}${bold}[HIGH] Checking Non-Interactive Shell Execution Paths${reset}"
    
    # Check files that execute on non-interactive shells
    local ni_files="/etc/bash.bashrc /etc/profile"
    
    for file in $ni_files; do
        [ ! -f "$file" ] && continue
        
        # Look for code that ONLY runs non-interactively
        # Pattern: [ -z "$PS1" ] && <command> or [[ ! $- == *i* ]] && <command>
        local ni_only=$(grep -En '\[\s*-z.*PS1|\[\[.*\$-.*\*i\*' "$file" 2>/dev/null | grep -v "^#")
        
        if [ -n "$ni_only" ]; then
            echo -e "${yellow}⚠ Code runs only non-interactively in $(basename "$file"):${reset}"
            echo "$ni_only" | head -5 | sed 's/^/    /'
            
            # Check what follows this condition
            echo "$ni_only" | while read -r line; do
                local linenum=$(echo "$line" | cut -d: -f1)
                local following=$(sed -n "$((linenum+1))p" "$file" 2>/dev/null)
                if echo "$following" | grep -qE "curl|wget|nc |bash|sh |python"; then
                    echo -e "${red}    ⚠ Followed by suspicious command!${reset}"
                    ((THREATS_FOUND++))
                fi
            done
        fi
    done
    
    # Check BASH_ENV (executed on non-interactive script runs)
    local bash_env=$(grep -r "BASH_ENV" /etc/environment /etc/profile /etc/profile.d/* 2>/dev/null | grep -v "^#")
    if [ -n "$bash_env" ]; then
        echo -e "${red}⚠ BASH_ENV is set (executes on all bash scripts):${reset}"
        echo "$bash_env" | sed 's/^/    /'
        ((THREATS_FOUND++))
    fi
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: /etc/security/ Config Backdoors
# Why setters use it: PAM reads these, can grant access or disable security
# Why teams miss it: /etc/security/ seems like security configs
################################################################################
check_etc_security_backdoors() {
    echo -e "${yellow}${bold}[HIGH] Checking /etc/security/ for Backdoors${reset}"
    
    if [ -d /etc/security ]; then
        # Check access.conf for overly permissive rules
        if [ -f /etc/security/access.conf ]; then
            local permissive=$(grep -En "^\+\s*:\s*(ALL|root)" /etc/security/access.conf 2>/dev/null | grep -v "^#")
            if [ -n "$permissive" ]; then
                echo -e "${yellow}⚠ Overly permissive access.conf rules:${reset}"
                echo "$permissive" | sed 's/^/    /'
            fi
        fi
        
        # Check limits.conf for disabled limits
        if [ -f /etc/security/limits.conf ]; then
            local unlimited=$(grep -En "unlimited|^[^#].*-1" /etc/security/limits.conf 2>/dev/null)
            if [ -n "$unlimited" ]; then
                echo -e "${cyan}limits.conf unlimited entries (verify needed):${reset}"
                echo "$unlimited" | head -5 | sed 's/^/    /'
            fi
        fi
        
        # Check group.conf for suspicious group grants
        if [ -f /etc/security/group.conf ]; then
            local group_grants=$(grep -En "^[^#]" /etc/security/group.conf 2>/dev/null)
            if [ -n "$group_grants" ]; then
                echo -e "${cyan}group.conf entries:${reset}"
                echo "$group_grants" | head -5 | sed 's/^/    /'
            fi
        fi
        
        # Check namespace.conf for unusual isolation
        if [ -f /etc/security/namespace.conf ]; then
            local namespace=$(cat /etc/security/namespace.conf 2>/dev/null | grep -v "^#" | grep -v "^$")
            if [ -n "$namespace" ]; then
                echo -e "${cyan}namespace.conf entries:${reset}"
                echo "$namespace" | head -5 | sed 's/^/    /'
            fi
        fi
    fi
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: Loginctl/Machinectl Lingering User Abuse
# Why setters use it: User services run without login, persist indefinitely
# Why teams miss it: loginctl is obscure, user services not commonly checked
################################################################################
check_loginctl_persistence() {
    echo -e "${yellow}${bold}[HIGH] Checking loginctl Lingering Sessions${reset}"
    
    # Check for lingering users
    if command_exists loginctl; then
        local linger_users=""
        if [ -d /var/lib/systemd/linger ]; then
            linger_users=$(ls /var/lib/systemd/linger 2>/dev/null)
        fi
        
        if [ -n "$linger_users" ]; then
            echo -e "${yellow}⚠ Users with lingering enabled:${reset}"
            for user in $linger_users; do
                echo -e "    • $user"
                
                # Check their user services
                local user_home=$(getent passwd "$user" 2>/dev/null | cut -d: -f6)
                if [ -d "$user_home/.config/systemd/user" ]; then
                    local user_svcs=$(ls "$user_home/.config/systemd/user/"*.service 2>/dev/null)
                    if [ -n "$user_svcs" ]; then
                        echo -e "      User services:"
                        echo "$user_svcs" | while read -r svc; do
                            echo -e "        $(basename "$svc")"
                            # Quick backdoor check
                            if grep -qE "$SUSPICIOUS_CMD_PATTERNS" "$svc" 2>/dev/null; then
                                echo -e "${red}        ⚠ SUSPICIOUS CONTENT${reset}"
                                ((THREATS_FOUND++))
                            fi
                        done
                    fi
                fi
            done
        fi
        
        # Check for active user sessions from unexpected sources
        local sessions=$(loginctl list-sessions --no-legend 2>/dev/null)
        if [ -n "$sessions" ]; then
            echo -e "${cyan}Active sessions:${reset}"
            echo "$sessions" | while read -r line; do
                local session_id=$(echo "$line" | awk '{print $1}')
                local session_scope=$(loginctl show-session "$session_id" -p Type 2>/dev/null | cut -d= -f2)
                local session_user=$(loginctl show-session "$session_id" -p Name 2>/dev/null | cut -d= -f2)
                
                # Check for unusual session types
                if [ "$session_scope" = "unspecified" ] || [ "$session_scope" = "tty" ]; then
                    echo -e "    Session $session_id: $session_user ($session_scope)"
                fi
            done
        fi
    fi
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: Hidden Data in Extended Attributes
# Why setters use it: Can store malicious scripts/data in file xattrs
# Why teams miss it: Extended attributes rarely inspected
################################################################################
check_xattr_hidden_data() {
    echo -e "${yellow}${bold}[HIGH] Checking Extended Attributes for Hidden Data${reset}"
    
    if command_exists getfattr; then
        # Check common persistence locations for xattrs
        local check_paths="/usr/bin /usr/sbin /usr/local/bin /etc /var/spool/cron"
        
        for path in $check_paths; do
            [ ! -d "$path" ] && continue
            
            # Find files with non-standard extended attributes
            local xattr_files=$(find "$path" -maxdepth 2 -type f -exec sh -c 'getfattr -d "{}" 2>/dev/null | grep -v "^#" | grep -v "^$" | grep -v "^security\." | grep -v "^system\." && echo "{}"' \; 2>/dev/null | grep -v "^user\.mime_type\|^user\.xdg" | head -10)
            
            if [ -n "$xattr_files" ]; then
                echo -e "${yellow}⚠ Files with extended attributes in $path:${reset}"
                echo "$xattr_files" | head -5 | sed 's/^/    /'
            fi
        done
    else
        echo -e "${dim}getfattr not available - cannot check extended attributes${reset}"
    fi
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: Timezone/Locale File Tampering
# Why setters use it: Parsed early in many programs, rarely validated
# Why teams miss it: Timezone files seem benign system config
################################################################################
check_locale_timezone_abuse() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Locale/Timezone for Abuse${reset}"
    
    # Check if timezone file was recently modified
    if [ -f /etc/timezone ]; then
        local tz_mtime=$(stat -c %Y /etc/timezone 2>/dev/null)
        local boot_time=$(date -d "$(uptime -s)" +%s 2>/dev/null)
        
        if [ -n "$tz_mtime" ] && [ -n "$boot_time" ] && [ "$tz_mtime" -gt "$boot_time" ]; then
            echo -e "${yellow}⚠ /etc/timezone modified since boot${reset}"
        fi
    fi
    
    # Check localtime symlink
    if [ -L /etc/localtime ]; then
        local target=$(readlink -f /etc/localtime 2>/dev/null)
        if ! echo "$target" | grep -q "^/usr/share/zoneinfo"; then
            echo -e "${yellow}⚠ /etc/localtime points outside zoneinfo: $target${reset}"
        fi
    elif [ -f /etc/localtime ]; then
        # If it's a file not symlink, check it's actually valid
        if ! file /etc/localtime 2>/dev/null | grep -q "timezone"; then
            echo -e "${yellow}⚠ /etc/localtime may not be a valid timezone file${reset}"
        fi
    fi
    
    # Check LANGUAGE/LANG/LC_ environment for code injection
    local locale_vars=$(grep -rE "^(LANGUAGE|LANG|LC_)=.*[\`\$\(]" /etc/environment /etc/default/locale 2>/dev/null | grep -v "^#")
    if [ -n "$locale_vars" ]; then
        echo -e "${red}⚠ Command substitution in locale variables:${reset}"
        echo "$locale_vars" | sed 's/^/    /'
        ((THREATS_FOUND++))
    fi
    echo ""
}

# Run PHASE II adversarial checks
check_shell_chain_loading
check_noninteractive_shell_backdoors
check_etc_security_backdoors
check_loginctl_persistence
check_xattr_hidden_data
check_locale_timezone_abuse

################################################################################
# PHASE III: Linux Mint 21 Specific Persistence & Backdoor Detection
# These catch Mint-specific setter tricks exploiting desktop/session layers
################################################################################

check_mint_specific_persistence() {
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        Phase III: Mint-Specific Persistence Detection${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    # Check if running on Linux Mint
    if ! is_linux_mint 2>/dev/null && [ ! -f /etc/linuxmint/info ]; then
        echo -e "${cyan}Not running on Linux Mint - skipping Mint-specific checks${reset}"
        return
    fi
    
    local mint_version=""
    if [ -f /etc/linuxmint/info ]; then
        mint_version=$(grep "^RELEASE=" /etc/linuxmint/info 2>/dev/null | cut -d= -f2)
    fi
    echo -e "${cyan}Detected: Linux Mint ${mint_version:-21}${reset}"
    echo ""
    
    ############################################################################
    # PHASE III: Nemo File Manager Action Backdoors
    # Why setters use it: Runs commands when user right-clicks files
    # Why teams miss it: Nemo actions look like convenience features
    ############################################################################
    echo -e "${red}${bold}[CRITICAL] Checking Nemo File Manager Actions${reset}"
    
    # System-wide Nemo actions
    if [ -d /usr/share/nemo/actions ]; then
        for action in /usr/share/nemo/actions/*.nemo_action; do
            [ ! -f "$action" ] && continue
            
            local exec=$(grep "^Exec=" "$action" 2>/dev/null | cut -d= -f2-)
            local name=$(grep "^Name=" "$action" 2>/dev/null | cut -d= -f2-)
            
            # Check for shell spawning
            if echo "$exec" | grep -qE "bash|sh |python|perl|ruby|nc |curl|wget|/tmp/|/var/tmp/"; then
                echo -e "${yellow}⚠ System Nemo action with scripting: $name${reset}"
                echo "    Exec: $exec"
                
                # Critical if network tools involved
                if echo "$exec" | grep -qE "nc |netcat|curl|wget|/dev/tcp"; then
                    echo -e "${red}    ⚠ NETWORK TOOLS IN ACTION - POSSIBLE EXFILTRATION${reset}"
                    ((THREATS_FOUND++))
                fi
            fi
        done
    fi
    
    # User Nemo actions (high priority - easier to plant)
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user=$(basename "$home")
        local user_actions="$home/.local/share/nemo/actions"
        
        if [ -d "$user_actions" ]; then
            echo -e "${cyan}Checking Nemo actions for $user...${reset}"
            for action in "$user_actions"/*.nemo_action; do
                [ ! -f "$action" ] && continue
                
                local exec=$(grep "^Exec=" "$action" 2>/dev/null | cut -d= -f2-)
                local name=$(grep "^Name=" "$action" 2>/dev/null | cut -d= -f2-)
                local mimetypes=$(grep "^Mimetypes=" "$action" 2>/dev/null | cut -d= -f2-)
                
                echo -e "${yellow}  • $name${reset}"
                echo "      Exec: $exec"
                [ -n "$mimetypes" ] && echo "      Mimetypes: $mimetypes"
                
                # Check for suspicious commands
                if echo "$exec" | grep -qE "bash.*-c|python.*-c|eval|base64|/dev/tcp"; then
                    echo -e "${red}      ⚠ SUSPICIOUS COMMAND${reset}"
                    ((THREATS_FOUND++))
                fi
            done
        fi
    done
    echo ""
    
    ############################################################################
    # PHASE III: NetworkManager Dispatcher Scripts
    # Why setters use it: Runs as root when network connects
    # Why teams miss it: Dispatcher looks like network config
    ############################################################################
    echo -e "${red}${bold}[CRITICAL] Checking NetworkManager Dispatcher Scripts${reset}"
    
    local nm_dispatcher="/etc/NetworkManager/dispatcher.d"
    if [ -d "$nm_dispatcher" ]; then
        for script in "$nm_dispatcher"/* "$nm_dispatcher"/pre-up.d/* "$nm_dispatcher"/pre-down.d/* "$nm_dispatcher"/no-wait.d/*; do
            [ ! -f "$script" ] && continue
            [ ! -x "$script" ] && continue
            
            local script_name=$(basename "$script")
            
            # Skip system scripts
            case "$script_name" in
                01-ifupdown|99-libnm*|nfs) continue ;;
            esac
            
            echo -e "${cyan}Dispatcher script: $script_name${reset}"
            
            # Check for suspicious content
            if grep -qE "curl|wget|nc |netcat|python.*-c|perl.*-e|base64|/dev/tcp" "$script" 2>/dev/null; then
                echo -e "${red}  ⚠ Contains network/shell backdoor patterns!${reset}"
                grep -nE "curl|wget|nc |netcat|python.*-c|perl.*-e|base64" "$script" 2>/dev/null | head -3 | sed 's/^/    /'
                ((THREATS_FOUND++))
            fi
            
            # Check for SSID-triggered backdoors (WiFi-specific)
            if grep -qE "ESSID|CONNECTION_ID|SSID" "$script" 2>/dev/null; then
                echo -e "${yellow}  ⚠ SSID/Connection-specific script${reset}"
                grep -n "ESSID\|CONNECTION_ID\|SSID" "$script" 2>/dev/null | head -2 | sed 's/^/    /'
            fi
        done
    fi
    echo ""
    
    ############################################################################
    # PHASE III: Mint Update Mechanism Abuse
    # Why setters use it: mintupdate runs regularly with user trust
    # Why teams miss it: Update tools seem like system maintenance
    ############################################################################
    echo -e "${yellow}${bold}[HIGH] Checking Mint Update Mechanism${reset}"
    
    # Check mintupdate blacklist/preferences for hidden packages
    if [ -d /etc/linuxmint/mintupdate* ]; then
        for conf in /etc/linuxmint/mintupdate*; do
            [ ! -f "$conf" ] && continue
            echo -e "${cyan}mintupdate config: $(basename "$conf")${reset}"
            
            # Check for unusual packages in blacklist (hiding security updates)
            if grep -qE "^[^#].*linux-.*|^[^#].*security.*|^[^#].*apparmor" "$conf" 2>/dev/null; then
                echo -e "${yellow}  ⚠ Security packages in blacklist${reset}"
                grep -E "linux-|security|apparmor" "$conf" 2>/dev/null | head -5 | sed 's/^/    /'
            fi
        done
    fi
    
    # Check apt hooks that could intercept updates
    if [ -d /etc/apt/apt.conf.d ]; then
        for hook in /etc/apt/apt.conf.d/*; do
            [ ! -f "$hook" ] && continue
            
            # Check for pre/post invoke hooks
            if grep -qE "Pre-Invoke|Post-Invoke|DPkg::" "$hook" 2>/dev/null; then
                local suspicious=$(grep -E "Pre-Invoke|Post-Invoke|DPkg::" "$hook" 2>/dev/null | grep -v "^//")
                if echo "$suspicious" | grep -qE "curl|wget|bash|python|nc "; then
                    echo -e "${red}⚠ Suspicious apt hook in $(basename "$hook"):${reset}"
                    echo "$suspicious" | head -3 | sed 's/^/    /'
                    ((THREATS_FOUND++))
                fi
            fi
        done
    fi
    echo ""
    
    ############################################################################
    # PHASE III: Cinnamon Spices (Extensions/Applets/Desklets) Backdoors
    # Why setters use it: Cinnamon spices have JavaScript execution
    # Why teams miss it: Spices look like desktop customization
    ############################################################################
    echo -e "${yellow}${bold}[HIGH] Checking Cinnamon Spices${reset}"
    
    # System spices
    for spice_type in extensions applets desklets; do
        local spice_dir="/usr/share/cinnamon/$spice_type"
        [ ! -d "$spice_dir" ] && continue
        
        for spice in "$spice_dir"/*; do
            [ ! -d "$spice" ] && continue
            local spice_name=$(basename "$spice")
            
            # Check main JS files
            for js_file in "$spice"/*.js; do
                [ ! -f "$js_file" ] && continue
                
                # Check for dangerous patterns
                if grep -qE "GLib\.spawn_command_line|Gio\.Subprocess|eval\(|new Function\(" "$js_file" 2>/dev/null; then
                    # Check if spawns network commands
                    if grep -qE "curl|wget|nc |netcat|bash.*-c" "$js_file" 2>/dev/null; then
                        echo -e "${red}⚠ Dangerous $spice_type: $spice_name${reset}"
                        ((THREATS_FOUND++))
                    fi
                fi
            done
        done
    done
    
    # User spices
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user=$(basename "$home")
        
        for spice_type in extensions applets desklets; do
            local user_spice_dir="$home/.local/share/cinnamon/$spice_type"
            [ ! -d "$user_spice_dir" ] && continue
            
            local count=$(find "$user_spice_dir" -maxdepth 1 -type d 2>/dev/null | wc -l)
            if [ "$count" -gt 1 ]; then
                echo -e "${cyan}$user has $((count-1)) user $spice_type${reset}"
                
                for spice in "$user_spice_dir"/*; do
                    [ ! -d "$spice" ] && continue
                    local spice_name=$(basename "$spice")
                    
                    # Check for suspicious JS
                    if [ -f "$spice/extension.js" ] || [ -f "$spice/applet.js" ] || [ -f "$spice/desklet.js" ]; then
                        local js_file=""
                        for jsf in "$spice"/*.js; do
                            [ -f "$jsf" ] && js_file="$jsf" && break
                        done
                        if [ -n "$js_file" ] && grep -qE "spawn|exec|eval\(" "$js_file" 2>/dev/null; then
                            echo -e "${yellow}  ⚠ $spice_name has spawn/exec calls${reset}"
                        fi
                    fi
                done
            fi
        done
    done
    echo ""
    
    ############################################################################
    # PHASE III: Mint System Report/Crash Handler Abuse
    # Why setters use it: Crash handlers run with elevated privileges
    # Why teams miss it: Error reporting seems like diagnostics
    ############################################################################
    echo -e "${cyan}${bold}[MEDIUM] Checking Mint System Reports/Crash Handlers${reset}"
    
    # Check mintreport configuration
    if [ -f /etc/linuxmint/mintreport.conf ]; then
        echo -e "${cyan}mintreport configuration found${reset}"
        # Check for remote upload servers
        if grep -qE "upload|remote|http|ftp" /etc/linuxmint/mintreport.conf 2>/dev/null; then
            echo -e "${yellow}⚠ mintreport has remote configuration${reset}"
            grep -E "upload|remote|http|ftp" /etc/linuxmint/mintreport.conf 2>/dev/null | sed 's/^/    /'
        fi
    fi
    
    # Check apport (crash handler) hooks
    if [ -d /usr/share/apport/package-hooks ]; then
        for hook in /usr/share/apport/package-hooks/*.py; do
            [ ! -f "$hook" ] && continue
            
            # Check for command execution
            if grep -qE "subprocess|os\.system|popen|exec\(" "$hook" 2>/dev/null; then
                if grep -qE "curl|wget|nc |netcat|base64" "$hook" 2>/dev/null; then
                    echo -e "${red}⚠ Suspicious apport hook: $(basename "$hook")${reset}"
                    ((THREATS_FOUND++))
                fi
            fi
        done
    fi
    
    # Check for custom crash database (could exfiltrate data)
    if [ -f /etc/apport/crashdb.conf ]; then
        local custom_db=$(grep -v "^#" /etc/apport/crashdb.conf 2>/dev/null | grep -E "http|ftp|scp")
        if [ -n "$custom_db" ]; then
            echo -e "${yellow}⚠ Custom crash database URL:${reset}"
            echo "$custom_db" | sed 's/^/    /'
        fi
    fi
    echo ""
    
    ############################################################################
    # PHASE III: xed (Mint Text Editor) Plugin Backdoors
    # Why setters use it: Text editor plugins run when editing files
    # Why teams miss it: Editor plugins seem like productivity tools
    ############################################################################
    echo -e "${cyan}${bold}[MEDIUM] Checking xed Plugin Backdoors${reset}"
    
    # System xed plugins
    local xed_plugins="/usr/lib/x86_64-linux-gnu/xed/plugins"
    if [ -d "$xed_plugins" ]; then
        for plugin in "$xed_plugins"/*.py; do
            [ ! -f "$plugin" ] && continue
            
            # Check for network/shell operations
            if grep -qE "subprocess|socket|urllib|requests|os\.system" "$plugin" 2>/dev/null; then
                if grep -qE "connect|bind|listen|popen|exec\(" "$plugin" 2>/dev/null; then
                    echo -e "${yellow}⚠ xed plugin with network/exec: $(basename "$plugin")${reset}"
                fi
            fi
        done
    fi
    
    # User xed plugins
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user=$(basename "$home")
        local user_plugins="$home/.local/share/xed/plugins"
        
        if [ -d "$user_plugins" ]; then
            echo -e "${cyan}$user has xed plugins:${reset}"
            for plugin in "$user_plugins"/*.py "$user_plugins"/*/*.py; do
                [ ! -f "$plugin" ] && continue
                echo "    • $(basename "$plugin")"
                
                # Quick backdoor check
                if grep -qE "subprocess|socket|os\.system" "$plugin" 2>/dev/null; then
                    echo -e "${yellow}      Contains subprocess/socket calls${reset}"
                fi
            done
        fi
    done
    echo ""
    
    ############################################################################
    # PHASE III: Mint Polkit Rules
    # Why setters use it: Polkit controls authentication prompts
    # Why teams miss it: Polkit rules are complex JavaScript
    ############################################################################
    echo -e "${cyan}${bold}[MEDIUM] Checking Mint Polkit Rules${reset}"
    
    # Check for Mint-specific polkit overrides
    if [ -d /etc/polkit-1/localauthority ]; then
        for pk_file in /etc/polkit-1/localauthority/*/*.pkla; do
            [ ! -f "$pk_file" ] && continue
            
            # Check if any action is set to "yes" (no auth required)
            if grep -qE "ResultAny=yes|ResultInactive=yes|ResultActive=yes" "$pk_file" 2>/dev/null; then
                local action=$(grep "^Action=" "$pk_file" 2>/dev/null | head -1)
                echo -e "${yellow}⚠ Polkit override allows no-auth: $(basename "$pk_file")${reset}"
                echo "    $action"
            fi
        done
    fi
    
    # Check JavaScript polkit rules
    if [ -d /etc/polkit-1/rules.d ]; then
        for rules_file in /etc/polkit-1/rules.d/*.rules; do
            [ ! -f "$rules_file" ] && continue
            
            # Check for broad "allow" rules
            if grep -qE 'return.*polkit\.Result\.YES' "$rules_file" 2>/dev/null; then
                echo -e "${yellow}⚠ Polkit rule with blanket allow: $(basename "$rules_file")${reset}"
                grep -B2 'return.*polkit\.Result\.YES' "$rules_file" 2>/dev/null | head -5 | sed 's/^/    /'
            fi
        done
    fi
    echo ""
}

# Run Phase III Mint-specific checks
check_mint_specific_persistence

################################################################################
# RKHunter Scan
################################################################################

if command_exists rkhunter; then
    echo -e "${cyan}${bold}Running RKHunter Scan${reset}"
    echo -e "${cyan}Checking for rootkits and backdoors...${reset}"
    echo ""
    
    if YN_prompt "Run rkhunter scan?" Y; then
        # Update rkhunter database
        echo -e "${cyan}Updating rkhunter database...${reset}"
        rkhunter --update &>/dev/null
        
        echo -e "${cyan}Scanning system (this may take a few minutes)...${reset}"
        
        # Run scan
        rkhunter --check --skip-keypress --report-warnings-only > "$SCAN_DIR/rkhunter_scan.txt" 2>&1
        
        # Check for warnings
        warnings=$(grep -i "warning" "$SCAN_DIR/rkhunter_scan.txt" | wc -l)
        
        if [ $warnings -gt 0 ]; then
            ((THREATS_FOUND+=$warnings))
            echo -e "${red}⚠ Found $warnings warning(s)${reset}"
            echo -e "${yellow}Review: $SCAN_DIR/rkhunter_scan.txt${reset}"
        else
            echo -e "${green}✓ No threats detected by rkhunter${reset}"
        fi
        
        ((SCANS_COMPLETED++))
    fi
    
    echo ""
    separator
fi

################################################################################
# chkrootkit Scan
################################################################################

if command_exists chkrootkit; then
    echo -e "${cyan}${bold}Running chkrootkit Scan${reset}"
    echo ""
    
    if YN_prompt "Run chkrootkit scan?" Y; then
        echo -e "${cyan}Scanning for rootkits...${reset}"
        
        chkrootkit > "$SCAN_DIR/chkrootkit_scan.txt" 2>&1
        
        # Check for infections
        infections=$(grep -i "INFECTED" "$SCAN_DIR/chkrootkit_scan.txt" | wc -l)
        
        if [ $infections -gt 0 ]; then
            ((THREATS_FOUND+=$infections))
            echo -e "${red}⚠ Possible infections detected: $infections${reset}"
            grep -i "INFECTED" "$SCAN_DIR/chkrootkit_scan.txt" | head -10
            echo -e "${yellow}Full report: $SCAN_DIR/chkrootkit_scan.txt${reset}"
        else
            echo -e "${green}✓ No infections detected by chkrootkit${reset}"
        fi
        
        ((SCANS_COMPLETED++))
    fi
    
    echo ""
    separator
fi

################################################################################
# Lynis Audit
################################################################################

if command_exists lynis; then
    echo -e "${cyan}${bold}Running Lynis Security Audit${reset}"
    echo ""
    
    if YN_prompt "Run lynis audit?" Y; then
        echo -e "${cyan}Performing comprehensive security audit...${reset}"
        
        lynis audit system --quick --quiet > "$SCAN_DIR/lynis_audit.txt" 2>&1
        
        # Extract warnings and suggestions
        warnings=$(grep -c "Warning" "$SCAN_DIR/lynis_audit.txt" || echo "0")
        suggestions=$(grep -c "Suggestion" "$SCAN_DIR/lynis_audit.txt" || echo "0")
        
        echo -e "${yellow}Warnings: $warnings${reset}"
        echo -e "${cyan}Suggestions: $suggestions${reset}"
        echo -e "${cyan}Full report: $SCAN_DIR/lynis_audit.txt${reset}"
        
        ((SCANS_COMPLETED++))
    fi
    
    echo ""
    separator
fi

################################################################################
# Suspicious Process Detection
################################################################################

echo -e "${cyan}${bold}Checking for Suspicious Processes${reset}"
echo ""

# High CPU/Memory processes
high_usage=$(ps aux --sort=-%cpu,%mem | awk 'NR>1 && ($3 > 80 || $4 > 80) {print}')

if [ -n "$high_usage" ]; then
    echo -e "${yellow}⚠ High resource usage processes:${reset}"
    echo "$high_usage" | head -5
    echo "$high_usage" > "$SCAN_DIR/suspicious_processes.txt"
else
    echo -e "${green}✓ No suspicious high-usage processes${reset}"
fi

echo ""
separator

################################################################################
# Hidden Files in Unusual Locations
################################################################################

echo -e "${cyan}${bold}Scanning for Hidden Files in Critical Directories${reset}"
echo ""

if YN_prompt "Search for hidden files?" Y; then
    echo -e "${cyan}Scanning /tmp, /var/tmp, /dev/shm...${reset}"
    
    hidden=$(find /tmp /var/tmp /dev/shm -type f -name ".*" 2>/dev/null)
    
    if [ -n "$hidden" ]; then
        count=$(echo "$hidden" | wc -l)
        ((THREATS_FOUND+=$count))
        
        echo -e "${yellow}⚠ Found $count hidden file(s):${reset}"
        echo "$hidden" | head -10
        echo "$hidden" > "$SCAN_DIR/hidden_files.txt"
    else
        echo -e "${green}✓ No hidden files in temporary directories${reset}"
    fi
fi

echo ""
separator

################################################################################
# Backdoor Port Detection
################################################################################

echo -e "${cyan}${bold}Checking for Backdoor Ports${reset}"
echo ""

# Common backdoor ports
declare -a BACKDOOR_PORTS=(1337 31337 12345 54321 4444 5555 6666 7777 8888 9999)

echo -e "${cyan}Scanning for suspicious listening ports...${reset}"

suspicious_ports=""
for port in "${BACKDOOR_PORTS[@]}"; do
    if ss -tlnp 2>/dev/null | grep -q ":$port"; then
        suspicious_ports="$suspicious_ports $port"
        ((THREATS_FOUND++))
    fi
done

if [ -n "$suspicious_ports" ]; then
    echo -e "${red}⚠ Suspicious ports open:$suspicious_ports${reset}"
    ss -tlnp | grep -E ":($(IFS=\|; echo "${BACKDOOR_PORTS[*]}"))" > "$SCAN_DIR/backdoor_ports.txt"
else
    echo -e "${green}✓ No known backdoor ports detected${reset}"
fi

echo ""
separator

################################################################################
# Suspicious Cron Jobs
################################################################################

echo -e "${cyan}${bold}Auditing Cron Jobs${reset}"
echo ""

echo -e "${cyan}Checking for suspicious scheduled tasks...${reset}"

# Gather all cron entries
{
    cat /etc/crontab 2>/dev/null
    cat /etc/cron.d/* 2>/dev/null
    cat /var/spool/cron/crontabs/* 2>/dev/null
} | grep -v "^#" | grep -v "^$" > "$SCAN_DIR/cron_jobs.txt"

if [ -s "$SCAN_DIR/cron_jobs.txt" ]; then
    echo -e "${cyan}Found cron jobs - review: $SCAN_DIR/cron_jobs.txt${reset}"
else
    echo -e "${green}✓ No user cron jobs found${reset}"
fi

echo ""
separator

################################################################################
# Summary Report
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Security Scan Summary${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

echo -e "${cyan}Tools Available: ${TOOLS_AVAILABLE}${reset}"
echo -e "${green}Scans Completed: ${SCANS_COMPLETED}${reset}"
echo -e "${red}Potential Threats: ${THREATS_FOUND}${reset}"
echo ""

if [ $THREATS_FOUND -eq 0 ]; then
    echo -e "${green}✓ No immediate threats detected${reset}"
else
    echo -e "${red}⚠ Review findings in scan reports${reset}"
fi

echo ""
echo -e "${cyan}Scan reports saved to: ${SCAN_DIR}/${reset}"
echo -e "  ${cyan}• rkhunter_scan.txt${reset}"
echo -e "  ${cyan}• chkrootkit_scan.txt${reset}"
echo -e "  ${cyan}• lynis_audit.txt${reset}"
echo -e "  ${cyan}• suspicious_processes.txt${reset}"
echo -e "  ${cyan}• hidden_files.txt${reset}"
echo -e "  ${cyan}• backdoor_ports.txt${reset}"
echo -e "  ${cyan}• cron_jobs.txt${reset}"
echo ""

echo -e "${yellow}Recommended Actions:${reset}"
echo -e "  ${cyan}1. Review all scan reports carefully${reset}"
echo -e "  ${cyan}2. Investigate any warnings or infections${reset}"
echo -e "  ${cyan}3. Check process owners and network connections${reset}"
echo -e "  ${cyan}4. Update and re-scan if threats found${reset}"
echo ""

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

exit 0
