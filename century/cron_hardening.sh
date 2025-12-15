#!/bin/bash
################################################################################
# Century Scripts - Comprehensive Cron, at, and Systemd Timer Hardening
# Enhanced for CyberPatriot with full scheduled task persistence detection
# Covers: Cron backdoors, user crontabs, at jobs, systemd timers, anacron
################################################################################

source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
yellow="\e[93m"
cyan="\e[96m"
white="\e[37m"
reset="\e[0m"
bold="\e[1m"

CRON_FINDINGS=0

# Define suspicious patterns for backdoor detection
SUSPICIOUS_PATTERNS="nc |ncat |netcat |/dev/tcp|/dev/udp|curl.*\||wget.*\||python.*-c|perl.*-e|ruby.*-e|bash.*-i|mkfifo|mknod.*p|socat|telnet.*\||base64.*-d|openssl.*s_client"

################################################################################
# FUNCTION: Log cron finding
################################################################################
log_cron_finding() {
    local severity="$1"
    local description="$2"
    local location="$3"
    
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] $description" >> "${LOGGING_DIR}/cron_audit.txt"
    [ -n "$location" ] && echo "    Location: $location" >> "${LOGGING_DIR}/cron_audit.txt"
}

################################################################################
# BACKDOOR CHECK: Malicious patterns in cron entries
################################################################################
check_cron_backdoors() {
    echo -e "${red}${bold}[CRITICAL] Checking for Malicious Cron Entries${reset}"
    
    # Suspicious patterns that indicate backdoors
    local suspicious_patterns="nc |ncat |netcat |/dev/tcp|/dev/udp|curl.*\||wget.*\||python.*-c|perl.*-e|ruby.*-e|bash.*-i|mkfifo|mknod.*p|socat|telnet.*\||base64.*-d|openssl.*s_client"
    
    # Check all cron locations
    local cron_locations="/etc/crontab /etc/cron.d/* /var/spool/cron/crontabs/* /etc/cron.hourly/* /etc/cron.daily/* /etc/cron.weekly/* /etc/cron.monthly/* /etc/anacrontab"
    
    for loc in $cron_locations; do
        for file in $loc; do
            [ ! -f "$file" ] && continue
            
            # Check for suspicious patterns
            local found=$(grep -EnH "$suspicious_patterns" "$file" 2>/dev/null | grep -v "^#")
            if [ -n "$found" ]; then
                echo -e "${red}⚠ CRITICAL: Suspicious entry in $file:${reset}"
                echo "$found" | while read -r line; do
                    echo -e "${red}    $line${reset}"
                done
                log_cron_finding "CRITICAL" "Malicious cron entry detected" "$file"
                ((CRON_FINDINGS++))
            fi
            
            # Check for hidden or obfuscated commands
            local hidden=$(grep -En "\\\$\(|eval|\`" "$file" 2>/dev/null | grep -v "^#")
            if [ -n "$hidden" ]; then
                echo -e "${yellow}⚠ Potentially obfuscated command in $file:${reset}"
                echo "$hidden"
                log_cron_finding "HIGH" "Obfuscated cron command" "$file"
            fi
        done
    done
    
    echo -e "${green}✓ Cron backdoor scan complete${reset}"
    echo ""
}

