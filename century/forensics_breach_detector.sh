#!/bin/bash
################################################################################
# Century Scripts - Forensics & Breach Detection
# Advanced breach detection and system forensics for CyberPatriot
# Detects intrusions, malicious activity, and suspicious patterns
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
RESULTS_DIR="${CENTURY_ROOT}/forensics"
REPORT_FILE="${RESULTS_DIR}/forensics_report_${TIMESTAMP}.txt"
EVIDENCE_DIR="${RESULTS_DIR}/evidence_${TIMESTAMP}"

mkdir -p "$RESULTS_DIR" "$EVIDENCE_DIR"

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${magenta}        Century Forensics & Breach Detector${reset}"
echo -e "${dim}        Hunt the hunters, expose the breach${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

{
    echo "FORENSICS & BREACH DETECTION REPORT"
    echo "===================================="
    echo "Analysis Date: $(date)"
    echo "Hostname: $(hostname)"
    echo "Uptime: $(uptime -p)"
    echo ""
} > "$REPORT_FILE"

breach_indicators=0
suspicious_activities=0
evidence_collected=0

################################################################################
# Timeline Analysis - Unauthorized Changes
################################################################################

echo -e "${magenta}${bold}[1/10] Timeline Analysis - Recent System Changes${reset}"
echo ""

echo -e "${blue}  Analyzing recently modified files...${reset}"

# Find files modified in last 24 hours in critical locations
echo "FILES MODIFIED IN LAST 24 HOURS" >> "$REPORT_FILE"
echo "===============================" >> "$REPORT_FILE"

recent_etc=$(find /etc -type f -mtime -1 2>/dev/null | head -20)
if [ -n "$recent_etc" ]; then
    echo -e "${yellow}  ⚠️  Files modified in /etc (last 24h):${reset}"
    echo "$recent_etc" | while read -r file; do
        mod_time=$(stat -c "%y" "$file" 2>/dev/null | cut -d. -f1)
        echo -e "${yellow}     $file ($mod_time)${reset}"
        echo "MODIFIED: $file - $mod_time" >> "$REPORT_FILE"
    done
    ((suspicious_activities++))
fi

# Check for files created/modified in suspicious locations
suspicious_locations=("/tmp" "/var/tmp" "/dev/shm" "/home")
for location in "${suspicious_locations[@]}"; do
    recent_files=$(find "$location" -type f -mtime -1 2>/dev/null | grep -vE "\.cache|\.local|\.config" | head -10)
    if [ -n "$recent_files" ]; then
        echo -e "${yellow}  ⚠️  Recent files in $location:${reset}"
        echo "$recent_files" | while read -r file; do
            size=$(stat -c "%s" "$file" 2>/dev/null)
            mod_time=$(stat -c "%y" "$file" 2>/dev/null | cut -d. -f1)
            echo -e "${yellow}     $file (${size} bytes, $mod_time)${reset}"
        done
        ((suspicious_activities++))
    fi
done

separator

################################################################################
# Network Connection Analysis
################################################################################

echo -e "${magenta}${bold}[2/10] Network Connection Analysis${reset}"
echo ""

echo -e "${blue}  Analyzing active network connections...${reset}"

echo "NETWORK CONNECTIONS" >> "$REPORT_FILE"
echo "===================" >> "$REPORT_FILE"

# Capture current connections
ss -tunap > "${EVIDENCE_DIR}/network_connections.txt" 2>/dev/null

# Look for suspicious connections
suspicious_ports=(
    "31337" "12345" "54321" "6667" "6668" "6669"  # Common backdoor ports
    "4444" "5555" "8080" "9999"  # Metasploit/common exploit ports
)

for port in "${suspicious_ports[@]}"; do
    if ss -tunap | grep -q ":${port} "; then
        echo -e "${red}  ⚠️  BREACH INDICATOR: Suspicious port active: $port${reset}"
        connection=$(ss -tunap | grep ":${port} " | head -1)
        echo "BREACH: Suspicious port $port - $connection" >> "$REPORT_FILE"
        ((breach_indicators++))
    fi
done

