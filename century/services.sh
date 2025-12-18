#!/bin/bash
################################################################################
# Century Scripts - Comprehensive Service Management & Persistence Detection
# Enhanced for CyberPatriot with full service-level backdoor detection
# Covers: Malicious services, masked services, network listeners, web shells
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Require root
require_root

# Colors
green="\e[92m"
red="\e[91m"
blue="\e[94m"
yellow="\e[93m"
cyan="\e[96m"
bold="\e[1m"
dim="\e[2m"
reset="\e[0m"

SERVICE_FINDINGS=0

################################################################################
# FUNCTION: Log service finding
################################################################################
log_service_finding() {
    local severity="$1"
    local description="$2"
    local service="$3"
    
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] $description" >> "${LOGGING_DIR}/service_audit.txt"
    [ -n "$service" ] && echo "    Service: $service" >> "${LOGGING_DIR}/service_audit.txt"
}

################################################################################
# BACKDOOR CHECK: Malicious systemd services
################################################################################
check_malicious_services() {
    echo -e "${red}${bold}[CRITICAL] Checking for Malicious Systemd Services${reset}"
    
    local suspicious_patterns="nc |ncat |netcat |/dev/tcp|curl.*\||wget.*\||python.*-c|perl.*-e|bash.*-i|socat|ExecStart=/tmp|ExecStart=/var/tmp|ExecStart=/dev/shm"
    
    for svc_dir in /etc/systemd/system /lib/systemd/system /usr/lib/systemd/system; do
        [ ! -d "$svc_dir" ] && continue
        
        for svc in "$svc_dir"/*.service; do
            [ ! -f "$svc" ] && continue
            
            local svc_name=$(basename "$svc")
            [[ "$svc_name" =~ ^(systemd-|dbus|cron|rsyslog|ssh|getty|udev|network) ]] && continue
            
            local found=$(grep -En "$suspicious_patterns" "$svc" 2>/dev/null)
            if [ -n "$found" ]; then
                echo -e "${red}⚠ SUSPICIOUS service: $svc${reset}"
                echo "$found" | while read -r line; do
                    echo -e "${red}    $line${reset}"
                done
                log_service_finding "CRITICAL" "Suspicious service file" "$svc"
                ((SERVICE_FINDINGS++))
            fi
        done
    done
    echo ""
}

################################################################################
# BACKDOOR CHECK: Network listeners
################################################################################
check_network_listeners() {
    echo -e "${yellow}${bold}[HIGH] Checking Network Listeners${reset}"
    
    ss -tlnp 2>/dev/null | grep LISTEN | while read -r line; do
        local port=$(echo "$line" | awk '{print $4}' | rev | cut -d: -f1 | rev)
        local process=$(echo "$line" | grep -oP 'users:\(\("\K[^"]+' 2>/dev/null || echo "unknown")
        
        case "$port" in
            4444|5555|6666|7777|8888|9999|1337|31337|12345|54321)
                echo -e "${red}⚠ SUSPICIOUS PORT $port: $process${reset}"
                log_service_finding "CRITICAL" "Suspicious port listener" "Port $port"
                ((SERVICE_FINDINGS++))
                ;;
        esac
    done
    echo ""
}

################################################################################
# BACKDOOR CHECK: Web shells
################################################################################
check_web_shells() {
    echo -e "${red}${bold}[CRITICAL] Checking for Web Shells${reset}"
    
    local web_roots="/var/www /srv/www /usr/share/nginx/html"
    local shell_patterns="eval\s*\(|base64_decode|shell_exec|system\s*\(|passthru|\$_GET\["
    
    for root in $web_roots; do
        [ ! -d "$root" ] && continue
        
        local found=$(find "$root" -type f -name "*.php" -exec grep -lE "$shell_patterns" {} \; 2>/dev/null | head -5)
        if [ -n "$found" ]; then
            echo -e "${red}⚠ POTENTIAL WEB SHELLS:${reset}"
            echo "$found"
            ((SERVICE_FINDINGS++))
        fi
    done
    echo ""
}

################################################################################
# BACKDOOR CHECK: Masked systemd services
################################################################################
check_masked_services() {
    echo -e "${yellow}${bold}[HIGH] Checking for Masked Systemd Services${reset}"
    
    # Masked services can hide malicious activity
    local masked=$(systemctl list-unit-files --state=masked 2>/dev/null | grep -v "^$\|UNIT\|unit files")
    
    if [ -n "$masked" ]; then
        echo -e "${cyan}Masked services:${reset}"
        echo "$masked" | while read -r line; do
            local svc=$(echo "$line" | awk '{print $1}')
            echo -e "  • $svc"
            
            # Check if security service is masked (suspicious)
            if echo "$svc" | grep -qiE "apparmor|selinux|auditd|firewall|ufw|iptables"; then
                echo -e "${red}    ⚠ Security service is masked!${reset}"
                log_service_finding "HIGH" "Security service masked" "$svc"
                ((SERVICE_FINDINGS++))
            fi
        done
    else
        echo -e "${green}✓ No masked services found${reset}"
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: Services with Type=oneshot that restart
################################################################################
check_oneshot_services() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Oneshot Services with Restart${reset}"
    
    for svc in /etc/systemd/system/*.service /lib/systemd/system/*.service; do
        [ ! -f "$svc" ] && continue
        
        # Check for Type=oneshot with Restart
        if grep -q "Type=oneshot" "$svc" && grep -q "Restart=" "$svc" 2>/dev/null; then
            local restart=$(grep "Restart=" "$svc" | head -1)
            if echo "$restart" | grep -qv "Restart=no"; then
                echo -e "${yellow}⚠ Oneshot service with restart: $(basename "$svc")${reset}"
                echo -e "    $restart"
            fi
        fi
    done
    echo ""
}

################################################################################
# BACKDOOR CHECK: Services running from temp directories
################################################################################
check_temp_services() {
    echo -e "${red}${bold}[CRITICAL] Checking Services Running from Temp Directories${reset}"
    
    local suspicious_paths="/tmp /var/tmp /dev/shm /run/shm"
    
    for svc_dir in /etc/systemd/system /lib/systemd/system; do
        [ ! -d "$svc_dir" ] && continue
        
        for svc in "$svc_dir"/*.service; do
            [ ! -f "$svc" ] && continue
            
            local exec=$(grep "^ExecStart\|^ExecStartPre\|^ExecStartPost" "$svc" 2>/dev/null)
            
            for path in $suspicious_paths; do
                if echo "$exec" | grep -q "$path"; then
                    echo -e "${red}⚠ Service executes from temp directory:${reset}"
                    echo -e "${red}    $(basename "$svc"): $exec${reset}"
                    log_service_finding "CRITICAL" "Service in temp dir" "$(basename "$svc")"
                    ((SERVICE_FINDINGS++))
                fi
            done
        done
    done
    echo ""
}

################################################################################
# BACKDOOR CHECK: Inetd/xinetd services
################################################################################
check_inetd_services() {
    echo -e "${yellow}${bold}[HIGH] Checking Inetd/Xinetd Configuration${reset}"
    
    # Check inetd.conf
    if [ -f /etc/inetd.conf ]; then
        local active=$(grep -v "^#" /etc/inetd.conf 2>/dev/null | grep -v "^$")
        if [ -n "$active" ]; then
            echo -e "${yellow}⚠ Active inetd services:${reset}"
            echo "$active"
            log_service_finding "HIGH" "inetd services active" ""
            ((SERVICE_FINDINGS++))
        fi
    fi
    
    # Check xinetd.d
    if [ -d /etc/xinetd.d ]; then
        for conf in /etc/xinetd.d/*; do
            [ ! -f "$conf" ] && continue
            
            if grep -q "disable.*=.*no" "$conf" 2>/dev/null; then
                local service=$(grep "service" "$conf" | head -1)
                echo -e "${yellow}⚠ Active xinetd service: $(basename "$conf")${reset}"
                
                # Check for suspicious server
                local server=$(grep "server.*=" "$conf" | head -1)
                if echo "$server" | grep -qE "$SUSPICIOUS_PATTERNS"; then
                    echo -e "${red}    ⚠ Suspicious server: $server${reset}"
                    log_service_finding "CRITICAL" "Suspicious xinetd service" "$(basename "$conf")"
                    ((SERVICE_FINDINGS++))
                fi
            fi
        done
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: D-Bus services
################################################################################
check_dbus_services() {
    echo -e "${cyan}${bold}[MEDIUM] Checking D-Bus Service Configuration${reset}"
    
    # Check for custom D-Bus services
    local dbus_dirs="/etc/dbus-1/system.d /etc/dbus-1/session.d /usr/share/dbus-1/system-services"
    
    for dir in $dbus_dirs; do
        [ ! -d "$dir" ] && continue
        
        for conf in "$dir"/*; do
            [ ! -f "$conf" ] && continue
            
            # Check for overly permissive policies
            if grep -q 'policy.*context="default"' "$conf" 2>/dev/null; then
                local allow=$(grep -c "allow" "$conf" 2>/dev/null)
                if [ "$allow" -gt 5 ]; then
                    echo -e "${yellow}⚠ Permissive D-Bus policy: $(basename "$conf") ($allow allow rules)${reset}"
                fi
            fi
        done
    done
    echo ""
}

################################################################################
# BACKDOOR CHECK: SSH agent forwarding hijack
################################################################################
check_ssh_agent_hijack() {
    echo -e "${cyan}${bold}[MEDIUM] Checking for SSH Agent Socket Exposure${reset}"
    
    # Check for SSH_AUTH_SOCK in unusual places
    local agent_socks=$(find /tmp -name "agent.*" -o -name "ssh-*" -type s 2>/dev/null)
    
    if [ -n "$agent_socks" ]; then
        echo -e "${cyan}SSH agent sockets found:${reset}"
        echo "$agent_socks" | while read -r sock; do
            local perms=$(stat -c "%a" "$sock" 2>/dev/null)
            local owner=$(stat -c "%U" "$sock" 2>/dev/null)
            echo -e "  • $sock (owner: $owner, perms: $perms)"
            
            # Check if world-accessible
            if [ $((perms % 10 & 6)) -ne 0 ]; then
                echo -e "${red}    ⚠ Socket is world-accessible!${reset}"
                log_service_finding "HIGH" "SSH agent socket exposed" "$sock"
                ((SERVICE_FINDINGS++))
            fi
        done
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: Running processes with deleted executables
################################################################################
check_deleted_executables() {
    echo -e "${red}${bold}[CRITICAL] Checking for Processes with Deleted Executables${reset}"
    
    local deleted=$(find /proc -maxdepth 2 -name exe -exec ls -la {} \; 2>/dev/null | grep "(deleted)")
    
    if [ -n "$deleted" ]; then
        echo -e "${red}⚠ Processes running from deleted executables:${reset}"
        echo "$deleted" | while read -r line; do
            local pid=$(echo "$line" | grep -oP '/proc/\K[0-9]+')
            local cmd=$(cat "/proc/$pid/cmdline" 2>/dev/null | tr '\0' ' ')
            echo -e "${red}  PID $pid: $cmd${reset}"
        done
        log_service_finding "CRITICAL" "Deleted executable running" ""
        ((SERVICE_FINDINGS++))
    else
        echo -e "${green}✓ No processes running from deleted executables${reset}"
    fi
    echo ""
}

################################################################################
# BACKDOOR CHECK: Check for reverse shell processes
################################################################################
check_reverse_shell_processes() {
    echo -e "${red}${bold}[CRITICAL] Checking for Reverse Shell Processes${reset}"
    
    # Common reverse shell patterns in process list
    local rev_patterns="bash.*-i.*>&.*/dev/tcp|nc.*-e|ncat.*-e|python.*socket.*connect|perl.*socket.*connect|ruby.*socket.*connect|php.*fsockopen"
    
    local suspicious=$(ps aux 2>/dev/null | grep -E "$rev_patterns" | grep -v grep)
    
    if [ -n "$suspicious" ]; then
        echo -e "${red}⚠ CRITICAL: Possible reverse shell processes:${reset}"
        echo "$suspicious"
        log_service_finding "CRITICAL" "Reverse shell process" "$suspicious"
        ((SERVICE_FINDINGS++))
    else
        echo -e "${green}✓ No obvious reverse shell processes detected${reset}"
    fi
    
    # Check for outbound connections to suspicious ports
    local outbound=$(ss -tnp 2>/dev/null | grep -E "ESTAB.*:($(echo "$BACKDOOR_PORTS" | tr ' ' '|'))" | head -5)
    if [ -n "$outbound" ]; then
        echo -e "${red}⚠ Outbound connections to suspicious ports:${reset}"
        echo "$outbound"
        log_service_finding "HIGH" "Suspicious outbound connection" ""
        ((SERVICE_FINDINGS++))
    fi
    echo ""
}

