#!/bin/bash
################################################################################
# Century Scripts - Advanced Privilege Escalation Detector
# Elite detection of privilege escalation vectors
# Catches what automated scanners miss
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
RESULTS_DIR="${CENTURY_ROOT}/privesc_scans"
REPORT_FILE="${RESULTS_DIR}/privesc_report_${TIMESTAMP}.txt"

mkdir -p "$RESULTS_DIR"

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${red}        Century Privilege Escalation Detector${reset}"
echo -e "${dim}        Every path to root, every backdoor exposed${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

{
    echo "PRIVILEGE ESCALATION DETECTION REPORT"
    echo "======================================"
    echo "Scan Date: $(date)"
    echo "Hostname: $(hostname)"
    echo ""
} > "$REPORT_FILE"

critical_findings=0
high_findings=0
medium_findings=0

################################################################################
# SUID/SGID Binary Analysis
################################################################################

echo -e "${red}${bold}[1/12] SUID/SGID Binary Analysis${reset}"
echo ""

# Find all SUID binaries
echo -e "${blue}  Scanning for SUID binaries...${reset}"
suid_files=$(find / -type f -perm -4000 2>/dev/null)
suid_count=$(echo "$suid_files" | wc -l)

echo "SUID Binaries Found: $suid_count" >> "$REPORT_FILE"
echo "-----------------------------------" >> "$REPORT_FILE"

# Dangerous SUID binaries that should NEVER be SUID
dangerous_suid=(
    "nmap" "vim" "vi" "nano" "emacs" "perl" "python" "ruby" "lua"
    "node" "php" "awk" "find" "bash" "sh" "dash" "tcsh" "csh"
    "less" "more" "cp" "mv" "dd" "tar" "zip" "unzip"
)

for binary in "${dangerous_suid[@]}"; do
    if echo "$suid_files" | grep -q "/$binary\$"; then
        path=$(echo "$suid_files" | grep "/$binary\$" | head -1)
        echo -e "${red}  ⚠️  CRITICAL: Dangerous SUID binary: $path${reset}"
        echo "CRITICAL: Exploitable SUID - $path" >> "$REPORT_FILE"
        ((critical_findings++))
    fi
done

# Check for unusual SUID locations
unusual_suid=$(echo "$suid_files" | grep -E "(^/home|^/tmp|^/var/tmp|^/dev/shm)")
if [ -n "$unusual_suid" ]; then
    echo -e "${red}  ⚠️  CRITICAL: SUID binaries in unusual locations:${reset}"
    echo "$unusual_suid" | while read -r file; do
        echo -e "${red}     - $file${reset}"
        echo "CRITICAL: Suspicious SUID location - $file" >> "$REPORT_FILE"
        ((critical_findings++))
    done
fi

# Check SGID binaries
sgid_files=$(find / -type f -perm -2000 2>/dev/null)
sgid_count=$(echo "$sgid_files" | wc -l)
echo ""
echo "SGID Binaries Found: $sgid_count" >> "$REPORT_FILE"

if [ "$sgid_count" -gt 50 ]; then
    echo -e "${yellow}  ⚠️  MEDIUM: Unusually high number of SGID binaries ($sgid_count)${reset}"
    ((medium_findings++))
fi

separator

################################################################################
# Sudo Configuration Analysis
################################################################################

echo -e "${red}${bold}[2/12] Sudo Configuration Deep Analysis${reset}"
echo ""

# Check for NOPASSWD entries
echo -e "${blue}  Analyzing sudo configuration...${reset}"
nopasswd_entries=$(grep -r "NOPASSWD" /etc/sudoers.d/ /etc/sudoers 2>/dev/null | grep -v "^#")

if [ -n "$nopasswd_entries" ]; then
    echo -e "${red}  ⚠️  HIGH: NOPASSWD sudo entries found:${reset}"
    echo "$nopasswd_entries" | while read -r entry; do
        echo -e "${red}     $entry${reset}"
        echo "HIGH: NOPASSWD sudo - $entry" >> "$REPORT_FILE"
        ((high_findings++))
    done
fi

