#!/bin/bash
################################################################################
# Century Scripts - Auditd Hardening & Anti-Forensics Detection
# Enhanced for CyberPatriot with comprehensive logging bypass detection
# Covers: Log tampering, audit evasion, history manipulation, log forwarding
################################################################################

# auditd_hardening.sh - CIS Benchmark 4.1 - Configure System Accounting (auditd)
# Purpose: Configure auditd for comprehensive system auditing
# CIS Benchmarks: 4.1.1 through 4.1.17

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

AUDIT_FINDINGS=0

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

################################################################################
# FUNCTION: Log audit finding
################################################################################
log_audit_finding() {
    local severity="$1"
    local description="$2"
    local details="$3"
    
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] $description" >> "${LOGGING_DIR}/audit_security.txt"
    [ -n "$details" ] && echo "    $details" >> "${LOGGING_DIR}/audit_security.txt"
}

################################################################################
# SECURITY CHECK: Audit service status
################################################################################
check_audit_status() {
    echo -e "${red}${bold}[CRITICAL] Checking Audit Service Status${reset}"
    
    # Check if auditd is installed
    if ! command_exists auditd; then
        echo -e "${red}⚠ CRITICAL: auditd is NOT installed!${reset}"
        log_audit_finding "CRITICAL" "auditd not installed" ""
        ((AUDIT_FINDINGS++))
        return
    fi
    
    # Check if auditd is running
    if ! systemctl is-active --quiet auditd 2>/dev/null; then
        echo -e "${red}⚠ CRITICAL: auditd is NOT running!${reset}"
        log_audit_finding "CRITICAL" "auditd service not running" ""
        ((AUDIT_FINDINGS++))
    else
        echo -e "${green}✓ auditd is running${reset}"
    fi
    
    # Check if auditd is enabled
    if ! systemctl is-enabled --quiet auditd 2>/dev/null; then
        echo -e "${yellow}⚠ auditd is not enabled at boot${reset}"
        log_audit_finding "HIGH" "auditd not enabled at boot" ""
        ((AUDIT_FINDINGS++))
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Log file manipulation
################################################################################
check_log_tampering() {
    echo -e "${yellow}${bold}[HIGH] Checking for Log Tampering${reset}"
    
    # Check if key log files exist and have content
    local log_files="/var/log/auth.log /var/log/syslog /var/log/kern.log /var/log/secure"
    
    for log in $log_files; do
        if [ -f "$log" ]; then
            local size=$(stat -c %s "$log" 2>/dev/null)
            if [ "$size" -eq 0 ]; then
                echo -e "${red}⚠ $log is EMPTY (may have been cleared)!${reset}"
                log_audit_finding "HIGH" "Log file empty" "$log"
                ((AUDIT_FINDINGS++))
            fi
            
            # Check if log is a symlink (could be redirected to /dev/null)
            if [ -L "$log" ]; then
                local target=$(readlink "$log")
                echo -e "${red}⚠ $log is a symlink to: $target${reset}"
                if [ "$target" = "/dev/null" ]; then
                    log_audit_finding "CRITICAL" "Log symlinked to /dev/null" "$log"
                    ((AUDIT_FINDINGS++))
                fi
            fi
        fi
    done
    
    # Check /var/log permissions
    local varlog_perms=$(stat -c "%a" /var/log 2>/dev/null)
    if [ "$varlog_perms" != "755" ] && [ "$varlog_perms" != "750" ]; then
        echo -e "${yellow}⚠ /var/log has unusual permissions: $varlog_perms${reset}"
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: History file manipulation
################################################################################
check_history_manipulation() {
    echo -e "${yellow}${bold}[HIGH] Checking for History File Manipulation${reset}"
    
    # Check for HISTFILE manipulation in system-wide profiles
    local hist_disable=$(grep -rE "HISTFILE=/dev/null|HISTSIZE=0|HISTFILESIZE=0|unset HISTFILE|export HISTFILE=" /etc/profile /etc/profile.d/* /etc/bash.bashrc 2>/dev/null | grep -v "^#")
    
    if [ -n "$hist_disable" ]; then
        echo -e "${red}⚠ History file manipulation in system profiles:${reset}"
        echo "$hist_disable"
        log_audit_finding "HIGH" "System-wide history manipulation" "$hist_disable"
        ((AUDIT_FINDINGS++))
    fi
    
    # Check user-specific history manipulation
    for home in /home/* /root; do
        [ ! -d "$home" ] && continue
        
        for rc in "$home/.bashrc" "$home/.bash_profile" "$home/.profile"; do
            [ ! -f "$rc" ] && continue
            
            local hist_hack=$(grep -E "HISTFILE=/dev/null|HISTSIZE=0|HISTFILESIZE=0|unset HISTFILE" "$rc" 2>/dev/null | grep -v "^#")
            if [ -n "$hist_hack" ]; then
                echo -e "${yellow}⚠ History manipulation in $rc:${reset}"
                echo "$hist_hack"
            fi
        done
        
        # Check if .bash_history is symlink
        local hist="$home/.bash_history"
        if [ -L "$hist" ]; then
            echo -e "${red}⚠ $hist is symlink to: $(readlink "$hist")${reset}"
            ((AUDIT_FINDINGS++))
        fi
    done
    
    echo ""
}

################################################################################
# SECURITY CHECK: Rsyslog/syslog configuration
################################################################################
check_syslog_config() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Syslog Configuration${reset}"
    
    # Check if rsyslog is running
    if systemctl is-active --quiet rsyslog 2>/dev/null; then
        echo -e "${green}✓ rsyslog is running${reset}"
    elif systemctl is-active --quiet syslog-ng 2>/dev/null; then
        echo -e "${green}✓ syslog-ng is running${reset}"
    else
        echo -e "${red}⚠ No syslog daemon is running!${reset}"
        log_audit_finding "HIGH" "No syslog daemon running" ""
        ((AUDIT_FINDINGS++))
    fi
    
    # Check for remote logging (good security practice)
    if [ -f /etc/rsyslog.conf ]; then
        local remote_log=$(grep -E "^@@|^@" /etc/rsyslog.conf 2>/dev/null | grep -v "^#")
        if [ -n "$remote_log" ]; then
            echo -e "${cyan}Remote logging configured: $remote_log${reset}"
        else
            echo -e "${yellow}⚠ No remote logging configured${reset}"
        fi
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Logrotate manipulation
################################################################################
check_logrotate() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Logrotate Configuration${reset}"
    
    if [ -f /etc/logrotate.conf ]; then
        # Check for aggressive rotation that could hide evidence
        local rotate_count=$(grep -E "^rotate\s+[0-1]$" /etc/logrotate.conf 2>/dev/null)
        if [ -n "$rotate_count" ]; then
            echo -e "${yellow}⚠ Low log rotation count (logs deleted quickly)${reset}"
        fi
        
        # Check for shred or rm in logrotate configs
        local shred=$(grep -r "shred\|rm -f" /etc/logrotate.d/ 2>/dev/null)
        if [ -n "$shred" ]; then
            echo -e "${yellow}⚠ Logrotate configured to shred logs:${reset}"
            echo "$shred"
        fi
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Audit log integrity
################################################################################
check_audit_logs() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Audit Log Integrity${reset}"
    
    if [ -d /var/log/audit ]; then
        local audit_log="/var/log/audit/audit.log"
        
        if [ -f "$audit_log" ]; then
            local size=$(stat -c %s "$audit_log" 2>/dev/null)
            echo -e "${cyan}Audit log size: $size bytes${reset}"
            
            if [ "$size" -eq 0 ]; then
                echo -e "${red}⚠ Audit log is empty!${reset}"
                ((AUDIT_FINDINGS++))
            fi
        else
            echo -e "${yellow}⚠ Audit log not found${reset}"
        fi
        
        # Check audit log permissions
        local audit_perms=$(stat -c "%a" "$audit_log" 2>/dev/null)
        if [ "$audit_perms" != "600" ] && [ "$audit_perms" != "640" ]; then
            echo -e "${yellow}⚠ Audit log has unusual permissions: $audit_perms${reset}"
        fi
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Timestomp detection
################################################################################
check_timestomp() {
    echo -e "${red}${bold}[CRITICAL] Checking for Timestomp Evidence${reset}"
    
    # Look for files with birth time after modification time
    # This is a sign of timestamp manipulation
    
    # Check critical files for suspicious timestamps
    local critical_files="/etc/passwd /etc/shadow /etc/sudoers /etc/ssh/sshd_config"
    
    for file in $critical_files; do
        [ ! -f "$file" ] && continue
        
        local mtime=$(stat -c "%Y" "$file" 2>/dev/null)
        local ctime=$(stat -c "%Z" "$file" 2>/dev/null)
        
        # If ctime is newer than mtime, file metadata was changed after content
        if [ "$ctime" -gt "$mtime" ]; then
            echo -e "${yellow}⚠ $file: ctime > mtime (metadata changed after content)${reset}"
        fi
    done
    
    # Look for recently modified files in /etc that have old timestamps
    local suspicious_etc=$(find /etc -type f -mtime +365 -ctime -1 2>/dev/null | head -5)
    if [ -n "$suspicious_etc" ]; then
        echo -e "${red}⚠ Files with suspicious timestamps in /etc:${reset}"
        echo "$suspicious_etc"
        log_audit_finding "HIGH" "Possible timestomp" "$suspicious_etc"
        ((AUDIT_FINDINGS++))
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Log deletion detection
################################################################################
check_log_deletion() {
    echo -e "${red}${bold}[CRITICAL] Checking for Log Deletion Evidence${reset}"
    
    # Check if key log files exist
    local log_files="/var/log/auth.log /var/log/syslog /var/log/messages /var/log/secure"
    
    for log in $log_files; do
        if [ ! -f "$log" ] && [ -f "${log}.1" ]; then
            echo -e "${red}⚠ $log missing but rotated version exists!${reset}"
            log_audit_finding "CRITICAL" "Log file missing" "$log"
            ((AUDIT_FINDINGS++))
        fi
    done
    
    # Check for gaps in auth.log (missing entries)
    if [ -f /var/log/auth.log ]; then
        local first_entry=$(head -1 /var/log/auth.log 2>/dev/null | grep -oP "^\w+ \d+ \d+:\d+:\d+")
        local last_entry=$(tail -1 /var/log/auth.log 2>/dev/null | grep -oP "^\w+ \d+ \d+:\d+:\d+")
        echo -e "${cyan}auth.log range: $first_entry - $last_entry${reset}"
    fi
    
    # Check wtmp/btmp for deletion
    if [ ! -f /var/log/wtmp ]; then
        echo -e "${red}⚠ wtmp missing (login history deleted)!${reset}"
        ((AUDIT_FINDINGS++))
    else
        local wtmp_size=$(stat -c %s /var/log/wtmp 2>/dev/null)
        if [ "$wtmp_size" -eq 0 ]; then
            echo -e "${red}⚠ wtmp is empty (login history cleared)!${reset}"
            ((AUDIT_FINDINGS++))
        fi
    fi
    
    if [ ! -f /var/log/btmp ]; then
        echo -e "${red}⚠ btmp missing (failed login history deleted)!${reset}"
        ((AUDIT_FINDINGS++))
    fi
    
    # Check lastlog
    if [ -f /var/log/lastlog ]; then
        local lastlog_size=$(stat -c %s /var/log/lastlog 2>/dev/null)
        if [ "$lastlog_size" -eq 0 ]; then
            echo -e "${red}⚠ lastlog is empty!${reset}"
            ((AUDIT_FINDINGS++))
        fi
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Audit daemon bypass
################################################################################
check_audit_bypass() {
    echo -e "${yellow}${bold}[HIGH] Checking for Audit Bypass Techniques${reset}"
    
    # Check if auditd rules can be modified
    local audit_rules="/etc/audit/rules.d/"
    if [ -d "$audit_rules" ]; then
        local perms=$(stat -c "%a" "$audit_rules" 2>/dev/null)
        if [ "$perms" != "750" ] && [ "$perms" != "700" ]; then
            echo -e "${yellow}⚠ Audit rules directory has permissive access: $perms${reset}"
        fi
    fi
    
    # Check if audit rules include -e 2 (immutable)
    if [ -d /etc/audit/rules.d ]; then
        local immutable=$(grep -r "^-e 2" /etc/audit/rules.d/ 2>/dev/null)
        if [ -z "$immutable" ]; then
            echo -e "${yellow}⚠ Audit rules are not immutable (can be modified at runtime)${reset}"
        else
            echo -e "${green}✓ Audit rules configured as immutable${reset}"
        fi
    fi
    
    # Check for exclude rules that might hide activity
    local excludes=$(auditctl -l 2>/dev/null | grep "^-a.*exclude\|^-a.*never")
    if [ -n "$excludes" ]; then
        echo -e "${yellow}⚠ Audit exclude rules configured:${reset}"
        echo "$excludes"
    fi
    
    # Check if auditd is configured to halt on failure
    if [ -f /etc/audit/auditd.conf ]; then
        local space_left=$(grep "^space_left_action" /etc/audit/auditd.conf | head -1)
        local admin_space=$(grep "^admin_space_left_action" /etc/audit/auditd.conf | head -1)
        echo -e "${cyan}Audit space actions: $space_left, $admin_space${reset}"
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Journal manipulation
################################################################################
check_journal_manipulation() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Systemd Journal${reset}"
    
    if command -v journalctl &>/dev/null; then
        # Check journal storage
        local journal_storage=$(journalctl --disk-usage 2>/dev/null)
        echo -e "${cyan}Journal disk usage: $journal_storage${reset}"
        
        # Check for gaps in journal
        local oldest=$(journalctl --quiet --output=short-iso | head -1 | awk '{print $1}')
        local newest=$(journalctl --quiet --output=short-iso | tail -1 | awk '{print $1}')
        echo -e "${cyan}Journal range: $oldest - $newest${reset}"
        
        # Check journal configuration
        if [ -f /etc/systemd/journald.conf ]; then
            local storage=$(grep "^Storage=" /etc/systemd/journald.conf 2>/dev/null)
            local compress=$(grep "^Compress=" /etc/systemd/journald.conf 2>/dev/null)
            
            if [ -n "$storage" ]; then
                echo -e "${cyan}Journal storage: $storage${reset}"
                if echo "$storage" | grep -qi "none"; then
                    echo -e "${red}⚠ Journal storage disabled!${reset}"
                    ((AUDIT_FINDINGS++))
                fi
            fi
        fi
    fi
    echo ""
}

################################################################################
# SECURITY CHECK: Log forwarding configuration
################################################################################
check_log_forwarding() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Log Forwarding${reset}"
    
    # Check rsyslog remote logging
    if [ -f /etc/rsyslog.conf ]; then
        local remote=$(grep -E "^@@|^@[^@]" /etc/rsyslog.conf 2>/dev/null | head -5)
        if [ -n "$remote" ]; then
            echo -e "${green}✓ Remote logging configured:${reset}"
            echo "$remote"
        else
            echo -e "${yellow}⚠ No remote logging configured${reset}"
            echo -e "${cyan}  Consider forwarding logs to a central server${reset}"
        fi
    fi
    
    # Check for log suppression in rsyslog
    local suppression=$(grep -rn "stop\|~" /etc/rsyslog.d/ /etc/rsyslog.conf 2>/dev/null | grep -v "^#")
    if [ -n "$suppression" ]; then
        echo -e "${yellow}⚠ Log suppression rules found:${reset}"
        echo "$suppression"
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Login records integrity
################################################################################
check_login_records() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Login Records${reset}"
    
    # Check last/lastb output
    if command -v last &>/dev/null; then
        local login_count=$(last -n 100 2>/dev/null | grep -v "^$\|wtmp begins" | wc -l)
        echo -e "${cyan}Recent login records: $login_count${reset}"
        
        # Check for 'crash' entries (possible log tampering indicator)
        local crashes=$(last 2>/dev/null | grep -i "crash\|shutdown.*crash")
        if [ -n "$crashes" ]; then
            echo -e "${yellow}⚠ System crash entries (may indicate log manipulation):${reset}"
            echo "$crashes" | head -5
        fi
    fi
    
    # Check faillog
    if command -v faillog &>/dev/null; then
        local failed=$(faillog -a 2>/dev/null | grep -v "^$\|Never logged")
        if [ -n "$failed" ]; then
            echo -e "${cyan}Failed login records:${reset}"
            echo "$failed" | head -10
        fi
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Bash history per user
################################################################################
check_bash_history_per_user() {
    echo -e "${cyan}${bold}[MEDIUM] Checking User Bash History${reset}"
    
    for home in /home/* /root; do
        [ ! -d "$home" ] && continue
        local user=$(basename "$home")
        local hist="$home/.bash_history"
        
        if [ -f "$hist" ]; then
            local lines=$(wc -l < "$hist" 2>/dev/null)
            local size=$(stat -c %s "$hist" 2>/dev/null)
            echo -e "${cyan}  $user: $lines lines, $size bytes${reset}"
            
            # Check if history is suspiciously empty
            if [ "$lines" -lt 10 ] && [ "$(id -u "$user" 2>/dev/null)" -ge 1000 ]; then
                echo -e "${yellow}    ⚠ Suspiciously short history${reset}"
            fi
            
            # Check for evidence of history clearing
            local clear_cmds=$(grep -c "history -c\|rm.*\.bash_history" "$hist" 2>/dev/null || echo 0)
            if [ "$clear_cmds" -gt 0 ]; then
                echo -e "${yellow}    ⚠ History clearing commands found: $clear_cmds${reset}"
            fi
        elif [ -L "$hist" ]; then
            local target=$(readlink "$hist")
            echo -e "${red}  $user: symlink to $target${reset}"
            ((AUDIT_FINDINGS++))
        else
            # Check if user has logged in recently
            local last_login=$(last -n1 "$user" 2>/dev/null | head -1)
            if [ -n "$last_login" ] && ! echo "$last_login" | grep -q "Never"; then
                echo -e "${yellow}  $user: no history file but has logins${reset}"
            fi
        fi
    done
    echo ""
}

################################################################################
# Run all audit security checks
################################################################################

# Check if running as root
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Logging & Audit Security Audit${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Original checks
check_audit_status
check_log_tampering
check_history_manipulation
check_syslog_config
check_logrotate
check_audit_logs

# Enhanced checks
check_timestomp
check_log_deletion
check_audit_bypass
check_journal_manipulation
check_log_forwarding
check_login_records
check_bash_history_per_user

################################################################################
# PHASE II ADVERSARIAL: Subtle Log Neutering (Not Deletion)
# Why setters use it: Doesn't delete logs, just makes them useless
# Why teams miss it: Logs exist, so assume they're intact
################################################################################
check_log_neutering() {
    echo -e "${red}${bold}[CRITICAL] Checking for Log Neutering Attacks${reset}"
    
    # Check if rsyslog is filtering out security events
    if [ -f /etc/rsyslog.conf ]; then
        # Look for discarding auth/security messages
        local discard=$(grep -E "^\*\.\*.*~|auth.*~|authpriv.*~|:msg.*discard" /etc/rsyslog.conf /etc/rsyslog.d/*.conf 2>/dev/null | grep -v "^#")
        if [ -n "$discard" ]; then
            echo -e "${red}⚠ rsyslog configured to discard messages:${reset}"
            echo "$discard" | sed 's/^/    /'
            log_audit_finding "CRITICAL" "rsyslog discarding messages" "$discard"
            ((AUDIT_FINDINGS++))
        fi
        
        # Check for suspiciously narrow facility filters
        local narrow=$(grep -E "^\*\.=emerg|auth\.=crit" /etc/rsyslog.conf /etc/rsyslog.d/*.conf 2>/dev/null | grep -v "^#")
        if [ -n "$narrow" ]; then
            echo -e "${yellow}⚠ rsyslog only logging highest severity:${reset}"
            echo "$narrow" | sed 's/^/    /'
        fi
    fi
    
    # Check if auditd is configured with tiny buffers (overflow = lost events)
    if [ -f /etc/audit/auditd.conf ]; then
        local num_logs=$(grep "^num_logs" /etc/audit/auditd.conf 2>/dev/null | awk '{print $3}')
        local max_log_file=$(grep "^max_log_file\s*=" /etc/audit/auditd.conf 2>/dev/null | awk '{print $3}')
        
        if [ -n "$num_logs" ] && [ "$num_logs" -lt 2 ]; then
            echo -e "${yellow}⚠ Audit configured with only $num_logs log file(s)${reset}"
        fi
        
        if [ -n "$max_log_file" ] && [ "$max_log_file" -lt 6 ]; then
            echo -e "${yellow}⚠ Audit max log file size very small: ${max_log_file}MB${reset}"
        fi
        
        # Check overflow action
        local overflow=$(grep "^space_left_action\|^admin_space_left_action" /etc/audit/auditd.conf 2>/dev/null)
        if echo "$overflow" | grep -qi "ignore"; then
            echo -e "${red}⚠ Audit configured to ignore space issues (events lost):${reset}"
            echo "$overflow" | sed 's/^/    /'
            ((AUDIT_FINDINGS++))
        fi
    fi
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: Audit Rule Ordering Tricks
# Why setters use it: First matching rule wins, hide excludes before includes
# Why teams miss it: Don't understand audit rule processing order
################################################################################
check_audit_rule_ordering() {
    echo -e "${yellow}${bold}[HIGH] Checking Audit Rule Ordering${reset}"
    
    if [ -d /etc/audit/rules.d ]; then
        # Get all rule files in order
        local rule_files=$(ls /etc/audit/rules.d/*.rules 2>/dev/null | sort)
        
        for rules_file in $rule_files; do
            [ ! -f "$rules_file" ] && continue
            
            # Check if exclude rules come before watch rules
            local first_exclude=$(grep -n "^-a.*exclude\|^-a.*never" "$rules_file" 2>/dev/null | head -1 | cut -d: -f1)
            local first_watch=$(grep -n "^-w\|^-a.*always" "$rules_file" 2>/dev/null | head -1 | cut -d: -f1)
            
            if [ -n "$first_exclude" ] && [ -n "$first_watch" ]; then
                if [ "$first_exclude" -lt "$first_watch" ]; then
                    echo -e "${yellow}⚠ $(basename "$rules_file"): exclude rules come before watch rules${reset}"
                    echo -e "    (Excludes at line $first_exclude, watches at line $first_watch)"
                    echo -e "${cyan}    First exclude may hide later watches${reset}"
                fi
            fi
        done
        
        # Check for rules that effectively disable auditing
        local disable_all=$(grep -rE "^-a (exit|always),never -S all" /etc/audit/rules.d/ 2>/dev/null | grep -v "^#")
        if [ -n "$disable_all" ]; then
            echo -e "${red}⚠ Rule disables all syscall auditing:${reset}"
            echo "$disable_all" | sed 's/^/    /'
            ((AUDIT_FINDINGS++))
        fi
    fi
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: Journal Forward to Null/Void
# Why setters use it: Journal appears configured but sends to nowhere
# Why teams miss it: Forwarding looks like proper log management
################################################################################
check_journal_forwarding_void() {
    echo -e "${yellow}${bold}[HIGH] Checking Journal Forwarding Configuration${reset}"
    
    if [ -f /etc/systemd/journald.conf ]; then
        # Check ForwardToSyslog
        local forward=$(grep -E "^ForwardTo" /etc/systemd/journald.conf 2>/dev/null)
        if [ -n "$forward" ]; then
            echo -e "${cyan}Journal forwarding:${reset}"
            echo "$forward" | sed 's/^/    /'
            
            # If forwarding to syslog but syslog doesn't exist
            if echo "$forward" | grep -qi "ForwardToSyslog=yes"; then
                if ! systemctl is-active rsyslog &>/dev/null && ! systemctl is-active syslog-ng &>/dev/null; then
                    echo -e "${red}⚠ Forwarding to syslog but no syslog daemon running!${reset}"
                    ((AUDIT_FINDINGS++))
                fi
            fi
        fi
        
        # Check if storage is volatile only
        local storage=$(grep "^Storage=" /etc/systemd/journald.conf 2>/dev/null)
        if echo "$storage" | grep -qi "volatile"; then
            echo -e "${yellow}⚠ Journal uses volatile storage (lost on reboot)${reset}"
        fi
    fi
    
    # Check for journal output plugins that go to /dev/null
    if [ -d /etc/systemd/system/systemd-journald.service.d ]; then
        for override in /etc/systemd/system/systemd-journald.service.d/*.conf; do
            [ ! -f "$override" ] && continue
            if grep -qE "StandardOutput=/dev/null|StandardError=/dev/null" "$override" 2>/dev/null; then
                echo -e "${red}⚠ journald output redirected to /dev/null:${reset}"
                echo "    $(basename "$override")"
                ((AUDIT_FINDINGS++))
            fi
        done
    fi
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: Covert Log Channels
# Why setters use it: Exfiltrate logs or inject false events
# Why teams miss it: Remote logging seems like proper enterprise setup
################################################################################
check_covert_log_channels() {
    echo -e "${yellow}${bold}[HIGH] Checking for Covert Log Channels${reset}"
    
    # Check rsyslog for remote targets
    if [ -d /etc/rsyslog.d ] || [ -f /etc/rsyslog.conf ]; then
        local remote=$(grep -rE "^[^#]*@@?[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+|^[^#]*@@?[a-zA-Z]" /etc/rsyslog.conf /etc/rsyslog.d/*.conf 2>/dev/null | grep -v "^#")
        if [ -n "$remote" ]; then
            echo -e "${yellow}⚠ rsyslog remote targets (verify authorized):${reset}"
            echo "$remote" | sed 's/^/    /'
        fi
    fi
    
    # Check for log exfiltration via named pipes
    for log_dir in /var/log /var/log/audit; do
        [ ! -d "$log_dir" ] && continue
        local named_pipes=$(find "$log_dir" -maxdepth 2 -type p 2>/dev/null)
        if [ -n "$named_pipes" ]; then
            echo -e "${red}⚠ Named pipes in $log_dir (possible exfiltration):${reset}"
            echo "$named_pipes" | sed 's/^/    /'
            ((AUDIT_FINDINGS++))
        fi
    done
    
    # Check for unusual log file ownership
    local unusual_owner=$(find /var/log -maxdepth 1 -type f -not -user root -not -user syslog 2>/dev/null | head -5)
    if [ -n "$unusual_owner" ]; then
        echo -e "${yellow}⚠ Log files with unusual ownership:${reset}"
        echo "$unusual_owner" | while read -r f; do
            echo "    $(ls -l "$f" | awk '{print $3, $4, $NF}')"
        done
    fi
    echo ""
}

# Run PHASE II adversarial checks
check_log_neutering
check_audit_rule_ordering
check_journal_forwarding_void
check_covert_log_channels

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Logging Security Findings: $AUDIT_FINDINGS${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

if [ "$AUDIT_FINDINGS" -gt 0 ]; then
    echo -e "${red}⚠ Found $AUDIT_FINDINGS logging/audit security issues${reset}"
fi

echo ""
echo -e "${cyan}${bold}=== AUDITD HARDENING ===${reset}"
echo ""

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        AUDITD HARDENING - CIS BENCHMARK 4.1${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Logging setup
LOG_FILE="${SCRIPT_DIR}/logging/auditd_hardening_$(date +%Y%m%d_%H%M%S).log"
mkdir -p "${SCRIPT_DIR}/logging"

log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log_message "Starting auditd hardening process..."

# Function to check if auditd is installed
check_auditd_installed() {
    if ! command_exists auditd; then
        log_message "${YELLOW}auditd is not installed. Installing...${RESET}"
        apt update
        apt install -y auditd audispd-plugins
        log_message "${GREEN}auditd installed successfully.${RESET}"
    else
        log_message "${GREEN}auditd is already installed.${RESET}"
    fi
}

# Function to enable and start auditd
enable_auditd() {
    log_message "Enabling and starting auditd service..."
    systemctl --now enable auditd 2>&1 | tee -a "$LOG_FILE"
    systemctl start auditd 2>&1 | tee -a "$LOG_FILE"
    log_message "${GREEN}auditd service enabled and started.${RESET}"
}

# Function to backup audit rules
backup_audit_rules() {
    if [ -f /etc/audit/rules.d/audit.rules ]; then
        backup_file "/etc/audit/rules.d/audit.rules" "Before auditd hardening"
    fi
    if [ -f /etc/audit/auditd.conf ]; then
        backup_file "/etc/audit/auditd.conf" "Before auditd configuration"
    fi
}

# Function to configure auditd.conf - CIS 4.1.2
configure_auditd_conf() {
    log_message "Configuring auditd.conf..."
    
    AUDITD_CONF="/etc/audit/auditd.conf"
    
    # CIS 4.1.2.1 - Ensure audit log storage size is configured
    sed -i 's/^max_log_file =.*/max_log_file = 100/' "$AUDITD_CONF"
    
    # CIS 4.1.2.2 - Ensure audit logs are not automatically deleted
    sed -i 's/^max_log_file_action =.*/max_log_file_action = keep_logs/' "$AUDITD_CONF"
    
    # CIS 4.1.2.3 - Ensure system is disabled when audit logs are full
    sed -i 's/^space_left_action =.*/space_left_action = email/' "$AUDITD_CONF"
    sed -i 's/^action_mail_acct =.*/action_mail_acct = root/' "$AUDITD_CONF"
    sed -i 's/^admin_space_left_action =.*/admin_space_left_action = halt/' "$AUDITD_CONF"
    
    log_message "${GREEN}auditd.conf configured successfully.${RESET}"
}

# Function to add CIS benchmark audit rules
add_audit_rules() {
    log_message "Adding CIS benchmark audit rules..."
    
    RULES_FILE="/etc/audit/rules.d/cis-hardening.rules"
    
    cat > "$RULES_FILE" << 'EOF'
# CIS Ubuntu Linux 22.04 LTS Benchmark v1.0.0
# System Audit Rules

# Remove any existing rules
-D

# Buffer Size - increase to handle the load
-b 8192

# Failure Mode - 2 = panic (system becomes unusable if audit fails)
-f 2

# CIS 4.1.3 - Ensure changes to system administration scope (sudoers) is collected
-w /etc/sudoers -p wa -k scope
-w /etc/sudoers.d/ -p wa -k scope

# CIS 4.1.4 - Ensure login and logout events are collected
-w /var/log/faillog -p wa -k logins
-w /var/log/lastlog -p wa -k logins
-w /var/log/tallylog -p wa -k logins

# CIS 4.1.5 - Ensure session initiation information is collected
-w /var/run/utmp -p wa -k session
-w /var/log/wtmp -p wa -k session
-w /var/log/btmp -p wa -k session

# CIS 4.1.6 - Ensure events that modify date and time information are collected
-a always,exit -F arch=b64 -S adjtimex -S settimeofday -k time-change
-a always,exit -F arch=b32 -S adjtimex -S settimeofday -S stime -k time-change
-a always,exit -F arch=b64 -S clock_settime -k time-change
-a always,exit -F arch=b32 -S clock_settime -k time-change
-w /etc/localtime -p wa -k time-change

# CIS 4.1.7 - Ensure events that modify user/group information are collected
-w /etc/group -p wa -k identity
-w /etc/passwd -p wa -k identity
-w /etc/gshadow -p wa -k identity
-w /etc/shadow -p wa -k identity
-w /etc/security/opasswd -p wa -k identity

# CIS 4.1.8 - Ensure events that modify the system's network environment are collected
-a always,exit -F arch=b64 -S sethostname -S setdomainname -k system-locale
-a always,exit -F arch=b32 -S sethostname -S setdomainname -k system-locale
-w /etc/issue -p wa -k system-locale
-w /etc/issue.net -p wa -k system-locale
-w /etc/hosts -p wa -k system-locale
-w /etc/network -p wa -k system-locale
-w /etc/netplan/ -p wa -k system-locale

# CIS 4.1.9 - Ensure events that modify the system's Mandatory Access Controls are collected
-w /etc/apparmor/ -p wa -k MAC-policy
-w /etc/apparmor.d/ -p wa -k MAC-policy

# CIS 4.1.10 - Ensure discretionary access control permission modification events are collected
-a always,exit -F arch=b64 -S chmod -S fchmod -S fchmodat -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S chmod -S fchmod -S fchmodat -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b64 -S chown -S fchown -S fchownat -S lchown -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S chown -S fchown -S fchownat -S lchown -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b64 -S setxattr -S lsetxattr -S fsetxattr -S removexattr -S lremovexattr -S fremovexattr -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S setxattr -S lsetxattr -S fsetxattr -S removexattr -S lremovexattr -S fremovexattr -F auid>=1000 -F auid!=4294967295 -k perm_mod

# CIS 4.1.11 - Ensure unsuccessful unauthorized file access attempts are collected
-a always,exit -F arch=b64 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EACCES -F auid>=1000 -F auid!=4294967295 -k access
-a always,exit -F arch=b32 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EACCES -F auid>=1000 -F auid!=4294967295 -k access
-a always,exit -F arch=b64 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EPERM -F auid>=1000 -F auid!=4294967295 -k access
-a always,exit -F arch=b32 -S creat -S open -S openat -S truncate -S ftruncate -F exit=-EPERM -F auid>=1000 -F auid!=4294967295 -k access

# CIS 4.1.12 - Ensure use of privileged commands is collected
# This is dynamically generated - finding all SUID/SGID files
EOF

    # Find and add SUID/SGID binaries
    log_message "Adding SUID/SGID binaries to audit rules..."
    find / -xdev \( -perm -4000 -o -perm -2000 \) -type f 2>/dev/null | while read -r file; do
        echo "-a always,exit -F path=$file -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged" >> "$RULES_FILE"
    done

    cat >> "$RULES_FILE" << 'EOF'

# CIS 4.1.13 - Ensure successful file system mounts are collected
-a always,exit -F arch=b64 -S mount -F auid>=1000 -F auid!=4294967295 -k mounts
-a always,exit -F arch=b32 -S mount -F auid>=1000 -F auid!=4294967295 -k mounts

# CIS 4.1.14 - Ensure file deletion events by users are collected
-a always,exit -F arch=b64 -S unlink -S unlinkat -S rename -S renameat -F auid>=1000 -F auid!=4294967295 -k delete
-a always,exit -F arch=b32 -S unlink -S unlinkat -S rename -S renameat -F auid>=1000 -F auid!=4294967295 -k delete

# CIS 4.1.15 - Ensure kernel module loading and unloading is collected
-w /sbin/insmod -p x -k modules
-w /sbin/rmmod -p x -k modules
-w /sbin/modprobe -p x -k modules
-a always,exit -F arch=b64 -S init_module -S delete_module -k modules

# CIS 4.1.16 - Ensure system administrator actions (sudolog) are collected
-w /var/log/sudo.log -p wa -k actions

# CIS 4.1.17 - Make the audit configuration immutable
# This should be the last rule
-e 2
EOF

    log_message "${GREEN}Audit rules added successfully to $RULES_FILE${RESET}"
}

# Function to load audit rules
load_audit_rules() {
    log_message "Loading audit rules..."
    augenrules --load 2>&1 | tee -a "$LOG_FILE"
    
    if [ $? -eq 0 ]; then
        log_message "${GREEN}Audit rules loaded successfully.${RESET}"
    else
        log_message "${RED}Failed to load audit rules.${RESET}"
        return 1
    fi
}

# Function to verify audit rules
verify_audit_rules() {
    log_message "Verifying audit rules..."
    auditctl -l | tee -a "$LOG_FILE"
    
    log_message "${YELLOW}Note: The system will need to be rebooted for the immutable flag to take full effect.${RESET}"
}

# Function to display audit summary
display_summary() {
    log_message ""
    log_message "========================================"
    log_message "AUDITD HARDENING SUMMARY"
    log_message "========================================"
    log_message "✓ auditd installed and enabled"
    log_message "✓ auditd.conf configured (CIS 4.1.2)"
    log_message "✓ Audit rules added (CIS 4.1.3-4.1.17)"
    log_message "✓ Configuration backed up"
    log_message ""
    log_message "Configuration made immutable with -e 2 flag"
    log_message "To modify audit rules after reboot, you must:"
    log_message "  1. Remove -e 2 from rules file"
    log_message "  2. Reboot the system"
    log_message "  3. Make changes"
    log_message "  4. Re-add -e 2 flag"
    log_message ""
    log_message "Log file: $LOG_FILE"
    log_message "========================================"
}

# Main execution
main() {
    check_auditd_installed
    backup_audit_rules
    enable_auditd
    configure_auditd_conf
    add_audit_rules
    load_audit_rules
    verify_audit_rules
    display_summary
    
    log_message "${GREEN}Auditd hardening completed successfully!${RESET}"
    
    if YN_prompt "Restart auditd service now?" y; then
        systemctl restart auditd
        log_message "${GREEN}auditd service restarted.${RESET}"
    fi
}

# Run main function
main