# Check for excessive connections from single IP
echo "" >> "$REPORT_FILE"
echo "TOP NETWORK CONNECTIONS BY IP:" >> "$REPORT_FILE"
ss -tunap | awk '{print $6}' | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | sort | uniq -c | sort -rn | head -10 | while read -r count ip; do
    if [ "$count" -gt 50 ]; then
        echo -e "${yellow}  ⚠️  High connection count from IP $ip: $count connections${reset}"
        echo "SUSPICIOUS: $count connections from $ip" >> "$REPORT_FILE"
        ((suspicious_activities++))
    fi
    echo "$count connections from $ip" >> "$REPORT_FILE"
done

# Check for connections to private/RFC1918 addresses that shouldn't be there
external_connections=$(ss -tunap | grep ESTAB | grep -vE "127\.0\.0\.1|192\.168\.|10\.|172\.(1[6-9]|2[0-9]|3[01])\." | grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | sort -u)
if [ -n "$external_connections" ]; then
    echo ""
    echo "EXTERNAL CONNECTIONS:" >> "$REPORT_FILE"
    echo "$external_connections" >> "$REPORT_FILE"
fi

separator

################################################################################
# Process Analysis - Malicious Processes
################################################################################

echo -e "${magenta}${bold}[3/10] Process Analysis - Malicious Activity Detection${reset}"
echo ""

echo -e "${blue}  Scanning running processes...${reset}"

echo "PROCESS ANALYSIS" >> "$REPORT_FILE"
echo "================" >> "$REPORT_FILE"

# Capture full process list
ps auxf > "${EVIDENCE_DIR}/process_list.txt"

# Malicious process patterns
malicious_patterns=(
    "nc -l" "ncat -l" "netcat"  # Reverse shells
    "bash -i" "sh -i" "/bin/sh -i"  # Interactive shells
    "python.*socket" "perl.*socket"  # Script-based backdoors
    "meterpreter" "metasploit" "msf"  # Metasploit
    "mimikatz" "psexec" "winexe"  # Windows attack tools on Linux
    "cryptominer" "xmrig" "minerd"  # Crypto miners
)

for pattern in "${malicious_patterns[@]}"; do
    matches=$(ps aux | grep -iE "$pattern" | grep -v grep)
    if [ -n "$matches" ]; then
        echo -e "${red}  ⚠️  BREACH INDICATOR: Malicious process pattern: $pattern${reset}"
        echo "$matches" | while read -r proc; do
            echo -e "${red}     $proc${reset}"
            echo "BREACH: Malicious process - $proc" >> "$REPORT_FILE"
        done
        ((breach_indicators++))
    fi
done

# Check for processes running from suspicious locations
suspicious_proc_paths=$(ps aux | grep -E "/tmp/|/dev/shm/|/var/tmp/" | grep -v grep)
if [ -n "$suspicious_proc_paths" ]; then
    echo -e "${red}  ⚠️  BREACH INDICATOR: Processes running from temp directories${reset}"
    echo "$suspicious_proc_paths" | while read -r proc; do
        echo -e "${red}     $proc${reset}"
        echo "BREACH: Suspicious process location - $proc" >> "$REPORT_FILE"
    done
    ((breach_indicators++))
fi

# Check for hidden processes (process hollowing detection)
for pid in /proc/[0-9]*; do
    pid_num=$(basename "$pid")
    if [ -f "$pid/cmdline" ]; then
        cmdline=$(tr '\0' ' ' < "$pid/cmdline" 2>/dev/null)
        exe=$(readlink "$pid/exe" 2>/dev/null)
        if [ -n "$exe" ] && [ -n "$cmdline" ]; then
            # Check if exe path is in cmdline
            if ! echo "$cmdline" | grep -q "$exe"; then
                if [ ! -z "$cmdline" ]; then
                    echo -e "${yellow}  ⚠️  Process hollowing suspect: PID $pid_num${reset}"
                    echo -e "${yellow}     CMD: $cmdline${reset}"
                    echo -e "${yellow}     EXE: $exe${reset}"
                    ((suspicious_activities++))
                fi
            fi
        fi
    fi
done

separator

################################################################################
# User Activity Analysis
################################################################################

echo -e "${magenta}${bold}[4/10] User Activity Analysis${reset}"
echo ""

echo -e "${blue}  Analyzing user login activity...${reset}"

echo "USER ACTIVITY" >> "$REPORT_FILE"
echo "=============" >> "$REPORT_FILE"

# Recent logins
last -20 > "${EVIDENCE_DIR}/recent_logins.txt"