# Check for wildcard sudo rules
wildcard_rules=$(grep -r "\*" /etc/sudoers.d/ /etc/sudoers 2>/dev/null | grep -v "^#" | grep -v "ALL")
if [ -n "$wildcard_rules" ]; then
    echo -e "${yellow}  ⚠️  MEDIUM: Wildcard patterns in sudo rules${reset}"
    ((medium_findings++))
fi

# Check for sudo rules allowing shell access
shell_rules=$(grep -rE "(bash|sh|zsh|tcsh|csh)" /etc/sudoers.d/ /etc/sudoers 2>/dev/null | grep -v "^#")
if [ -n "$shell_rules" ]; then
    echo -e "${red}  ⚠️  HIGH: Sudo rules granting shell access:${reset}"
    echo "$shell_rules" | while read -r rule; do
        echo -e "${red}     $rule${reset}"
        echo "HIGH: Sudo shell access - $rule" >> "$REPORT_FILE"
        ((high_findings++))
    done
fi

# Check sudoers file permissions
if [ -f /etc/sudoers ]; then
    sudoers_perms=$(stat -c "%a" /etc/sudoers)
    if [ "$sudoers_perms" != "440" ] && [ "$sudoers_perms" != "400" ]; then
        echo -e "${red}  ⚠️  CRITICAL: Insecure /etc/sudoers permissions: $sudoers_perms${reset}"
        echo "CRITICAL: Insecure sudoers permissions - $sudoers_perms" >> "$REPORT_FILE"
        ((critical_findings++))
    fi
fi

separator

################################################################################
# Writable Configuration Files
################################################################################

echo -e "${red}${bold}[3/12] Writable System Configuration Files${reset}"
echo ""

echo -e "${blue}  Scanning for writable configs...${reset}"

# Check critical system files
critical_files=(
    "/etc/passwd"
    "/etc/shadow"
    "/etc/group"
    "/etc/sudoers"
    "/etc/ssh/sshd_config"
    "/etc/crontab"
)

for file in "${critical_files[@]}"; do
    if [ -f "$file" ] && [ -w "$file" ]; then
        perms=$(stat -c "%a" "$file")
        echo -e "${red}  ⚠️  CRITICAL: Writable critical file: $file ($perms)${reset}"
        echo "CRITICAL: Writable system file - $file" >> "$REPORT_FILE"
        ((critical_findings++))
    fi
done

# Find world-writable files in system directories
world_writable=$(find /etc /bin /sbin /usr/bin /usr/sbin /usr/local/bin -type f -perm -002 2>/dev/null)
if [ -n "$world_writable" ]; then
    count=$(echo "$world_writable" | wc -l)
    echo -e "${red}  ⚠️  HIGH: $count world-writable system files${reset}"
    echo "HIGH: $count world-writable system files" >> "$REPORT_FILE"
    echo "$world_writable" | head -10 >> "$REPORT_FILE"
    ((high_findings++))
fi

separator

################################################################################
# Cron Job Analysis
################################################################################

echo -e "${red}${bold}[4/12] Cron Job Privilege Escalation Vectors${reset}"
echo ""

echo -e "${blue}  Analyzing cron configurations...${reset}"

# Check for world-writable cron files
writable_cron=$(find /etc/cron* -type f -perm -002 2>/dev/null)
if [ -n "$writable_cron" ]; then
    echo -e "${red}  ⚠️  CRITICAL: World-writable cron files:${reset}"
    echo "$writable_cron" | while read -r file; do
        echo -e "${red}     $file${reset}"
        echo "CRITICAL: Writable cron file - $file" >> "$REPORT_FILE"
        ((critical_findings++))
    done
fi

# Check for suspicious cron job commands
suspicious_cron=$(grep -r "wget\|curl\|nc\|bash -c\|python -c\|perl -e" /etc/cron* /var/spool/cron 2>/dev/null | grep -v "^#")
if [ -n "$suspicious_cron" ]; then
    echo -e "${yellow}  ⚠️  MEDIUM: Suspicious commands in cron jobs:${reset}"
    echo "$suspicious_cron" | head -5 | while read -r job; do
        echo -e "${yellow}     $job${reset}"
    done
    ((medium_findings++))
fi

