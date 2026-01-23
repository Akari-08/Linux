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
                CRON_FINDINGS=$((CRON_FINDINGS+ 1))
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
        CRON_FINDINGS=$((CRON_FINDINGS+ 1))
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
                    CRON_FINDINGS=$((CRON_FINDINGS+ 1))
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
# MAIN: Run all scheduled task security checks
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Cron & Scheduled Task Security${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Run all persistence checks
check_cron_backdoors
check_user_crontabs
check_at_jobs
check_systemd_timers
check_systemd_dropins
check_systemd_generators
check_anacron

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