# Failed login attempts
lastb -20 > "${EVIDENCE_DIR}/failed_logins.txt" 2>/dev/null || echo "No failed logins recorded" > "${EVIDENCE_DIR}/failed_logins.txt"

# Check for failed login brute force attempts
failed_count=$(lastb 2>/dev/null | wc -l)
if [ "$failed_count" -gt 100 ]; then
    echo -e "${red}  ⚠️  BREACH INDICATOR: High number of failed logins: $failed_count${reset}"
    echo "BREACH: $failed_count failed login attempts" >> "$REPORT_FILE"
    ((breach_indicators++))
elif [ "$failed_count" -gt 20 ]; then
    echo -e "${yellow}  ⚠️  Elevated failed login attempts: $failed_count${reset}"
    ((suspicious_activities++))
fi

# Check for root logins (should be rare/never)
root_logins=$(last | grep "^root " | wc -l)
if [ "$root_logins" -gt 0 ]; then
    echo -e "${yellow}  ⚠️  Root login activity detected: $root_logins instances${reset}"
    last | grep "^root " | head -5 >> "$REPORT_FILE"
    ((suspicious_activities++))
fi

# Check currently logged in users
who_output=$(who)
echo "Currently logged in:" >> "$REPORT_FILE"
echo "$who_output" >> "$REPORT_FILE"

# Check for unusual login times (night/weekend)
current_hour=$(date +%H)
if [ "$current_hour" -ge 0 ] && [ "$current_hour" -le 6 ]; then
    active_users=$(who | wc -l)
    if [ "$active_users" -gt 0 ]; then
        echo -e "${yellow}  ⚠️  Active users during unusual hours (midnight-6am)${reset}"
        ((suspicious_activities++))
    fi
fi

separator

################################################################################
# Shell History Analysis
################################################################################

echo -e "${magenta}${bold}[5/10] Shell History Forensics${reset}"
echo ""

echo -e "${blue}  Analyzing command history for suspicious activity...${reset}"

echo "SHELL HISTORY ANALYSIS" >> "$REPORT_FILE"
echo "======================" >> "$REPORT_FILE"

# Suspicious command patterns
suspicious_cmds=(
    "wget.*http" "curl.*http" "nc -l" "ncat" "bash -i"
    "chmod 777" "chmod +s" "python.*pty" "perl.*socket"
    "rm -rf /" "dd if=/dev/zero" "> /var/log"
    "history -c" "unset HISTFILE" "export HISTFILE=/dev/null"
)