# Check cron file permissions
for crondir in /etc/cron.d /etc/cron.daily /etc/cron.hourly /etc/cron.monthly /etc/cron.weekly; do
    if [ -d "$crondir" ]; then
        dir_perms=$(stat -c "%a" "$crondir")
        if [ "$dir_perms" != "755" ] && [ "$dir_perms" != "700" ]; then
            echo -e "${yellow}  ⚠️  MEDIUM: Unusual permissions on $crondir: $dir_perms${reset}"
            ((medium_findings++))
        fi
    fi
done

separator

################################################################################
# Kernel Exploitation Checks
################################################################################

echo -e "${red}${bold}[5/12] Kernel Exploitation Vectors${reset}"
echo ""

echo -e "${blue}  Checking kernel security...${reset}"

# Check kernel version against known exploits
kernel_version=$(uname -r)
echo "Kernel Version: $kernel_version" >> "$REPORT_FILE"

# Check for common kernel exploit conditions
if [ -e /proc/sys/kernel/dmesg_restrict ]; then
    dmesg_restrict=$(cat /proc/sys/kernel/dmesg_restrict)
    if [ "$dmesg_restrict" = "0" ]; then
        echo -e "${yellow}  ⚠️  MEDIUM: dmesg accessible to non-root (info leak)${reset}"
        ((medium_findings++))
    fi
fi

# Check kernel module loading
if [ -e /proc/sys/kernel/modules_disabled ]; then
    modules_disabled=$(cat /proc/sys/kernel/modules_disabled)
    if [ "$modules_disabled" = "0" ]; then
        echo -e "${yellow}  ⚠️  MEDIUM: Kernel module loading not disabled${reset}"
        ((medium_findings++))
    fi
fi

# Check for loadable kernel modules in unusual locations
unusual_modules=$(find /tmp /home /var/tmp -name "*.ko" 2>/dev/null)
if [ -n "$unusual_modules" ]; then
    echo -e "${red}  ⚠️  CRITICAL: Kernel modules in unusual locations:${reset}"
    echo "$unusual_modules" | while read -r mod; do
        echo -e "${red}     $mod${reset}"
        echo "CRITICAL: Suspicious kernel module - $mod" >> "$REPORT_FILE"
        ((critical_findings++))
    done
fi

separator

################################################################################
# Environment Variable Analysis
################################################################################

echo -e "${red}${bold}[6/12] Environment Variable Exploitation${reset}"
echo ""

echo -e "${blue}  Analyzing environment security...${reset}"

# Check LD_PRELOAD and LD_LIBRARY_PATH exploitation
if [ -n "$LD_PRELOAD" ]; then
    echo -e "${red}  ⚠️  CRITICAL: LD_PRELOAD is set: $LD_PRELOAD${reset}"
    echo "CRITICAL: LD_PRELOAD set - $LD_PRELOAD" >> "$REPORT_FILE"
    ((critical_findings++))
fi

if [ -n "$LD_LIBRARY_PATH" ]; then
    echo -e "${yellow}  ⚠️  MEDIUM: LD_LIBRARY_PATH is set: $LD_LIBRARY_PATH${reset}"
    ((medium_findings++))
fi

# Check for writable library directories
lib_dirs=("/lib" "/usr/lib" "/lib64" "/usr/lib64")
for libdir in "${lib_dirs[@]}"; do
    if [ -d "$libdir" ]; then
        writable_libs=$(find "$libdir" -type f -perm -002 2>/dev/null | head -5)
        if [ -n "$writable_libs" ]; then
            echo -e "${red}  ⚠️  HIGH: Writable libraries in $libdir${reset}"
            ((high_findings++))
        fi
    fi
done

separator

################################################################################
# Service & Daemon Analysis
################################################################################

echo -e "${red}${bold}[7/12] Service Privilege Escalation Vectors${reset}"
echo ""

echo -e "${blue}  Analyzing service configurations...${reset}"

# Check for services running as root with writable configs
systemctl list-units --type=service --state=running --no-pager | grep "\.service" | awk '{print $1}' | while read -r service; do
    service_file="/lib/systemd/system/$service"
    if [ -f "$service_file" ] && [ -w "$service_file" ]; then
        echo -e "${red}  ⚠️  CRITICAL: Writable service file for running service: $service${reset}"
        echo "CRITICAL: Writable service file - $service_file" >> "$REPORT_FILE"
        ((critical_findings++))
    fi