################################################################################
# BACKDOOR CHECK: User crontabs
################################################################################
check_user_crontabs() {
    echo -e "${yellow}${bold}[HIGH] Checking All User Crontabs${reset}"
    
    local crontab_dir="/var/spool/cron/crontabs"
    
    if [ -d "$crontab_dir" ]; then
        local users=$(ls "$crontab_dir" 2>/dev/null)
        
        if [ -n "$users" ]; then
            echo -e "${cyan}Users with crontabs:${reset}"
            for user in $users; do
                local crontab_file="$crontab_dir/$user"
                local entry_count=$(grep -c "^[^#]" "$crontab_file" 2>/dev/null || echo 0)
                
                echo -e "${yellow}  • $user ($entry_count entries):${reset}"
                
                # Show crontab contents
                cat "$crontab_file" 2>/dev/null | grep -v "^#" | grep -v "^$" | while read -r line; do
                    echo -e "      $line"
                done
                
                # Check if this user should have a crontab
                local uid=$(id -u "$user" 2>/dev/null)
                if [ -n "$uid" ] && [ "$uid" -ge 1000 ] && [ "$user" != "root" ]; then
                    echo -e "${yellow}      ⚠ Regular user with crontab - verify if authorized${reset}"
                    log_cron_finding "MEDIUM" "Regular user has crontab" "$user"
                fi
            done
        else
            echo -e "${green}✓ No user crontabs found${reset}"
        fi
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: at jobs
################################################################################
check_at_jobs() {
    echo -e "${yellow}${bold}[HIGH] Checking at/batch Jobs${reset}"
    
    # Check if at is installed
    if ! command -v atq &>/dev/null; then
        echo -e "${dim}at command not installed${reset}"
        echo ""
        return
    fi
    
    # List pending at jobs
    local at_jobs=$(atq 2>/dev/null)
    
    if [ -n "$at_jobs" ]; then
        echo -e "${yellow}⚠ Pending at jobs found:${reset}"
        echo "$at_jobs" | while read -r line; do
            local job_id=$(echo "$line" | awk '{print $1}')
            echo -e "  Job $job_id:"
            at -c "$job_id" 2>/dev/null | tail -5
            echo ""
        done
        log_cron_finding "MEDIUM" "at jobs pending" "$(atq)"
        ((CRON_FINDINGS++))
    else
        echo -e "${green}✓ No pending at jobs${reset}"
    fi
    
    # Check /var/spool/at directory
    if [ -d /var/spool/at ] || [ -d /var/spool/atjobs ]; then
        local at_dir="/var/spool/at"
        [ -d /var/spool/atjobs ] && at_dir="/var/spool/atjobs"
        
        local at_files=$(ls "$at_dir" 2>/dev/null | grep -v "^\.") 
        if [ -n "$at_files" ]; then
            echo -e "${cyan}at spool directory contents:${reset}"
            ls -la "$at_dir" 2>/dev/null
        fi
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: Systemd timers
################################################################################
check_systemd_timers() {
    echo -e "${yellow}${bold}[HIGH] Checking Systemd Timers${reset}"
    
    # List all timers
    local timers=$(systemctl list-timers --all 2>/dev/null | grep -v "^$\|NEXT\|timers listed")
    
    if [ -n "$timers" ]; then
        echo -e "${cyan}Active systemd timers:${reset}"
        systemctl list-timers --all 2>/dev/null | head -20
        echo ""
        
        # Check for custom/unusual timers
        echo -e "${cyan}Checking for custom timers...${reset}"
        for timer in /etc/systemd/system/*.timer /etc/systemd/user/*.timer /home/*/.config/systemd/user/*.timer; do
            [ ! -f "$timer" ] && continue
            
            echo -e "${yellow}⚠ Custom timer found: $timer${reset}"
            
            # Get associated service
            local service=$(grep -i "^Unit=" "$timer" 2>/dev/null | cut -d= -f2)
            [ -z "$service" ] && service=$(basename "$timer" .timer).service
            
            echo -e "    Associated service: $service"
            
            # Check what the service does
            local execstart=$(grep -i "^ExecStart=" "/etc/systemd/system/$service" 2>/dev/null | cut -d= -f2)
            if [ -n "$execstart" ]; then
                echo -e "    ExecStart: $execstart"
                
                # Flag suspicious commands
                if echo "$execstart" | grep -qiE "nc |ncat|curl.*\||wget.*\||python|perl|bash.*-"; then
                    echo -e "${red}    ⚠ SUSPICIOUS COMMAND!${reset}"
                    log_cron_finding "HIGH" "Suspicious systemd timer" "$timer"
                    ((CRON_FINDINGS++))
                fi
            fi
        done
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: Systemd service drop-ins
################################################################################
check_systemd_dropins() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Systemd Service Drop-ins${reset}"
    
    # Look for drop-in overrides
    local dropins=$(find /etc/systemd/system -name "*.conf" -path "*.d/*" 2>/dev/null)
    
    if [ -n "$dropins" ]; then
        echo -e "${yellow}⚠ Found systemd drop-in configurations:${reset}"
        echo "$dropins" | while read -r dropin; do
            echo -e "  • $dropin"
            
            # Check for ExecStart/ExecStartPre/ExecStartPost modifications
            local exec_mods=$(grep -i "^Exec" "$dropin" 2>/dev/null)
            if [ -n "$exec_mods" ]; then
                echo -e "${yellow}    Execution modifications:${reset}"
                echo "$exec_mods" | while read -r line; do
                    echo -e "      $line"
                done
                log_cron_finding "MEDIUM" "Systemd drop-in modifies execution" "$dropin"
            fi
        done
    else
        echo -e "${green}✓ No drop-in configurations found${reset}"
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: Systemd generators
################################################################################
check_systemd_generators() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Systemd Generators${reset}"
    
    local gen_dirs="/etc/systemd/system-generators /etc/systemd/user-generators /usr/local/lib/systemd/system-generators"
    
    for dir in $gen_dirs; do
        [ ! -d "$dir" ] && continue
        
        local gens=$(ls "$dir" 2>/dev/null)
        if [ -n "$gens" ]; then
            echo -e "${yellow}⚠ Found custom generators in $dir:${reset}"
            for gen in $gens; do
                echo -e "  • $gen"
                log_cron_finding "MEDIUM" "Custom systemd generator" "$dir/$gen"
            done
        fi
    done
    
    echo -e "${green}✓ Generator check complete${reset}"
    echo ""
}

################################################################################
# BACKDOOR CHECK: Anacron
################################################################################
check_anacron() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Anacron Configuration${reset}"
    
    if [ -f /etc/anacrontab ]; then
        echo -e "${cyan}Anacron jobs:${reset}"
        cat /etc/anacrontab | grep -v "^#" | grep -v "^$"
        
        # Check for unusual entries
        local unusual=$(grep -vE "^(SHELL|PATH|HOME|LOGNAME|[0-9])" /etc/anacrontab 2>/dev/null | grep -v "^#" | grep -v "^$")
        if [ -n "$unusual" ]; then
            echo -e "${yellow}⚠ Unusual anacron entries:${reset}"
            echo "$unusual"
        fi
    else
        echo -e "${dim}Anacron not configured${reset}"
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: Cron scripts in /etc/cron.* directories
################################################################################
check_cron_directory_scripts() {
    echo -e "${yellow}${bold}[HIGH] Checking Cron Directory Scripts${reset}"
    
    local cron_dirs="/etc/cron.hourly /etc/cron.daily /etc/cron.weekly /etc/cron.monthly"
    
    for dir in $cron_dirs; do
        [ ! -d "$dir" ] && continue
        
        for script in "$dir"/*; do
            [ ! -f "$script" ] && continue
            
            local script_name=$(basename "$script")
            
            # Skip common/expected scripts using case statement
            case "$script_name" in
                .placeholder|0anacron|logrotate|man-db|apt|dpkg|passwd|shadow) continue ;;
            esac
            
            # Check for suspicious content
            local backdoor=$(grep -E "$SUSPICIOUS_PATTERNS" "$script" 2>/dev/null | grep -v "^#")
            if [ -n "$backdoor" ]; then
                echo -e "${red}⚠ Backdoor in $script:${reset}"
                echo -e "${red}    $backdoor${reset}"
                log_cron_finding "CRITICAL" "Backdoor in cron script" "$script"
                ((CRON_FINDINGS++))
            fi
            
            # Check permissions - should be 755 or 700, owned by root
            local perms=$(stat -c "%a" "$script" 2>/dev/null)
            local owner=$(stat -c "%U" "$script" 2>/dev/null)
            
            if [ "$owner" != "root" ]; then
                echo -e "${yellow}⚠ $script not owned by root: $owner${reset}"
                log_cron_finding "HIGH" "Cron script not owned by root" "$script"
                ((CRON_FINDINGS++))
            fi
            
            # Check if script is world-writable
            if [ $((perms % 10 & 2)) -ne 0 ]; then
                echo -e "${red}⚠ $script is world-writable!${reset}"
                log_cron_finding "CRITICAL" "World-writable cron script" "$script"
                ((CRON_FINDINGS++))
            fi
        done
    done
    
    echo -e "${green}✓ Cron directory scripts check complete${reset}"
    echo ""
}

################################################################################
# BACKDOOR CHECK: Systemd path units (filesystem monitoring persistence)
################################################################################
check_systemd_path_units() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Systemd Path Units${reset}"
    
    # Path units trigger services when files/directories change
    local path_units=$(systemctl list-units --type=path --all 2>/dev/null | grep -v "^$\|UNIT\|loaded units")
    
    if [ -n "$path_units" ]; then
        echo -e "${cyan}Active path units:${reset}"
        echo "$path_units" | head -10
        
        # Check custom path units
        for path_file in /etc/systemd/system/*.path; do
            [ ! -f "$path_file" ] && continue
            
            echo -e "${cyan}Custom path unit: $path_file${reset}"
            
            local watch_path=$(grep "^PathChanged\|^PathModified\|^PathExists" "$path_file" 2>/dev/null)
            if [ -n "$watch_path" ]; then
                echo -e "  Watching: $watch_path"
            fi
            
            # Check associated service
            local unit=$(grep "^Unit=" "$path_file" 2>/dev/null | cut -d= -f2)
            [ -z "$unit" ] && unit=$(basename "$path_file" .path).service
            
            if [ -f "/etc/systemd/system/$unit" ]; then
                local exec=$(grep "^ExecStart" "/etc/systemd/system/$unit" 2>/dev/null)
                if echo "$exec" | grep -qE "$suspicious_patterns"; then
                    echo -e "${red}⚠ Suspicious service triggered by path unit!${reset}"
                    log_cron_finding "HIGH" "Suspicious path unit service" "$path_file"
                    ((CRON_FINDINGS++))
                fi
            fi
        done
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: Systemd socket activation
################################################################################
check_systemd_sockets() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Systemd Socket Activation${reset}"
    
    # Check for custom socket units
    for socket_file in /etc/systemd/system/*.socket; do
        [ ! -f "$socket_file" ] && continue
        
        echo -e "${cyan}Custom socket unit: $socket_file${reset}"
        
        local listen=$(grep "^Listen" "$socket_file" 2>/dev/null)
        echo -e "  $listen"
        
        # Check for suspicious port bindings
        if echo "$listen" | grep -qE "4444|5555|6666|1337|31337"; then
            echo -e "${red}⚠ Socket listening on suspicious port!${reset}"
            log_cron_finding "HIGH" "Suspicious socket port" "$socket_file"
            ((CRON_FINDINGS++))
        fi
    done
    
    echo ""
}

################################################################################
# BACKDOOR CHECK: Incron (inotify cron)
################################################################################
check_incron() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Incron Configuration${reset}"
    
    if command -v incrontab &>/dev/null; then
        echo -e "${cyan}Incron is installed${reset}"
        
        # Check system incrontab
        if [ -f /etc/incron.conf ]; then
            echo -e "${cyan}Incron config found${reset}"
        fi
        
        # Check incron.d directory
        if [ -d /etc/incron.d ]; then
            for inc in /etc/incron.d/*; do
                [ ! -f "$inc" ] && continue
                echo -e "${cyan}Incron tab: $inc${reset}"
                cat "$inc" | while read -r line; do
                    echo -e "  $line"
                    
                    if echo "$line" | grep -qE "$suspicious_patterns"; then
                        echo -e "${red}⚠ Suspicious incron entry!${reset}"
                        log_cron_finding "HIGH" "Suspicious incron entry" "$inc"
                        ((CRON_FINDINGS++))
                    fi
                done
            done
        fi
        
        # Check user incrontabs
        if [ -d /var/spool/incron ]; then
            for tab in /var/spool/incron/*; do
                [ ! -f "$tab" ] && continue
                echo -e "${yellow}User incrontab: $(basename "$tab")${reset}"
            done
        fi
    else
        echo -e "${dim}Incron not installed${reset}"
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: Fcron
################################################################################
check_fcron() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Fcron Configuration${reset}"
    
    if command -v fcrontab &>/dev/null; then
        echo -e "${cyan}Fcron is installed${reset}"
        
        if [ -d /var/spool/fcron ]; then
            for tab in /var/spool/fcron/*; do
                [ ! -f "$tab" ] && continue
                echo -e "${yellow}Fcron tab: $(basename "$tab")${reset}"
            done
        fi
    else
        echo -e "${dim}Fcron not installed${reset}"
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: XDG autostart (session-level persistence)
################################################################################
check_session_autostart() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Session Autostart${reset}"
    
    # System-wide autostart
    if [ -d /etc/xdg/autostart ]; then
        for desktop in /etc/xdg/autostart/*.desktop; do
            [ ! -f "$desktop" ] && continue
            
            local exec=$(grep "^Exec=" "$desktop" 2>/dev/null | cut -d= -f2-)
            local name=$(grep "^Name=" "$desktop" 2>/dev/null | cut -d= -f2-)
            
            if echo "$exec" | grep -qE "$suspicious_patterns"; then
                echo -e "${red}⚠ Suspicious autostart: $name${reset}"
                echo -e "${red}    Exec: $exec${reset}"
                log_cron_finding "HIGH" "Suspicious XDG autostart" "$desktop"
                ((CRON_FINDINGS++))
            fi
        done
    fi
    
    echo ""
}

################################################################################
# MAIN: Run all scheduled task security checks
################################################################################

################################################################################
# ADVERSARIAL: Backup/sync timers used for exfiltration
# Why setters use it: Backup jobs are trusted, run as root, often have network access
# Why teams miss it: Backups seem legitimate, network access expected
################################################################################
check_backup_timer_abuse() {
    echo -e "${yellow}${bold}[HIGH] Checking Backup/Sync Timers for Data Exfiltration${reset}"
    
    # Look for backup-related timers
    local backup_timers=$(systemctl list-timers --all 2>/dev/null | grep -iE "backup|sync|mirror|rsync|rclone|restic|borg|duplicity")
    
    if [ -n "$backup_timers" ]; then
        echo -e "${cyan}Backup-related timers found:${reset}"
        echo "$backup_timers" | while read -r line; do
            local timer=$(echo "$line" | awk '{print $NF}')
            [ -z "$timer" ] && continue
            
            echo -e "  • $timer"
            
            # Get the associated service
            local service="${timer%.timer}.service"
            local svc_file=$(systemctl show "$service" -p FragmentPath 2>/dev/null | cut -d= -f2)
            
            if [ -f "$svc_file" ]; then
                local execstart=$(grep "^ExecStart" "$svc_file" 2>/dev/null)
                
                # Check for external destinations
                if echo "$execstart" | grep -qE "@|://|s3:|sftp:|ftp:|http:|https:"; then
                    echo -e "${yellow}    ⚠ Sends data to external destination${reset}"
                    echo -e "      $execstart"
                    log_cron_finding "HIGH" "Backup to external destination" "$svc_file"
                    ((CRON_FINDINGS++))
                fi
            fi
        done
    fi
    echo ""
}

################################################################################
# ADVERSARIAL: Cron/timer environment manipulation
# Why setters use it: Inject LD_PRELOAD/PATH via cron Environment= directive
# Why teams miss it: Environment settings seem benign, check ExecStart not Environment
################################################################################
check_cron_environment_injection() {
    echo -e "${red}${bold}[CRITICAL] Checking Cron/Timer Environment Injection${reset}"
    
    # Check systemd timer services for Environment variables
    for svc_dir in /etc/systemd/system /lib/systemd/system; do
        [ ! -d "$svc_dir" ] && continue
        
        for svc in "$svc_dir"/*.service; do
            [ ! -f "$svc" ] && continue
            
            # Check for Environment= with dangerous variables
            local env=$(grep -E "^Environment=.*LD_PRELOAD|^Environment=.*LD_LIBRARY_PATH|^Environment=.*PATH=" "$svc" 2>/dev/null)
            
            if [ -n "$env" ]; then
                echo -e "${red}⚠ Service with environment injection: $(basename "$svc")${reset}"
                echo "$env" | sed 's/^/    /'
                log_cron_finding "CRITICAL" "Environment injection in service" "$svc"
                ((CRON_FINDINGS++))
            fi
            
            # Check EnvironmentFile
            local env_file=$(grep "^EnvironmentFile=" "$svc" 2>/dev/null | cut -d= -f2)
            if [ -n "$env_file" ]; then
                env_file="${env_file#-}"  # Remove optional prefix
                if [ -f "$env_file" ]; then
                    local dangerous=$(grep -E "^LD_PRELOAD=|^LD_LIBRARY_PATH=|^PATH=" "$env_file" 2>/dev/null)
                    if [ -n "$dangerous" ]; then
                        echo -e "${red}⚠ Dangerous env in EnvironmentFile for $(basename "$svc"):${reset}"
                        echo -e "    File: $env_file"
                        echo "$dangerous" | sed 's/^/      /'
                        log_cron_finding "CRITICAL" "EnvironmentFile with dangerous vars" "$env_file"
                        ((CRON_FINDINGS++))
                    fi
                fi
            fi
        done
    done
    
    # Check cron files for environment
    for cron_file in /etc/crontab /etc/cron.d/*; do
        [ ! -f "$cron_file" ] && continue
        
        local cron_env=$(grep -E "^LD_PRELOAD=|^LD_LIBRARY_PATH=|^PATH=" "$cron_file" 2>/dev/null | grep -v "^#")
        if [ -n "$cron_env" ]; then
            # Check if PATH includes suspicious directories
            if echo "$cron_env" | grep -qE "/tmp|/var/tmp|/home/|^\.|:\."; then
                echo -e "${red}⚠ Suspicious environment in $(basename "$cron_file"):${reset}"
                echo "$cron_env" | sed 's/^/    /'
                log_cron_finding "HIGH" "Suspicious cron environment" "$cron_file"
                ((CRON_FINDINGS++))
            fi
        fi
    done
    echo ""
}

################################################################################
# ADVERSARIAL: logrotate.d script hooks
# Why setters use it: logrotate runs daily as root, prerotate/postrotate execute
# Why teams miss it: logrotate is system maintenance, scripts seem necessary
################################################################################
check_logrotate_hooks() {
    echo -e "${yellow}${bold}[HIGH] Checking logrotate for Script Execution${reset}"
    
    if [ -d /etc/logrotate.d ]; then
        for conf in /etc/logrotate.d/*; do
            [ ! -f "$conf" ] && continue
            
            # Check for script hooks
            local hooks=$(grep -E "^\s*(prerotate|postrotate|firstaction|lastaction)" "$conf" 2>/dev/null)
            
            if [ -n "$hooks" ]; then
                echo -e "${cyan}Script hooks in $(basename "$conf"):${reset}"
                
                # Extract and check the script content
                local in_script=0
                while IFS= read -r line || [ -n "$line" ]; do
                    if echo "$line" | grep -qE "^\s*(prerotate|postrotate|firstaction|lastaction)"; then
                        in_script=1
                        continue
                    fi
                    if echo "$line" | grep -qE "^\s*endscript"; then
                        in_script=0
                        continue
                    fi
                    if [ "$in_script" -eq 1 ]; then
                        # Check for suspicious commands
                        if echo "$line" | grep -qE "curl|wget|nc |python|perl|bash.*-c|sh.*-c|/tmp/|/var/tmp/"; then
                            echo -e "${red}    ⚠ Suspicious command: $line${reset}"
                            log_cron_finding "CRITICAL" "Suspicious logrotate hook" "$conf"
                            ((CRON_FINDINGS++))
                        fi
                    fi
                done < "$conf"
            fi
        done
    fi
    echo ""
}

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Cron & Scheduled Task Security${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Run original persistence checks
check_cron_backdoors
check_user_crontabs
check_at_jobs
check_systemd_timers
check_systemd_dropins
check_systemd_generators
check_anacron

# Run enhanced checks
check_cron_directory_scripts
check_systemd_path_units
check_systemd_sockets
check_incron
check_fcron
check_session_autostart

# Run ADVERSARIAL checks (advanced setter tricks)
check_backup_timer_abuse
check_cron_environment_injection
check_logrotate_hooks

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Scheduled Task Findings: $CRON_FINDINGS${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

if [ "$CRON_FINDINGS" -gt 0 ]; then
    echo -e "${red}⚠ Found $CRON_FINDINGS potential scheduled task security issues${reset}"
    echo -e "${cyan}Review ${LOGGING_DIR}/cron_audit.txt for details${reset}"
fi

echo ""
echo -e "${cyan}${bold}=== CRON HARDENING ===${reset}"
echo ""

# Original crontab comparison
if [ -f "baselining/crontab" ]; then
    if [ ! "$(diff -q baselining/crontab /etc/crontab)" ]; then
        read -p "Crontab has been edited. Check for potential backdoors. Open crontab? [y/n]: " answer1
        if [[ "$answer1" =~ ^[Yy]$ ]]; then
            nano /etc/crontab
        fi
    else
        echo "Crontab has not been edited!"
    fi
fi

cron_files=("/etc/crontab" "/etc/cron.hourly/" "/etc/cron.daily/" "/etc/cron.weekly/" "/etc/cron.monthly/" "/etc/cron.d/")
read -p "Do you want to set permissions for cron files? [y/n]: " answer2
if [[ "$answer2" =~ ^[Yy]$ ]]; then
    for i in "${cron_files[@]}"
    do
        echo -e "${blue}\nSetting permissions for $i${reset}"
        logging_command "chown -R root:root "$i" && chmod -R og-rwx "$i"" "Successfilly set permissions for $i" "Error: Failed to set permissions for $i" "logging"
    done
fi

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional cron hardening from bigBrainStrat (harbian-audit)
echo -e "${blue}Applying additional cron hardening${reset}"

# Enable cron daemon if not already enabled
if ! systemctl is-enabled cron &>/dev/null && ! systemctl is-enabled cronie &>/dev/null; then
    read -p "Cron daemon is not enabled. Enable it? [y/n]: " enable_cron
    if [[ "$enable_cron" =~ ^[Yy]$ ]]; then
        echo -e "${blue}Enabling cron daemon...${reset}"
        if systemctl list-unit-files | grep -q "^cron.service"; then
            logging_command "sudo systemctl enable cron" "Successfully enabled cron" "Error: Failed to enable cron" "logging"
        elif systemctl list-unit-files | grep -q "^cronie.service"; then
            logging_command "sudo systemctl enable cronie" "Successfully enabled cronie" "Error: Failed to enable cronie" "logging"
        fi
    fi
fi

# Set specific permissions for cron files (from bigBrainStrat harbian-audit)
echo -e "${blue}Setting specific permissions for individual cron files...${reset}"

# /etc/crontab should be 600
if [ -f "/etc/crontab" ]; then
    current_perm=$(stat -c "%a" /etc/crontab)
    if [ "$current_perm" != "600" ]; then
        echo -e "${blue}Setting /etc/crontab permissions to 600...${reset}"
        logging_command "sudo chmod 600 /etc/crontab" "Successfully set /etc/crontab permissions" "Error: Failed to set /etc/crontab permissions" "logging"
    fi
fi

# Cron directories should be 700
for cron_dir in /etc/cron.hourly /etc/cron.daily /etc/cron.weekly /etc/cron.monthly /etc/cron.d; do
    if [ -d "$cron_dir" ]; then
        current_perm=$(stat -c "%a" "$cron_dir")
        if [ "$current_perm" != "700" ]; then
            echo -e "${blue}Setting $cron_dir permissions to 700...${reset}"
            logging_command "sudo chmod 700 $cron_dir" "Successfully set $cron_dir permissions" "Error: Failed to set $cron_dir permissions" "logging"
        fi
    fi
done

# Check and configure cron.allow and cron.deny
echo -e "${blue}Configuring cron access control...${reset}"

# Create /etc/cron.allow if it doesn't exist and restrict access
if [ ! -f "/etc/cron.allow" ]; then
    read -p "Create /etc/cron.allow to restrict cron access? [y/n]: " create_allow
    if [[ "$create_allow" =~ ^[Yy]$ ]]; then
        echo -e "${blue}Creating /etc/cron.allow...${reset}"
        sudo touch /etc/cron.allow
        sudo chmod 600 /etc/cron.allow
        sudo chown root:root /etc/cron.allow
        echo -e "${green}Created /etc/cron.allow - add authorized users to this file${reset}"
        logging_command "echo 'Created /etc/cron.allow'" "Successfully created cron.allow" "Error: Failed to create cron.allow" "logging"
    fi
fi

# Remove /etc/cron.deny if it exists (cron.allow takes precedence)
if [ -f "/etc/cron.deny" ]; then
    read -p "/etc/cron.deny exists. Remove it? (cron.allow is more secure) [y/n]: " remove_deny
    if [[ "$remove_deny" =~ ^[Yy]$ ]]; then
        echo -e "${blue}Removing /etc/cron.deny...${reset}"
        logging_command "sudo rm /etc/cron.deny" "Successfully removed cron.deny" "Error: Failed to remove cron.deny" "logging"
    fi
fi

# at access control
echo -e "${blue}Configuring at access control...${reset}"
if [ ! -f "/etc/at.allow" ]; then
    read -p "Create /etc/at.allow to restrict at access? [y/n]: " create_at_allow
    if [[ "$create_at_allow" =~ ^[Yy]$ ]]; then
        sudo touch /etc/at.allow
        sudo chmod 600 /etc/at.allow
        sudo chown root:root /etc/at.allow
        echo -e "${green}Created /etc/at.allow${reset}"
    fi
fi

echo -e "${green}Cron hardening complete${reset}"

status_success 2

exit 0