# Common backdoor ports and suspicious patterns
BACKDOOR_PORTS="4444 5555 6666 7777 8888 9999 1337 31337 12345 54321"
SUSPICIOUS_PATTERNS="nc |ncat |netcat |/dev/tcp|/dev/udp|curl.*\||wget.*\||python.*-c|perl.*-e|ruby.*-e|bash.*-i|mkfifo|mknod.*p|socat|telnet.*\||base64.*-d|openssl.*s_client"

################################################################################
# ADVERSARIAL: ExecStartPre/ExecStartPost shell spawning
# Why setters use it: Runs before/after main service, appears legitimate
# Why teams miss it: Focus on ExecStart only, Pre/Post often ignored
################################################################################
check_exec_pre_post_backdoors() {
    echo -e "${red}${bold}[CRITICAL] Checking ExecStartPre/Post for Hidden Shells${reset}"
    
    for svc_dir in /etc/systemd/system /lib/systemd/system /usr/lib/systemd/system; do
        [ ! -d "$svc_dir" ] && continue
        
        for svc in "$svc_dir"/*.service; do
            [ ! -f "$svc" ] && continue
            
            # Check ExecStartPre and ExecStartPost specifically
            local prepost=$(grep -E "^ExecStartPre|^ExecStartPost|^ExecStopPost" "$svc" 2>/dev/null)
            if [ -n "$prepost" ]; then
                # Check for shell execution patterns (fixed pattern without pipe confusion)
                if echo "$prepost" | grep -qE "/bin/bash|/bin/sh|python|perl|ruby|nc |ncat|curl |wget "; then
                    echo -e "${red}⚠ Suspicious ExecStartPre/Post in $(basename "$svc"):${reset}"
                    echo "$prepost"
                    log_service_finding "CRITICAL" "Hidden shell in ExecStartPre/Post" "$svc"
                    ((SERVICE_FINDINGS++))
                fi
            fi
        done
    done
    echo ""
}

################################################################################
# ADVERSARIAL: Systemd service drop-in overrides (.service.d/override.conf)
# Why setters use it: Modifies existing service without touching original file
# Why teams miss it: Override dirs are rarely checked, appear as "customization"
################################################################################
check_service_dropins() {
    echo -e "${red}${bold}[CRITICAL] Checking Systemd Service Drop-in Overrides${reset}"
    
    # Check for .service.d directories
    for svc_dir in /etc/systemd/system /lib/systemd/system /usr/lib/systemd/system; do
        [ ! -d "$svc_dir" ] && continue
        
        for dropin in "$svc_dir"/*.service.d; do
            [ ! -d "$dropin" ] && continue
            
            local svc_name=$(basename "$dropin" .service.d)
            echo -e "${yellow}⚠ Drop-in override found for: $svc_name${reset}"
            
            for conf in "$dropin"/*.conf; do
                [ ! -f "$conf" ] && continue
                echo -e "    File: $(basename "$conf")"
                
                # Check for suspicious content
                local content=$(cat "$conf")
                if echo "$content" | grep -qE "ExecStart|ExecStartPre|ExecStartPost|Environment="; then
                    echo -e "${cyan}    Content:${reset}"
                    echo "$content" | head -10 | sed 's/^/      /'
                    
                    if echo "$content" | grep -qE "$SUSPICIOUS_PATTERNS|LD_PRELOAD|/tmp/|/dev/shm"; then
                        echo -e "${red}    ⚠ SUSPICIOUS CONTENT IN DROP-IN!${reset}"
                        log_service_finding "CRITICAL" "Suspicious drop-in override" "$conf"
                        ((SERVICE_FINDINGS++))
                    fi
                fi
            done
        done
    done
    echo ""
}

################################################################################
# ADVERSARIAL: Socket-activated services that appear disabled
# Why setters use it: Service shows as "disabled" but activates on connection
# Why teams miss it: systemctl status shows inactive, assume it's safe
################################################################################
check_socket_activated_services() {
    echo -e "${yellow}${bold}[HIGH] Checking Socket-Activated Services${reset}"
    
    local sockets=$(systemctl list-units --type=socket --all 2>/dev/null | grep -v "^$\|LOAD\|loaded units")
    
    if [ -n "$sockets" ]; then
        echo -e "${cyan}Socket units (can activate services on demand):${reset}"
        echo "$sockets" | while read -r line; do
            local socket_name=$(echo "$line" | awk '{print $1}')
            [ -z "$socket_name" ] && continue
            
            # Get associated service
            local service_name="${socket_name%.socket}.service"
            local svc_status=$(systemctl is-active "$service_name" 2>/dev/null)
            
            if [ "$svc_status" = "inactive" ]; then
                echo -e "${yellow}  • $socket_name -> $service_name (appears inactive but socket-triggered)${reset}"
                
                # Check what port it listens on
                local listen=$(systemctl show "$socket_name" -p Listen 2>/dev/null)
                if [ -n "$listen" ]; then
                    echo -e "      $listen"
                fi
            fi
        done
    fi
    echo ""
}

################################################################################
# ADVERSARIAL: Systemd user-level persistence (lingering sessions)
# Why setters use it: Runs as user, persists after logout, not in system services
# Why teams miss it: Focus on system services, user services rarely checked
################################################################################
check_user_systemd_persistence() {
    echo -e "${yellow}${bold}[HIGH] Checking User-Level Systemd Persistence${reset}"
    
    # Check for lingering users (sessions persist after logout)
    if [ -d /var/lib/systemd/linger ]; then
        local lingering=$(ls /var/lib/systemd/linger 2>/dev/null)
        if [ -n "$lingering" ]; then
            echo -e "${yellow}⚠ Users with lingering sessions (persist after logout):${reset}"
            echo "$lingering" | while read -r user; do
                echo -e "  • $user"
            done
            log_service_finding "HIGH" "Lingering user sessions" "$lingering"
            ((SERVICE_FINDINGS++))
        fi
    fi
    
    # Check for user-level services
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user=$(basename "$home")
        local user_systemd="$home/.config/systemd/user"
        
        if [ -d "$user_systemd" ]; then
            local user_services=$(find "$user_systemd" -name "*.service" -o -name "*.timer" 2>/dev/null)
            if [ -n "$user_services" ]; then
                echo -e "${yellow}⚠ User-level systemd services for $user:${reset}"
                echo "$user_services" | while read -r svc; do
                    echo -e "  • $(basename "$svc")"
                    
                    # Check for suspicious content
                    if grep -qE "$SUSPICIOUS_PATTERNS" "$svc" 2>/dev/null; then
                        echo -e "${red}    ⚠ SUSPICIOUS CONTENT!${reset}"
                        log_service_finding "CRITICAL" "Suspicious user service" "$svc"
                        ((SERVICE_FINDINGS++))
                    fi
                done
            fi
        fi
    done
    echo ""
}

################################################################################
# ADVERSARIAL: systemd generators (create units at boot)
# Why setters use it: Dynamically creates services at boot, very hard to find
# Why teams miss it: Generators run early, output not persistent, rarely known
################################################################################
check_systemd_generators() {
    echo -e "${red}${bold}[CRITICAL] Checking Systemd Generators${reset}"
    
    local gen_dirs="/etc/systemd/system-generators /usr/lib/systemd/system-generators /lib/systemd/system-generators"
    
    for gen_dir in $gen_dirs; do
        [ ! -d "$gen_dir" ] && continue
        
        for gen in "$gen_dir"/*; do
            [ ! -f "$gen" ] && continue
            [ ! -x "$gen" ] && continue
            
            local gen_name=$(basename "$gen")
            
            # Skip known system generators
            case "$gen_name" in
                systemd-*|lvm2-*|cryptsetup-*|fstab-*|getty-*|debug-*) continue ;;
            esac
            
            echo -e "${yellow}⚠ Custom systemd generator: $gen${reset}"
            
            # Check if it's a script vs binary
            if file "$gen" 2>/dev/null | grep -qi "script\|text"; then
                echo -e "${red}    Script-based generator (high risk):${reset}"
                head -20 "$gen" | sed 's/^/      /'
                log_service_finding "CRITICAL" "Custom systemd generator" "$gen"
                ((SERVICE_FINDINGS++))
            fi
        done
    done
    echo ""
}

################################################################################
# ADVERSARIAL: tmpfiles.d persistence (recreates files on boot)
# Why setters use it: Recreates malicious files even if deleted
# Why teams miss it: tmpfiles runs early at boot, configurations rarely reviewed
################################################################################
check_tmpfiles_persistence() {
    echo -e "${yellow}${bold}[HIGH] Checking tmpfiles.d for Persistence${reset}"
    
    local tmpfiles_dirs="/etc/tmpfiles.d /usr/lib/tmpfiles.d /run/tmpfiles.d"
    
    for dir in $tmpfiles_dirs; do
        [ ! -d "$dir" ] && continue
        
        for conf in "$dir"/*.conf; do
            [ ! -f "$conf" ] && continue
            
            # Look for file creation in suspicious locations (anchored pattern)
            local suspicious=$(grep -E "^[fwCL][[:space:]]+/(tmp|var/tmp|dev/shm|home|root)/" "$conf" 2>/dev/null | grep -v "^#")
            if [ -n "$suspicious" ]; then
                echo -e "${yellow}⚠ Suspicious tmpfiles.d entry in $(basename "$conf"):${reset}"
                echo "$suspicious" | sed 's/^/    /'
                log_service_finding "HIGH" "Suspicious tmpfiles.d entry" "$conf"
                ((SERVICE_FINDINGS++))
            fi
            
            # Check for executable creation
            local exe_create=$(grep -E "^[fwCL].*0[0-7][57][0-7]" "$conf" 2>/dev/null | grep -v "^#")
            if [ -n "$exe_create" ]; then
                echo -e "${yellow}⚠ tmpfiles.d creates executable files:${reset}"
                echo "$exe_create" | sed 's/^/    /'
            fi
        done
    done
    echo ""
}

################################################################################
# ADVERSARIAL: udev rules for code execution
# Why setters use it: Runs as root on device events, appears as hardware config
# Why teams miss it: udev rules seem hardware-related, not security-relevant
################################################################################
check_udev_persistence() {
    echo -e "${red}${bold}[CRITICAL] Checking udev Rules for Code Execution${reset}"
    
    local udev_dirs="/etc/udev/rules.d /lib/udev/rules.d /usr/lib/udev/rules.d"
    
    for dir in $udev_dirs; do
        [ ! -d "$dir" ] && continue
        
        for rule in "$dir"/*.rules; do
            [ ! -f "$rule" ] && continue
            
            # Check for RUN commands (execute on device events)
            local run_cmds=$(grep -E "RUN\+?=" "$rule" 2>/dev/null | grep -v "^#")
            if [ -n "$run_cmds" ]; then
                # Check for suspicious executables
                if echo "$run_cmds" | grep -qE "bash|sh |python|perl|nc |ncat|curl|wget|/tmp/|/var/tmp/"; then
                    echo -e "${red}⚠ Suspicious udev RUN in $(basename "$rule"):${reset}"
                    echo "$run_cmds" | sed 's/^/    /'
                    log_service_finding "CRITICAL" "Suspicious udev rule" "$rule"
                    ((SERVICE_FINDINGS++))
                fi
            fi
        done
    done
    echo ""
}

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Service Security Audit${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Run original security checks
check_malicious_services
check_network_listeners
check_web_shells

# Run enhanced security checks
check_masked_services
check_oneshot_services
check_temp_services
check_inetd_services
check_dbus_services
check_ssh_agent_hijack
check_deleted_executables
check_reverse_shell_processes

# Run ADVERSARIAL detection (advanced setter tricks)
check_exec_pre_post_backdoors
check_service_dropins
check_socket_activated_services
check_user_systemd_persistence
check_systemd_generators
check_tmpfiles_persistence
check_udev_persistence

################################################################################
# PHASE II ADVERSARIAL: Conditional/Time-Delayed Activation
# Why setters use it: Service only activates under specific conditions (time bomb)
# Why teams miss it: Conditions seem like legitimate optimization
################################################################################
check_conditional_timebomb_services() {
    echo -e "${red}${bold}[CRITICAL] Checking for Conditional Time-Bomb Services${reset}"
    
    for svc_dir in /etc/systemd/system /lib/systemd/system; do
        [ ! -d "$svc_dir" ] && continue
        
        for svc in "$svc_dir"/*.service; do
            [ ! -f "$svc" ] && continue
            
            local conditions=$(check_conditional_activation "$svc")
            if [ -n "$conditions" ]; then
                # Check if the service also has suspicious ExecStart
                local execstart=$(grep "^ExecStart" "$svc" 2>/dev/null)
                if echo "$execstart" | grep -qE "/bin/bash|/bin/sh|python|perl|curl|wget|nc "; then
                    echo -e "${red}⚠ Conditional service with shell/network: $(basename "$svc")${reset}"
                    echo -e "    Conditions: $conditions"
                    echo -e "    ExecStart: $execstart"
                    log_service_finding "CRITICAL" "Conditional time-bomb service" "$svc"
                    ((SERVICE_FINDINGS++))
                fi
            fi
        done
    done
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: Boot-Order Manipulation (runs before security)
# Why setters use it: Can disable security services before they start
# Why teams miss it: Ordering directives seem like dependency management
################################################################################
check_boot_order_manipulation() {
    echo -e "${red}${bold}[CRITICAL] Checking for Boot-Order Security Bypass${reset}"
    
    for svc_dir in /etc/systemd/system /lib/systemd/system; do
        [ ! -d "$svc_dir" ] && continue
        
        for svc in "$svc_dir"/*.service; do
            [ ! -f "$svc" ] && continue
            
            local before=$(check_ordering_abuse "$svc")
            if [ -n "$before" ]; then
                echo -e "${red}⚠ Service runs before security: $(basename "$svc")${reset}"
                echo "$before" | sed 's/^/    /'
                
                # Extra suspicious if it also modifies files/processes
                local exec=$(grep "^ExecStart" "$svc" 2>/dev/null)
                if echo "$exec" | grep -qE "systemctl|service|kill|pkill|chmod|chattr|rm "; then
                    echo -e "${red}    ⚠ AND modifies system state!${reset}"
                    log_service_finding "CRITICAL" "Boot-order security bypass" "$svc"
                    ((SERVICE_FINDINGS++))
                fi
            fi
        done
    done
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: Namespace Isolation Deliberately Disabled
# Why setters use it: Breaks containment, allows host access from "isolated" service
# Why teams miss it: Isolation settings look like configuration, rarely audited
################################################################################
check_namespace_security_disabled() {
    echo -e "${yellow}${bold}[HIGH] Checking for Disabled Namespace Isolation${reset}"
    
    for svc_dir in /etc/systemd/system /lib/systemd/system; do
        [ ! -d "$svc_dir" ] && continue
        
        for svc in "$svc_dir"/*.service; do
            [ ! -f "$svc" ] && continue
            
            local ns_check=$(check_namespace_isolation "$svc")
            if [ -n "$ns_check" ]; then
                local svc_name=$(basename "$svc")
                # Skip system services that legitimately need host access
                case "$svc_name" in
                    systemd-*|dbus*|NetworkManager*|network*) continue ;;
                esac
                
                echo -e "${yellow}⚠ Namespace isolation disabled: $svc_name${reset}"
                echo "$ns_check" | sed 's/^/    /'
            fi
        done
    done
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: binfmt_misc Custom Binary Format Handlers
# Why setters use it: Intercepts execution of files with specific signatures
# Why teams miss it: binfmt_misc is obscure, seems like system internals
################################################################################
check_binfmt_persistence() {
    echo -e "${red}${bold}[CRITICAL] Checking binfmt_misc Custom Handlers${reset}"
    
    local binfmt_dir="/proc/sys/fs/binfmt_misc"
    if [ -d "$binfmt_dir" ]; then
        for handler in "$binfmt_dir"/*; do
            [ ! -f "$handler" ] && continue
            local name=$(basename "$handler")
            [ "$name" = "status" ] || [ "$name" = "register" ] && continue
            
            echo -e "${yellow}⚠ Custom binfmt handler: $name${reset}"
            cat "$handler" 2>/dev/null | sed 's/^/    /'
            
            # Check interpreter path
            local interpreter=$(grep "^interpreter" "$handler" 2>/dev/null | awk '{print $2}')
            if [ -n "$interpreter" ]; then
                if echo "$interpreter" | grep -qE "/tmp/|/var/tmp/|/home/|/dev/shm"; then
                    echo -e "${red}    ⚠ SUSPICIOUS interpreter path!${reset}"
                    log_service_finding "CRITICAL" "Suspicious binfmt_misc handler" "$name"
                    ((SERVICE_FINDINGS++))
                fi
            fi
        done
    fi
    
    # Check for persistent binfmt configs
    if [ -d /etc/binfmt.d ]; then
        for conf in /etc/binfmt.d/*.conf; do
            [ ! -f "$conf" ] && continue
            echo -e "${cyan}binfmt.d config: $(basename "$conf")${reset}"
            cat "$conf" 2>/dev/null | grep -v "^#" | grep -v "^$" | sed 's/^/    /'
        done
    fi
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: D-Bus Service Policy Backdoors
# Why setters use it: D-Bus policies control IPC permissions, can grant root access
# Why teams miss it: D-Bus is complex, policies rarely reviewed by hand
################################################################################
check_dbus_policy_abuse() {
    echo -e "${yellow}${bold}[HIGH] Checking D-Bus Service Policies for Backdoors${reset}"
    
    local dbus_dirs="/etc/dbus-1/system.d /usr/share/dbus-1/system.d /etc/dbus-1/session.d"
    
    for dir in $dbus_dirs; do
        [ ! -d "$dir" ] && continue
        
        for policy in "$dir"/*.conf; do
            [ ! -f "$policy" ] && continue
            
            # Check for overly permissive allow rules
            local dangerous=""
            
            # Any user can own any service name
            if grep -q 'allow.*own="\*"' "$policy" 2>/dev/null; then
                dangerous="allows any service ownership"
            fi
            
            # Any user can send to any destination
            if grep -q 'allow.*send_destination="\*"' "$policy" 2>/dev/null; then
                dangerous="${dangerous:+$dangerous, }allows unrestricted message sending"
            fi
            
            # Root method calls allowed for non-root
            if grep -q 'allow.*send_interface="org.freedesktop.systemd1"' "$policy" 2>/dev/null | grep -qv 'user="root"'; then
                dangerous="${dangerous:+$dangerous, }systemd1 interface accessible"
            fi
            
            if [ -n "$dangerous" ]; then
                echo -e "${yellow}⚠ $(basename "$policy"): $dangerous${reset}"
                log_service_finding "HIGH" "D-Bus policy backdoor" "$policy: $dangerous"
                ((SERVICE_FINDINGS++))
            fi
        done
    done
    echo ""
}

################################################################################
# PHASE II ADVERSARIAL: Systemd Path Unit Abuse with Obscure Triggers
# Why setters use it: PathExists triggers code when specific file appears
# Why teams miss it: Path units are rarely checked, trigger seems passive
################################################################################
check_path_unit_triggers() {
    echo -e "${yellow}${bold}[HIGH] Checking Systemd Path Units for Hidden Triggers${reset}"
    
    for path_dir in /etc/systemd/system /lib/systemd/system; do
        [ ! -d "$path_dir" ] && continue
        
        for path_unit in "$path_dir"/*.path; do
            [ ! -f "$path_unit" ] && continue
            
            # Get what the path unit watches
            local watched=$(grep -E "^(PathExists|PathExistsGlob|PathChanged|PathModified|DirectoryNotEmpty)" "$path_unit" 2>/dev/null | grep -v "^#")
            
            if [ -n "$watched" ]; then
                # Check if watching suspicious locations
                if echo "$watched" | grep -qE "/tmp/|/var/tmp/|/dev/shm/|/run/user/"; then
                    echo -e "${red}⚠ Path unit watches temp location: $(basename "$path_unit")${reset}"
                    echo "$watched" | sed 's/^/    /'
                    
                    # What service does it trigger?
                    local unit_name=$(basename "$path_unit" .path)
                    local triggered_svc="${unit_name}.service"
                    if [ -f "$path_dir/$triggered_svc" ]; then
                        local exec=$(grep "^ExecStart" "$path_dir/$triggered_svc" 2>/dev/null)
                        echo -e "    Triggers: $exec"
                    fi
                    
                    log_service_finding "HIGH" "Suspicious path unit trigger" "$path_unit"
                    ((SERVICE_FINDINGS++))
                fi
            fi
        done
    done
    echo ""
}

# Run PHASE II adversarial checks
check_conditional_timebomb_services
check_boot_order_manipulation
check_namespace_security_disabled
check_binfmt_persistence
check_dbus_policy_abuse
check_path_unit_triggers

################################################################################
# PHASE III: Linux Mint 21 Specific Service Detection
# These catch Mint-specific setter tricks in desktop/system services
################################################################################

check_mint_service_persistence() {
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        Phase III: Mint-Specific Service Detection${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    # Check if running on Linux Mint
    if ! is_linux_mint 2>/dev/null && [ ! -f /etc/linuxmint/info ]; then
        echo -e "${cyan}Not running on Linux Mint - skipping Mint-specific service checks${reset}"
        return
    fi
    
    echo -e "${cyan}Detected: Linux Mint - Running Mint-specific service checks${reset}"
    echo ""
    
    ############################################################################
    # PHASE III: Cinnamon Screensaver Service Abuse
    # Why setters use it: Runs with user session, can execute on lock/unlock
    # Why teams miss it: Screensaver seems like display configuration
    ############################################################################
    echo -e "${yellow}${bold}[HIGH] Checking Cinnamon Screensaver Service${reset}"
    
    # Check cinnamon-screensaver dbus service
    if [ -f /usr/share/dbus-1/services/org.cinnamon.ScreenSaver.service ]; then
        local exec=$(grep "^Exec=" /usr/share/dbus-1/services/org.cinnamon.ScreenSaver.service 2>/dev/null)
        echo -e "${cyan}Screensaver service: $exec${reset}"
        
        # Check if pointing to non-standard binary
        local binary=$(echo "$exec" | cut -d= -f2 | awk '{print $1}')
        if [ -n "$binary" ] && [ ! -f "$binary" ]; then
            echo -e "${red}⚠ Screensaver binary missing: $binary${reset}"
            ((SERVICE_FINDINGS++))
        fi
    fi
    
    # Check for screensaver unlock scripts
    for home in /home/*; do
        [ ! -d "$home" ] && continue
        local user=$(basename "$home")
        # Validate username for safe sudo usage
        if ! echo "$user" | grep -qE '^[a-zA-Z0-9_-]+$'; then
            continue
        fi
        # Verify user exists in system
        if ! id "$user" &>/dev/null; then
            continue
        fi
        
        # Check dconf for custom screensaver commands
        local dconf_db="$home/.config/dconf/user"
        if [ -f "$dconf_db" ]; then
            # Check for lock/unlock commands (requires dconf dump)
            if command -v dconf &>/dev/null; then
                local lock_cmd=$(sudo -u "$user" dconf read /org/cinnamon/desktop/screensaver/lock-command 2>/dev/null)
                if [ -n "$lock_cmd" ] && [ "$lock_cmd" != "''" ]; then
                    echo -e "${yellow}⚠ $user has custom lock command: $lock_cmd${reset}"
                fi
            fi
        fi
    done
    echo ""
    
    ############################################################################
    # PHASE III: Mint System Services
    # Why setters use it: Mint-specific services run with system privileges
    # Why teams miss it: Services named "mint*" seem legitimate
    ############################################################################
    echo -e "${yellow}${bold}[HIGH] Checking Mint System Services${reset}"
    
    # List all mint-related services
    local mint_services=$(systemctl list-unit-files --type=service 2>/dev/null | grep -i mint | awk '{print $1}')
    
    if [ -n "$mint_services" ]; then
        echo -e "${cyan}Mint-related services:${reset}"
        for svc in $mint_services; do
            local status=$(systemctl is-active "$svc" 2>/dev/null)
            local enabled=$(systemctl is-enabled "$svc" 2>/dev/null)
            
            echo -e "  • $svc ($status, $enabled)"
            
            # Check service file for suspicious content
            local svc_file=$(systemctl show "$svc" -p FragmentPath 2>/dev/null | cut -d= -f2)
            if [ -f "$svc_file" ]; then
                local execstart=$(grep "^ExecStart" "$svc_file" 2>/dev/null)
                if echo "$execstart" | grep -qE "bash.*-c|python.*-c|curl|wget|nc "; then
                    echo -e "${yellow}    ⚠ Suspicious ExecStart${reset}"
                fi
            fi
        done
    fi
    echo ""
    
    ############################################################################
    # PHASE III: lightdm Service Drop-ins
    # Why setters use it: Can modify display manager behavior
    # Why teams miss it: Drop-ins override configs without changing originals
    ############################################################################
    echo -e "${yellow}${bold}[HIGH] Checking LightDM Service Configuration${reset}"
    
    # Check for lightdm service drop-ins
    if [ -d /etc/systemd/system/lightdm.service.d ]; then
        echo -e "${cyan}LightDM service drop-ins found:${reset}"
        for dropin in /etc/systemd/system/lightdm.service.d/*.conf; do
            [ ! -f "$dropin" ] && continue
            echo "  • $(basename "$dropin")"
            
            # Check for suspicious modifications
            local content=$(cat "$dropin")
            if echo "$content" | grep -qE "ExecStartPre|ExecStartPost|ExecStart="; then
                echo "$content" | grep -E "ExecStartPre|ExecStartPost|ExecStart=" | sed 's/^/      /'
                
                if echo "$content" | grep -qE "curl|wget|nc |bash|python"; then
                    echo -e "${red}      ⚠ SUSPICIOUS CONTENT${reset}"
                    ((SERVICE_FINDINGS++))
                fi
            fi
        done
    fi
    
    # Check accounts-daemon (used by lightdm)
    if [ -d /etc/systemd/system/accounts-daemon.service.d ]; then
        echo -e "${cyan}accounts-daemon drop-ins found:${reset}"
        for f in /etc/systemd/system/accounts-daemon.service.d/*.conf; do
            [ ! -f "$f" ] && continue
            echo "  • $(basename "$f")"
        done
    fi
    echo ""
    
    ############################################################################
    # PHASE III: Cinnamon Settings Daemon Backdoors
    # Why setters use it: Settings daemon runs with user session
    # Why teams miss it: Settings services seem like desktop configuration
    ############################################################################
    echo -e "${cyan}${bold}[MEDIUM] Checking Cinnamon Settings Daemon${reset}"
    
    # Check for csd (cinnamon-settings-daemon) plugins
    local csd_plugins="/usr/lib/cinnamon-settings-daemon"
    if [ -d "$csd_plugins" ]; then
        # Check for non-package plugins
        for plugin in "$csd_plugins"/*.so "$csd_plugins"/*/*.so; do
            [ ! -f "$plugin" ] && continue
            
            # Check if from package
            if ! dpkg -S "$plugin" &>/dev/null 2>&1; then
                echo -e "${yellow}⚠ Non-package CSD plugin: $(basename "$plugin")${reset}"
                ((SERVICE_FINDINGS++))
            fi
        done
    fi
    
    # Check csd autostart files
    for csd_desktop in /etc/xdg/autostart/cinnamon-settings-daemon*.desktop; do
        [ ! -f "$csd_desktop" ] && continue
        
        local exec=$(grep "^Exec=" "$csd_desktop" 2>/dev/null | cut -d= -f2-)
        if echo "$exec" | grep -qE "wrapper|\.sh|bash|python"; then
            echo -e "${yellow}⚠ Modified CSD autostart: $(basename "$csd_desktop")${reset}"
            echo "    $exec"
        fi
    done
    echo ""
    
    ############################################################################
    # PHASE III: mintupdate Scheduled Tasks
    # Why setters use it: Update scheduler runs as root on timer
    # Why teams miss it: Update timers seem like system maintenance
    ############################################################################
    echo -e "${cyan}${bold}[MEDIUM] Checking Mint Update Timers${reset}"
    
    # Check for mintupdate timer
    if systemctl list-timers 2>/dev/null | grep -qi mint; then
        echo -e "${cyan}Mint-related timers:${reset}"
        systemctl list-timers 2>/dev/null | grep -i mint
    fi
    
    # Check anacron jobs for Mint
    if [ -d /etc/cron.daily ]; then
        for job in /etc/cron.daily/*mint* /etc/cron.weekly/*mint*; do
            [ ! -f "$job" ] && continue
            echo -e "${cyan}Mint cron job: $(basename "$job")${reset}"
            
            # Check for suspicious content
            if grep -qE "curl|wget|nc |python.*-c|bash.*-c" "$job" 2>/dev/null; then
                echo -e "${yellow}  ⚠ Contains network/script patterns${reset}"
            fi
        done
    fi
    echo ""
    
    ############################################################################
    # PHASE III: Bluetooth/Network Manager Integration
    # Why setters use it: Mint uses specific NM/BT integration services
    # Why teams miss it: Hardware services seem like driver support
    ############################################################################
    echo -e "${cyan}${bold}[MEDIUM] Checking Network/Bluetooth Services${reset}"
    
    # Check NetworkManager dispatcher.d on Mint
    if [ -d /etc/NetworkManager/dispatcher.d ]; then
        local mint_nm=$(find /etc/NetworkManager/dispatcher.d -name "*mint*" -o -name "*cinnamon*" 2>/dev/null)
        if [ -n "$mint_nm" ]; then
            echo -e "${cyan}Mint-specific NM dispatchers:${reset}"
            echo "$mint_nm" | while read -r f; do
                echo "  • $(basename "$f")"
            done
        fi
    fi
    
    # Check Bluetooth for Mint-specific overrides
    if [ -d /etc/systemd/system/bluetooth.service.d ]; then
        echo -e "${cyan}Bluetooth service drop-ins found${reset}"
    fi
    
    echo ""
}

# Run Phase III Mint-specific service checks
check_mint_service_persistence

################################################################################
# PHASE IV: Scoring Engine Awareness for Service Management
# These catch over-hardening mistakes and service scoring traps
################################################################################
check_service_scoring_traps() {
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        Phase IV: Service Scoring Engine Awareness${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    ############################################################################
    # Identify services that are typically REQUIRED for competition
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Required Services (DO NOT DISABLE)${reset}"
    
    local required_services="ssh sshd networking NetworkManager systemd-networkd systemd-resolved dbus lightdm gdm sddm"
    
    echo -e "${cyan}These services are typically required:${reset}"
    for svc in $required_services; do
        local status=$(systemctl is-active "$svc" 2>/dev/null || echo "unknown")
        local enabled=$(systemctl is-enabled "$svc" 2>/dev/null || echo "unknown")
        
        if [ "$status" = "active" ] || [ "$enabled" = "enabled" ]; then
            echo -e "${green}  ✓ $svc ($status, $enabled)${reset}"
        elif [ "$status" != "unknown" ]; then
            echo -e "${red}  ⚠ $svc is NOT ACTIVE - may lose points if required!${reset}"
            log_scoring_warning "SERVICE_REQUIRED" "$svc is not active" "Verify with README if this should be running"
        fi
    done
    echo ""
    
    ############################################################################
    # Check for services that are enabled but masked (won't score)
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Checking for Masked-but-Enabled Services${reset}"
    
    local masked_services=$(systemctl list-unit-files --state=masked 2>/dev/null | awk 'NR>1 && NF>0 {print $1}' | grep -v "^$")
    
    for svc in $masked_services; do
        # Check if there's also an enable attempt
        if [ -L "/etc/systemd/system/multi-user.target.wants/$svc" ] 2>/dev/null; then
            echo -e "${red}⚠ $svc is MASKED but has enable symlink - CONFUSING STATE${reset}"
            log_scoring_warning "SERVICE_MASKED" "$svc is masked but has enable symlink" "Either unmask or remove symlink"
        fi
    done
    echo ""
    
    ############################################################################
    # Check for required security services that should be running
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Security Services Status${reset}"
    
    local security_services="ufw iptables firewalld apparmor auditd"
    
    for svc in $security_services; do
        local status=$(systemctl is-active "$svc" 2>/dev/null || echo "inactive")
        local enabled=$(systemctl is-enabled "$svc" 2>/dev/null || echo "disabled")
        
        if [ "$status" = "active" ]; then
            echo -e "${green}  ✓ $svc is active${reset}"
        else
            # Check if service exists but is not running
            if systemctl list-unit-files "$svc.service" &>/dev/null 2>&1; then
                echo -e "${yellow}  ⚠ $svc is installed but not active - may need to be running${reset}"
            fi
        fi
    done
    echo ""
    
    ############################################################################
    # Check for services that SHOULD be disabled (common scoring items)
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Commonly Scored Insecure Services${reset}"
    
    local insecure_services="telnet rsh rlogin rexec tftp vsftpd ftp nis avahi-daemon cups bluetooth samba smbd nmbd"
    
    for svc in $insecure_services; do
        local status=$(systemctl is-active "$svc" 2>/dev/null || echo "inactive")
        local enabled=$(systemctl is-enabled "$svc" 2>/dev/null || echo "disabled")
        
        if [ "$status" = "active" ] || [ "$enabled" = "enabled" ]; then
            echo -e "${red}  ⚠ $svc is ACTIVE/ENABLED - usually needs disabling${reset}"
        fi
    done
    echo ""
    
    ############################################################################
    # Check systemd unit file syntax before changes
    ############################################################################
    echo -e "${yellow}${bold}[SCORING] Validating Systemd Configuration${reset}"
    
    if systemctl daemon-reload 2>&1 | grep -qi "error\|warning"; then
        echo -e "${red}⚠ systemd configuration has errors${reset}"
        systemctl daemon-reload 2>&1 | head -5
    else
        echo -e "${green}✓ systemd configuration is valid${reset}"
    fi
    echo ""
}

# Run Phase IV scoring checks
check_service_scoring_traps

echo -e "${cyan}${bold}=== SERVICE HARDENING ===${reset}"
echo ""

separator() { echo -e "${blue}────────────────────────────────────────────────────────────${reset}"; }

YN_prompt() {
    local prompt="$1"
    local default="${2:-N}"
    read -rp "$prompt [y/N]: " response
    case "$response" in
        [Yy]) return 0 ;;
        *) return 1 ;;
    esac
}

# Get service status safely
get_service_status() {
    local service="$1"
    if ! systemctl list-unit-files "${service}.service" &>/dev/null 2>&1; then
        echo "not_installed"
        return
    fi
    local is_active=false
    local is_enabled=false
    systemctl is-active --quiet "${service}.service" && is_active=true
    systemctl is-enabled --quiet "${service}.service" && is_enabled=true

    if $is_active && $is_enabled; then
        echo "active_enabled"
    elif $is_active; then
        echo "active_disabled"
    elif $is_enabled; then
        echo "inactive_enabled"
    else
        echo "inactive_disabled"
    fi
}

# Disable service safely
disable_service_safe() {
    local service="$1"
    local severity="${2:-}"
    local auto="${3:-false}"
    
    local status
    status=$(get_service_status "$service")

    if [ "$status" = "not_installed" ]; then
        echo -e "${dim}${service}: Not installed (skipping)${reset}"
        return 0
    fi
    if [ "$status" = "inactive_disabled" ]; then
        echo -e "${dim}${service}: Already disabled${reset}"
        return 0
    fi

    case "$status" in
        "active_enabled") echo -e "${red}⚠ ${service}: RUNNING and ENABLED${reset}" ;;
        "active_disabled") echo -e "${yellow}${service}: Running but not enabled${reset}" ;;
        "inactive_enabled") echo -e "${yellow}${service}: Enabled but not running${reset}" ;;
    esac

    local should_disable=false
    if [ "$auto" = "true" ] || [ "$severity" = "CRITICAL" ]; then
        should_disable=true
        echo -e "  ${red}Auto-disabling ${severity} service${reset}"
    else
        if YN_prompt "  Disable and stop ${service}?"; then
            should_disable=true
        fi
    fi

    if [ "$should_disable" = "true" ]; then
        systemctl stop "${service}.service" &>/dev/null && echo -e "  ${green}✓ Stopped${reset}" || echo -e "  ${yellow}⚠ Could not stop (may already be stopped)${reset}"
        systemctl disable "${service}.service" &>/dev/null && echo -e "  ${green}✓ Disabled${reset}" || echo -e "  ${red}✗ Failed to disable${reset}"
        if [ "$severity" = "CRITICAL" ]; then
            systemctl mask "${service}.service" &>/dev/null
            echo -e "  ${green}✓ Masked (cannot be re-enabled)${reset}"
        fi
        echo "$(date '+%Y-%m-%d %H:%M:%S') - Disabled: $service" >> "${LOGGING_DIR}/services_disabled.txt"
    else
        echo -e "  ${yellow}Skipped${reset}"
    fi
}

# Remove service package if requested
remove_service_package() {
    local service="$1"
    local package="${2:-$service}"
    if YN_prompt "  Also remove package '${package}'?"; then
        apt-get purge -y "$package" &>/dev/null && echo -e "  ${green}✓ Package removed${reset}" || echo -e "  ${yellow}⚠ Could not remove package${reset}"
    fi
}

separator

# CRITICAL services (auto-disable)
CRITICAL_SERVICES=(telnet rsh-server rsh rlogin rexec tftp ftp vsftpd)
for service in "${CRITICAL_SERVICES[@]}"; do
    disable_service_safe "$service" "CRITICAL" "true"
    echo ""
done

separator

# HIGH risk services (prompt)
HIGH_RISK_SERVICES=(nis rpcbind portmap inetd xinetd chargen daytime discard echo time finger talk ntalk)
for service in "${HIGH_RISK_SERVICES[@]}"; do
    disable_service_safe "$service" "HIGH"
    echo ""
done

separator

# MEDIUM optional services
MEDIUM_RISK_SERVICES=(avahi-daemon cups cups-browsed bluetooth smbd nmbd samba nfs-server nfs-kernel-server rpc-statd snmpd snmptrapd)
for service in "${MEDIUM_RISK_SERVICES[@]}"; do
    disable_service_safe "$service" "MEDIUM"
    echo ""
done

separator

# LOW risk database/app services
LOW_RISK_SERVICES=(mysql mysqld mariadb postgresql mongodb redis memcached apache2 nginx dovecot postfix bind9 named)
for service in "${LOW_RISK_SERVICES[@]}"; do
    status=$(get_service_status "$service")
    if [ "$status" != "not_installed" ]; then
        echo -e "${cyan}Found: ${service} (${status})${reset}"
        disable_service_safe "$service" "LOW"
        echo ""
    fi
done

separator

# External list
SERVICES_FILE="${SCRIPT_DIR}/lists/non_critical_services.txt"
if [ -f "$SERVICES_FILE" ]; then
    echo -e "${blue}${bold}Processing Additional Services from List${reset}"
    while IFS= read -r service || [ -n "$service" ]; do
        [ -z "$service" ] && continue
        [[ "$service" =~ ^[[:space:]]*# ]] && continue
        service=$(echo "$service" | tr -d '\r' | xargs)
        [ -z "$service" ] && continue
        disable_service_safe "$service" "MEDIUM"
        echo ""
    done < "$SERVICES_FILE"
    separator
fi

# Enumeration
echo -e "${cyan}${bold}[INFO] Running Service Enumeration${reset}"
running_services=$(systemctl list-units --type=service --state=running --no-pager --no-legend | awk '{print $1}' | sed 's/.service$//')
if [ -n "$running_services" ]; then
    echo "$running_services" | while read -r service; do
        case "$service" in
            systemd-*|dbus|cron|rsyslog|ssh|sshd|networkd|udev|getty*) continue ;; esac
        echo -e "  ${cyan}• ${service}${reset}"
    done
fi

separator

echo -e "${blue}Service Hardening Completed${reset}"
exit 0