done

# Check for services with sudo/capabilities
services_with_caps=$(systemctl show -p ExecStart --all | grep -i "sudo\|su ")
if [ -n "$services_with_caps" ]; then
    echo -e "${yellow}  ⚠️  MEDIUM: Services using sudo/su in ExecStart${reset}"
    ((medium_findings++))
fi

separator

################################################################################
# Capability Analysis
################################################################################

echo -e "${red}${bold}[8/12] Linux Capabilities Exploitation${reset}"
echo ""

echo -e "${blue}  Scanning for dangerous capabilities...${reset}"

# Find binaries with capabilities
cap_files=$(getcap -r / 2>/dev/null)

# Dangerous capabilities
if echo "$cap_files" | grep -q "cap_setuid"; then
    echo -e "${red}  ⚠️  CRITICAL: Binaries with cap_setuid:${reset}"
    echo "$cap_files" | grep "cap_setuid" | while read -r line; do
        echo -e "${red}     $line${reset}"
        echo "CRITICAL: cap_setuid - $line" >> "$REPORT_FILE"
        ((critical_findings++))
    done
fi

if echo "$cap_files" | grep -q "cap_dac_override"; then
    echo -e "${yellow}  ⚠️  MEDIUM: Binaries with cap_dac_override${reset}"
    ((medium_findings++))
fi

separator

################################################################################
# PATH Hijacking Analysis
################################################################################

echo -e "${red}${bold}[9/12] PATH Hijacking Vectors${reset}"
echo ""

echo -e "${blue}  Analyzing PATH security...${reset}"

# Check for writable directories in PATH
IFS=':' read -ra PATH_DIRS <<< "$PATH"
for dir in "${PATH_DIRS[@]}"; do
    if [ -d "$dir" ] && [ -w "$dir" ]; then
        echo -e "${red}  ⚠️  HIGH: Writable directory in PATH: $dir${reset}"
        echo "HIGH: Writable PATH directory - $dir" >> "$REPORT_FILE"
        ((high_findings++))
    fi
done

# Check for . (current directory) in PATH
if echo "$PATH" | grep -q "^\.:\|:\.:\|:\.$"; then
    echo -e "${yellow}  ⚠️  MEDIUM: Current directory (.) in PATH${reset}"
    ((medium_findings++))
fi

separator

################################################################################
# Docker/Container Escape Vectors
################################################################################

echo -e "${red}${bold}[10/12] Container Escape Vectors${reset}"
echo ""

if command_exists docker; then
    echo -e "${blue}  Analyzing Docker security...${reset}"
    
    # Check if user is in docker group
    docker_group_users=$(getent group docker | cut -d: -f4)
    if [ -n "$docker_group_users" ]; then
        echo -e "${red}  ⚠️  CRITICAL: Users in docker group (root equivalent):${reset}"
        echo -e "${red}     $docker_group_users${reset}"
        echo "CRITICAL: Docker group membership - $docker_group_users" >> "$REPORT_FILE"
        ((critical_findings++))
    fi
    
    # Check for docker.sock permissions
    if [ -S /var/run/docker.sock ]; then
        sock_perms=$(stat -c "%a" /var/run/docker.sock)
        if [ "$sock_perms" = "666" ] || [ "$sock_perms" = "777" ]; then
            echo -e "${red}  ⚠️  CRITICAL: Insecure docker.sock permissions: $sock_perms${reset}"
            echo "CRITICAL: Insecure docker.sock - $sock_perms" >> "$REPORT_FILE"
            ((critical_findings++))
        fi
    fi
else
    echo -e "${green}  ✓ Docker not installed${reset}"
fi

separator

################################################################################
# Password & Authentication Bypass
################################################################################

echo -e "${red}${bold}[11/12] Authentication Bypass Vectors${reset}"
echo ""

echo -e "${blue}  Checking authentication security...${reset}"