for homedir in /root /home/*; do
    [ -d "$homedir" ] || continue
    username=$(basename "$homedir")
    
    for histfile in "$homedir/.bash_history" "$homedir/.zsh_history"; do
        if [ -f "$histfile" ]; then
            for pattern in "${suspicious_cmds[@]}"; do
                matches=$(grep -iE "$pattern" "$histfile" 2>/dev/null)
                if [ -n "$matches" ]; then
                    echo -e "${red}  ⚠️  BREACH INDICATOR: Suspicious command in $username history${reset}"
                    echo "$matches" | head -3 | while read -r cmd; do
                        echo -e "${red}     $cmd${reset}"
                        echo "BREACH: Suspicious command ($username) - $cmd" >> "$REPORT_FILE"
                    done
                    ((breach_indicators++))
                fi
            done
            
            # Save history as evidence
            cp "$histfile" "${EVIDENCE_DIR}/${username}_history.txt" 2>/dev/null
            ((evidence_collected++))
        fi
    done
done

separator

################################################################################
# Log Analysis - Intrusion Detection
################################################################################

echo -e "${magenta}${bold}[6/10] System Log Analysis - Intrusion Detection${reset}"
echo ""

echo -e "${blue}  Analyzing system logs...${reset}"

echo "LOG ANALYSIS" >> "$REPORT_FILE"
echo "============" >> "$REPORT_FILE"

# Check auth logs for suspicious activity
if [ -f /var/log/auth.log ]; then
    cp /var/log/auth.log "${EVIDENCE_DIR}/auth.log" 2>/dev/null
    ((evidence_collected++))
    
    # Failed sudo attempts
    failed_sudo=$(grep -c "sudo.*incorrect password" /var/log/auth.log 2>/dev/null || echo 0)
    if [ "$failed_sudo" -gt 10 ]; then
        echo -e "${red}  ⚠️  BREACH INDICATOR: $failed_sudo failed sudo attempts${reset}"
        echo "BREACH: $failed_sudo failed sudo attempts" >> "$REPORT_FILE"
        ((breach_indicators++))
    fi
    
    # SSH authentication failures
    ssh_failures=$(grep -c "Failed password" /var/log/auth.log 2>/dev/null || echo 0)
    if [ "$ssh_failures" -gt 50 ]; then
        echo -e "${red}  ⚠️  BREACH INDICATOR: $ssh_failures SSH authentication failures${reset}"
        echo "BREACH: $ssh_failures SSH failures (possible brute force)" >> "$REPORT_FILE"
        ((breach_indicators++))
    fi
    
    # Successful root SSH logins
    root_ssh=$(grep "Accepted.*root" /var/log/auth.log 2>/dev/null)
    if [ -n "$root_ssh" ]; then
        echo -e "${yellow}  ⚠️  Root SSH login detected${reset}"
        echo "SUSPICIOUS: Root SSH login detected" >> "$REPORT_FILE"
        ((suspicious_activities++))
    fi
fi

# Check syslog for anomalies
if [ -f /var/log/syslog ]; then
    # Kernel module insertions
    recent_modules=$(grep "insmod\|modprobe" /var/log/syslog 2>/dev/null | tail -10)
    if [ -n "$recent_modules" ]; then
        echo -e "${yellow}  ⚠️  Recent kernel module activity${reset}"
        ((suspicious_activities++))
    fi
    
    # Segmentation faults (might indicate exploit attempts)
    segfaults=$(grep -c "segfault" /var/log/syslog 2>/dev/null || echo 0)
    if [ "$segfaults" -gt 10 ]; then
        echo -e "${yellow}  ⚠️  Multiple segmentation faults: $segfaults (possible exploit attempts)${reset}"
        ((suspicious_activities++))
    fi
fi

separator

################################################################################
# Rootkit & Backdoor Detection
################################################################################

echo -e "${magenta}${bold}[7/10] Rootkit & Backdoor Detection${reset}"
echo ""

echo -e "${blue}  Scanning for rootkits and backdoors...${reset}"

echo "ROOTKIT DETECTION" >> "$REPORT_FILE"
echo "=================" >> "$REPORT_FILE"

# Check for kernel module rootkits
hidden_modules=$(lsmod | wc -l)
loaded_modules=$(cat /proc/modules | wc -l)
if [ "$hidden_modules" -ne "$loaded_modules" ]; then
    echo -e "${red}  ⚠️  BREACH INDICATOR: Module count mismatch (possible rootkit)${reset}"
    echo "BREACH: lsmod shows $hidden_modules, /proc/modules shows $loaded_modules" >> "$REPORT_FILE"
    ((breach_indicators++))
fi

# Check for LD_PRELOAD backdoors
if [ -f /etc/ld.so.preload ]; then
    echo -e "${red}  ⚠️  BREACH INDICATOR: /etc/ld.so.preload exists (LD_PRELOAD rootkit)${reset}"
    preload_contents=$(cat /etc/ld.so.preload)
    echo "BREACH: LD_PRELOAD backdoor - $preload_contents" >> "$REPORT_FILE"
    cp /etc/ld.so.preload "${EVIDENCE_DIR}/ld.so.preload" 2>/dev/null
    ((breach_indicators++))
    ((evidence_collected++))
fi

# Check for suspicious kernel modules
suspicious_kmodules=("diamorphine" "reptile" "suterusu" "hideproc" "nuk3gh0st")
for mod in "${suspicious_kmodules[@]}"; do
    if lsmod | grep -q "$mod"; then
        echo -e "${red}  ⚠️  BREACH INDICATOR: Known rootkit module: $mod${reset}"
        echo "BREACH: Rootkit kernel module - $mod" >> "$REPORT_FILE"
        ((breach_indicators++))
    fi
done

# Check for hidden files in system directories
hidden_system_files=$(find /bin /sbin /usr/bin /usr/sbin -name ".*" -type f 2>/dev/null)
if [ -n "$hidden_system_files" ]; then
    echo -e "${yellow}  ⚠️  Hidden files in system directories:${reset}"
    echo "$hidden_system_files" | while read -r file; do
        echo -e "${yellow}     $file${reset}"
        echo "SUSPICIOUS: Hidden system file - $file" >> "$REPORT_FILE"
    done
    ((suspicious_activities++))
fi

separator

################################################################################
# SSH Key Analysis
################################################################################

echo -e "${magenta}${bold}[8/10] SSH Key & Authorized Keys Analysis${reset}"
echo ""

echo -e "${blue}  Analyzing SSH keys...${reset}"

echo "SSH KEY ANALYSIS" >> "$REPORT_FILE"
echo "================" >> "$REPORT_FILE"

for homedir in /root /home/*; do
    [ -d "$homedir" ] || continue
    username=$(basename "$homedir")
    
    # Check authorized_keys
    auth_keys="$homedir/.ssh/authorized_keys"
    if [ -f "$auth_keys" ]; then
        key_count=$(grep -c "^ssh-" "$auth_keys" 2>/dev/null || echo 0)
        
        if [ "$key_count" -gt 5 ]; then
            echo -e "${yellow}  ⚠️  User $username has $key_count SSH keys (review for unauthorized)${reset}"
            ((suspicious_activities++))
        fi
        
        # Check for suspicious key comments
        suspicious_keys=$(grep -iE "backdoor|hack|exploit|pwned|root" "$auth_keys" 2>/dev/null)
        if [ -n "$suspicious_keys" ]; then
            echo -e "${red}  ⚠️  BREACH INDICATOR: Suspicious SSH keys for $username${reset}"
            echo "BREACH: Suspicious SSH key - $username" >> "$REPORT_FILE"
            ((breach_indicators++))
        fi
        
        # Copy as evidence
        cp "$auth_keys" "${EVIDENCE_DIR}/${username}_authorized_keys.txt" 2>/dev/null
        ((evidence_collected++))
    fi
    
    # Check for private keys (shouldn't be many)
    private_keys=$(find "$homedir/.ssh" -name "id_*" -not -name "*.pub" 2>/dev/null | wc -l)
    if [ "$private_keys" -gt 3 ]; then
        echo -e "${yellow}  ⚠️  User $username has $private_keys private keys${reset}"
        ((suspicious_activities++))
    fi
done

separator

################################################################################
# Scheduled Task Analysis
################################################################################

echo -e "${magenta}${bold}[9/10] Scheduled Task & Persistence Analysis${reset}"
echo ""

echo -e "${blue}  Analyzing cron jobs and timers...${reset}"

echo "PERSISTENCE MECHANISMS" >> "$REPORT_FILE"
echo "======================" >> "$REPORT_FILE"

# Copy cron configurations as evidence
cp -r /etc/cron* "${EVIDENCE_DIR}/" 2>/dev/null
cp /var/spool/cron/crontabs/* "${EVIDENCE_DIR}/" 2>/dev/null
((evidence_collected++))

# Check for suspicious cron entries
suspicious_cron=$(grep -rE "wget|curl|nc |bash -c|python -c|/tmp/|/dev/shm" /etc/cron* /var/spool/cron 2>/dev/null | grep -v "^#")
if [ -n "$suspicious_cron" ]; then
    echo -e "${red}  ⚠️  BREACH INDICATOR: Suspicious cron jobs detected${reset}"
    echo "$suspicious_cron" | while read -r job; do
        echo -e "${red}     $job${reset}"
        echo "BREACH: Suspicious cron job - $job" >> "$REPORT_FILE"
    done
    ((breach_indicators++))
fi

# Check systemd timers
timer_count=$(systemctl list-timers --all --no-pager | wc -l)
echo "Active systemd timers: $timer_count" >> "$REPORT_FILE"

suspicious_timers=$(systemctl list-timers --all --no-pager | grep -iE "tmp|wget|curl|download")
if [ -n "$suspicious_timers" ]; then
    echo -e "${yellow}  ⚠️  Suspicious systemd timers:${reset}"
    echo "$suspicious_timers" | while read -r timer; do
        echo -e "${yellow}     $timer${reset}"
    done
    ((suspicious_activities++))
fi

# Check rc.local and startup scripts
if [ -f /etc/rc.local ]; then
    suspicious_rc=$(grep -vE "^#|^$" /etc/rc.local | grep -E "wget|curl|nc |bash")
    if [ -n "$suspicious_rc" ]; then
        echo -e "${red}  ⚠️  BREACH INDICATOR: Suspicious startup commands in /etc/rc.local${reset}"
        echo "BREACH: Suspicious rc.local - $suspicious_rc" >> "$REPORT_FILE"
        cp /etc/rc.local "${EVIDENCE_DIR}/rc.local" 2>/dev/null
        ((breach_indicators++))
        ((evidence_collected++))
    fi
fi

separator

################################################################################
# File Integrity Analysis
################################################################################

echo -e "${magenta}${bold}[10/10] Critical File Integrity Check${reset}"
echo ""

echo -e "${blue}  Checking critical system files...${reset}"

echo "FILE INTEGRITY" >> "$REPORT_FILE"
echo "==============" >> "$REPORT_FILE"

# Check for modifications to critical binaries
critical_binaries=("/bin/ls" "/bin/ps" "/bin/netstat" "/usr/bin/who" "/usr/bin/w" "/usr/bin/top")

for binary in "${critical_binaries[@]}"; do
    if [ -f "$binary" ]; then
        # Check if binary was recently modified
        mod_time=$(stat -c %Y "$binary" 2>/dev/null)
        install_time=$(stat -c %Y /bin/bash 2>/dev/null)  # Use bash as reference
        
        diff=$((mod_time - install_time))
        if [ "$diff" -gt 86400 ]; then  # Modified more than a day after bash
            echo -e "${yellow}  ⚠️  Critical binary modified recently: $binary${reset}"
            mod_date=$(stat -c "%y" "$binary" 2>/dev/null)
            echo "SUSPICIOUS: Recent modification - $binary ($mod_date)" >> "$REPORT_FILE"
            ((suspicious_activities++))
        fi
    fi
done

# Check for unusual SUID root binaries
find /usr/bin /usr/local/bin /bin /sbin -type f -perm -4000 -user root 2>/dev/null | while read -r suid_binary; do
    # Check if it's a known safe SUID binary
    basename_binary=$(basename "$suid_binary")
    if ! echo "$basename_binary" | grep -qE "^(su|sudo|passwd|chsh|chfn|gpasswd|newgrp|mount|umount|pkexec|ping)$"; then
        echo -e "${yellow}  ⚠️  Unusual SUID root binary: $suid_binary${reset}"
        echo "SUSPICIOUS: Unusual SUID binary - $suid_binary" >> "$REPORT_FILE"
        ((suspicious_activities++))
    fi
done

separator

################################################################################
# Generate Final Report
################################################################################

echo -e "${magenta}${bold}Forensics Analysis Complete${reset}"
echo ""

{
    echo ""
    echo "FORENSICS SUMMARY"
    echo "================="
    echo "Breach Indicators: $breach_indicators"
    echo "Suspicious Activities: $suspicious_activities"
    echo "Evidence Items Collected: $evidence_collected"
    echo ""
    echo "Evidence Location: $EVIDENCE_DIR"
} >> "$REPORT_FILE"

# Display summary
if [ "$breach_indicators" -gt 0 ]; then
    echo -e "${red}${bold}🚨 BREACH DETECTED: $breach_indicators indicators found!${reset}"
    echo -e "${red}   IMMEDIATE ACTION REQUIRED${reset}"
elif [ "$suspicious_activities" -gt 5 ]; then
    echo -e "${yellow}${bold}⚠️  HIGH SUSPICION: $suspicious_activities suspicious activities detected${reset}"
    echo -e "${yellow}   Investigation recommended${reset}"
elif [ "$suspicious_activities" -gt 0 ]; then
    echo -e "${cyan}${bold}ℹ️  MODERATE SUSPICION: $suspicious_activities activities flagged${reset}"
    echo -e "${cyan}   Review recommended${reset}"
else
    echo -e "${green}${bold}✓ CLEAN: No breach indicators or suspicious activity detected${reset}"
fi

echo ""
echo -e "${cyan}Full report: $REPORT_FILE${reset}"
echo -e "${cyan}Evidence directory: $EVIDENCE_DIR${reset}"
echo ""

# Offer to view report
if YN_prompt "View detailed forensics report?" Y; then
    less "$REPORT_FILE"
fi

echo ""
echo -e "${dim}Forensics analysis completed at: $(date)${reset}"
echo ""

# Update status
echo "forensics_breach_scan" >> "${CENTURY_ROOT}/status.txt"

exit 0