# Check for accounts with empty passwords in shadow
empty_pass=$(awk -F: '$2 == "" {print $1}' /etc/shadow 2>/dev/null)
if [ -n "$empty_pass" ]; then
    echo -e "${red}  ⚠️  CRITICAL: Accounts with empty passwords:${reset}"
    echo "$empty_pass" | while read -r user; do
        echo -e "${red}     $user${reset}"
        echo "CRITICAL: Empty password - $user" >> "$REPORT_FILE"
        ((critical_findings++))
    done
fi

# Check for users with UID 0
uid0_users=$(awk -F: '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)
if [ -n "$uid0_users" ]; then
    echo -e "${red}  ⚠️  CRITICAL: Non-root users with UID 0:${reset}"
    echo "$uid0_users" | while read -r user; do
        echo -e "${red}     $user${reset}"
        echo "CRITICAL: UID 0 user - $user" >> "$REPORT_FILE"
        ((critical_findings++))
    done
fi

# Check PAM configuration for vulnerabilities
if [ -d /etc/pam.d ]; then
    nullok_configs=$(grep -r "nullok" /etc/pam.d/ 2>/dev/null)
    if [ -n "$nullok_configs" ]; then
        echo -e "${yellow}  ⚠️  MEDIUM: PAM configured to allow null passwords${reset}"
        ((medium_findings++))
    fi
fi

separator

################################################################################
# Persistence Mechanism Detection
################################################################################

echo -e "${red}${bold}[12/12] Persistence Mechanism Detection${reset}"
echo ""

echo -e "${blue}  Scanning for backdoor persistence...${reset}"

# Check for unauthorized SSH keys
for homedir in /home/*; do
    [ -d "$homedir" ] || continue
    authorized_keys="$homedir/.ssh/authorized_keys"
    if [ -f "$authorized_keys" ]; then
        key_count=$(grep -c "^ssh-" "$authorized_keys" 2>/dev/null || echo 0)
        if [ "$key_count" -gt 5 ]; then
            echo -e "${yellow}  ⚠️  MEDIUM: Many SSH keys in $authorized_keys ($key_count keys)${reset}"
            ((medium_findings++))
        fi
    fi
done

# Check for suspicious systemd timers
suspicious_timers=$(systemctl list-timers --all | grep -iE "tmp|home|wget|curl" || true)
if [ -n "$suspicious_timers" ]; then
    echo -e "${yellow}  ⚠️  MEDIUM: Suspicious systemd timers detected${reset}"
    ((medium_findings++))
fi

# Check rc.local for suspicious content
if [ -f /etc/rc.local ]; then
    suspicious_rc=$(grep -E "wget|curl|nc |bash -c" /etc/rc.local 2>/dev/null)
    if [ -n "$suspicious_rc" ]; then
        echo -e "${red}  ⚠️  HIGH: Suspicious commands in /etc/rc.local${reset}"
        ((high_findings++))
    fi
fi

separator

################################################################################
# Generate Final Report
################################################################################

total_findings=$((critical_findings + high_findings + medium_findings))

{
    echo ""
    echo "PRIVILEGE ESCALATION SUMMARY"
    echo "============================"
    echo "CRITICAL: $critical_findings"
    echo "HIGH:     $high_findings"
    echo "MEDIUM:   $medium_findings"
    echo "TOTAL:    $total_findings"
} >> "$REPORT_FILE"

echo ""
echo -e "${blue}${bold}Scan Complete${reset}"
echo ""

if [ "$critical_findings" -gt 0 ]; then
    echo -e "${red}${bold}⚠️  CRITICAL RISK: $critical_findings privilege escalation vectors found!${reset}"
elif [ "$high_findings" -gt 0 ]; then
    echo -e "${yellow}${bold}⚠️  HIGH RISK: $high_findings privilege escalation vectors found${reset}"
elif [ "$medium_findings" -gt 0 ]; then
    echo -e "${cyan}${bold}ℹ️  MEDIUM RISK: $medium_findings potential escalation vectors${reset}"
else
    echo -e "${green}${bold}✓ LOW RISK: No major privilege escalation vectors detected${reset}"
fi

echo ""
echo -e "${cyan}Full report: $REPORT_FILE${reset}"
echo ""

# Update status
echo "privesc_scan" >> "${CENTURY_ROOT}/status.txt"

exit 0
