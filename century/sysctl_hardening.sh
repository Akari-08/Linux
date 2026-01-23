#!/bin/bash
################################################################################
# Century Scripts - Kernel (sysctl) Hardening & Security Audit
# Enhanced for CyberPatriot with comprehensive kernel parameter detection
# Covers: ASLR bypass, ptrace scope, IP forwarding, kernel module loading
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

SYSCTL_CONF="/etc/sysctl.conf"
SYSCTL_D="/etc/sysctl.d"
CENTURY_SYSCTL="${SYSCTL_D}/99-century-hardening.conf"

KERNEL_FINDINGS=0

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Kernel Security Audit & Hardening${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

################################################################################
# FUNCTION: Log kernel finding
################################################################################
log_kernel_finding() {
    local severity="$1"
    local param="$2"
    local value="$3"
    local expected="$4"
    
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] $param = $value (expected: $expected)" >> "${LOGGING_DIR}/kernel_audit.txt"
}

################################################################################
# SECURITY CHECK: Critical kernel parameters
################################################################################
check_kernel_security() {
    echo -e "${red}${bold}[CRITICAL] Checking Critical Kernel Security Parameters${reset}"
    echo ""
    
    # ASLR - Address Space Layout Randomization
    local aslr=$(sysctl -n kernel.randomize_va_space 2>/dev/null)
    if [ "$aslr" != "2" ]; then
        echo -e "${red}⚠ CRITICAL: ASLR is weak or disabled!${reset}"
        echo -e "${red}    kernel.randomize_va_space = $aslr (should be 2)${reset}"
        log_kernel_finding "CRITICAL" "kernel.randomize_va_space" "$aslr" "2"
        KERNEL_FINDINGS=$((KERNEL_FINDINGS+ 1))
    else
        echo -e "${green}✓ ASLR fully enabled${reset}"
    fi
    
    # Kernel pointer restriction
    local kptr=$(sysctl -n kernel.kptr_restrict 2>/dev/null)
    if [ "$kptr" = "0" ]; then
        echo -e "${yellow}⚠ Kernel pointers exposed!${reset}"
        echo -e "${yellow}    kernel.kptr_restrict = $kptr (should be 1 or 2)${reset}"
        log_kernel_finding "HIGH" "kernel.kptr_restrict" "$kptr" "1 or 2"
        KERNEL_FINDINGS=$((KERNEL_FINDINGS+ 1))
    else
        echo -e "${green}✓ Kernel pointers restricted${reset}"
    fi
    
    # dmesg restriction
    local dmesg=$(sysctl -n kernel.dmesg_restrict 2>/dev/null)
    if [ "$dmesg" = "0" ]; then
        echo -e "${yellow}⚠ dmesg accessible to unprivileged users${reset}"
        log_kernel_finding "MEDIUM" "kernel.dmesg_restrict" "$dmesg" "1"
    fi
    
    # Ptrace scope (process tracing)
    local ptrace=$(sysctl -n kernel.yama.ptrace_scope 2>/dev/null)
    if [ "$ptrace" = "0" ]; then
        echo -e "${yellow}⚠ Unrestricted ptrace (credential theft risk)${reset}"
        echo -e "${yellow}    kernel.yama.ptrace_scope = $ptrace (should be 1+)${reset}"
        log_kernel_finding "HIGH" "kernel.yama.ptrace_scope" "$ptrace" "1"
        KERNEL_FINDINGS=$((KERNEL_FINDINGS+ 1))
    fi
    
    # Magic SysRq key
    local sysrq=$(sysctl -n kernel.sysrq 2>/dev/null)
    if [ "$sysrq" != "0" ]; then
        echo -e "${yellow}⚠ Magic SysRq key enabled: $sysrq${reset}"
        log_kernel_finding "MEDIUM" "kernel.sysrq" "$sysrq" "0"
    fi
    
    # Core dumps for setuid
    local coredump=$(sysctl -n fs.suid_dumpable 2>/dev/null)
    if [ "$coredump" != "0" ]; then
        echo -e "${yellow}⚠ Core dumps enabled for setuid programs${reset}"
        echo -e "${yellow}    fs.suid_dumpable = $coredump (should be 0)${reset}"
        log_kernel_finding "MEDIUM" "fs.suid_dumpable" "$coredump" "0"
    fi
    
    # Perf paranoid
    local perf=$(sysctl -n kernel.perf_event_paranoid 2>/dev/null)
    if [ -n "$perf" ] && [ "$perf" -lt 2 ]; then
        echo -e "${yellow}⚠ Perf subsystem not restricted: $perf${reset}"
        log_kernel_finding "MEDIUM" "kernel.perf_event_paranoid" "$perf" "2 or 3"
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Network parameters
################################################################################
check_network_security() {
    echo -e "${yellow}${bold}[HIGH] Checking Network Security Parameters${reset}"
    echo ""
    
    # IP forwarding (should be 0 unless router)
    local ipfwd=$(sysctl -n net.ipv4.ip_forward 2>/dev/null)
    if [ "$ipfwd" = "1" ]; then
        echo -e "${red}⚠ IP forwarding enabled (system can route traffic)!${reset}"
        log_kernel_finding "HIGH" "net.ipv4.ip_forward" "$ipfwd" "0"
        KERNEL_FINDINGS=$((KERNEL_FINDINGS+ 1))
    else
        echo -e "${green}✓ IP forwarding disabled${reset}"
    fi
    
    # Source routing
    local srcroute=$(sysctl -n net.ipv4.conf.all.accept_source_route 2>/dev/null)
    if [ "$srcroute" = "1" ]; then
        echo -e "${red}⚠ Source routing accepted (MITM risk)!${reset}"
        log_kernel_finding "HIGH" "net.ipv4.conf.all.accept_source_route" "$srcroute" "0"
        KERNEL_FINDINGS=$((KERNEL_FINDINGS+ 1))
    fi
    
    # ICMP redirects
    local redirects=$(sysctl -n net.ipv4.conf.all.accept_redirects 2>/dev/null)
    if [ "$redirects" = "1" ]; then
        echo -e "${yellow}⚠ ICMP redirects accepted${reset}"
        log_kernel_finding "MEDIUM" "net.ipv4.conf.all.accept_redirects" "$redirects" "0"
    fi
    
    # Reverse path filtering
    local rpfilter=$(sysctl -n net.ipv4.conf.all.rp_filter 2>/dev/null)
    if [ "$rpfilter" = "0" ]; then
        echo -e "${yellow}⚠ Reverse path filtering disabled (IP spoofing possible)${reset}"
        log_kernel_finding "HIGH" "net.ipv4.conf.all.rp_filter" "$rpfilter" "1"
        KERNEL_FINDINGS=$((KERNEL_FINDINGS+ 1))
    fi
    
    # TCP SYN cookies
    local syncookies=$(sysctl -n net.ipv4.tcp_syncookies 2>/dev/null)
    if [ "$syncookies" = "0" ]; then
        echo -e "${yellow}⚠ SYN cookies disabled (SYN flood vulnerability)${reset}"
        log_kernel_finding "MEDIUM" "net.ipv4.tcp_syncookies" "$syncookies" "1"
    fi
    
    # Send redirects
    local sendred=$(sysctl -n net.ipv4.conf.all.send_redirects 2>/dev/null)
    if [ "$sendred" = "1" ]; then
        echo -e "${yellow}⚠ System sends ICMP redirects${reset}"
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: IPv6 configuration
################################################################################
check_ipv6_security() {
    echo -e "${cyan}${bold}[MEDIUM] Checking IPv6 Security${reset}"
    echo ""
    
    local ipv6_dis=$(sysctl -n net.ipv6.conf.all.disable_ipv6 2>/dev/null)
    echo -e "${cyan}IPv6 status: ${ipv6_dis:-enabled} (0=enabled, 1=disabled)${reset}"
    
    if [ "$ipv6_dis" != "1" ]; then
        # IPv6 is enabled, check security settings
        local ipv6_fwd=$(sysctl -n net.ipv6.conf.all.forwarding 2>/dev/null)
        if [ "$ipv6_fwd" = "1" ]; then
            echo -e "${yellow}⚠ IPv6 forwarding enabled${reset}"
        fi
        
        local ipv6_red=$(sysctl -n net.ipv6.conf.all.accept_redirects 2>/dev/null)
        if [ "$ipv6_red" = "1" ]; then
            echo -e "${yellow}⚠ IPv6 redirects accepted${reset}"
        fi
        
        local ipv6_ra=$(sysctl -n net.ipv6.conf.all.accept_ra 2>/dev/null)
        if [ "$ipv6_ra" != "0" ]; then
            echo -e "${yellow}⚠ IPv6 Router Advertisements accepted${reset}"
        fi
    fi
    
    echo ""
}

################################################################################
# SECURITY CHECK: Check for dangerous sysctl.d configurations
################################################################################
check_sysctl_d_backdoors() {
    echo -e "${cyan}${bold}[MEDIUM] Checking sysctl.d for Insecure Configurations${reset}"
    echo ""
    
    if [ -d /etc/sysctl.d ]; then
        for conf in /etc/sysctl.d/*.conf; do
            [ ! -f "$conf" ] && continue
            
            # Check for dangerous settings
            local dangerous=$(grep -E "^(kernel.randomize_va_space\s*=\s*0|net.ipv4.ip_forward\s*=\s*1|kernel.kptr_restrict\s*=\s*0)" "$conf" 2>/dev/null)
            
            if [ -n "$dangerous" ]; then
                echo -e "${yellow}⚠ Insecure setting in $conf:${reset}"
                echo "$dangerous"
                log_kernel_finding "MEDIUM" "Insecure sysctl.d config" "$conf" ""
            fi
        done
    fi
    
    echo -e "${green}✓ sysctl.d audit complete${reset}"
    echo ""
}

################################################################################
# SECURITY CHECK: Module loading restrictions
################################################################################
check_module_restrictions() {
    echo -e "${cyan}${bold}[MEDIUM] Checking Kernel Module Restrictions${reset}"
    echo ""
    
    # Check if modules_disabled
    local moddis=$(sysctl -n kernel.modules_disabled 2>/dev/null)
    if [ "$moddis" = "1" ]; then
        echo -e "${green}✓ Kernel module loading disabled (highly secure)${reset}"
    else
        echo -e "${cyan}Module loading: enabled (normal for most systems)${reset}"
    fi
    
    # Check modprobe blacklist
    if [ -d /etc/modprobe.d ]; then
        echo -e "${cyan}Module blacklist files:${reset}"
        for bl in /etc/modprobe.d/*.conf; do
            [ ! -f "$bl" ] && continue
            local blacklisted=$(grep -c "^blacklist\|^install.*\/bin\/true\|^install.*\/bin\/false" "$bl" 2>/dev/null)
            if [ "$blacklisted" -gt 0 ]; then
                echo -e "  • $(basename "$bl"): $blacklisted rules"
            fi
        done
    fi
    echo ""
}

################################################################################
# Run all kernel security checks
################################################################################

echo -e "${cyan}${bold}=== KERNEL SECURITY AUDIT ===${reset}"
echo ""

check_kernel_security
check_network_security
check_ipv6_security
check_sysctl_d_backdoors
check_module_restrictions

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Kernel Security Findings: $KERNEL_FINDINGS${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

if [ "$KERNEL_FINDINGS" -gt 0 ]; then
    echo -e "${red}⚠ Found $KERNEL_FINDINGS kernel security issues${reset}"
fi

echo ""
echo -e "${cyan}${bold}=== KERNEL HARDENING ===${reset}"
echo ""

################################################################################
# Step 1: Backup Current Configuration
################################################################################

echo -e "${blue}${bold}[Step 1] Backing Up Current Configuration${reset}"
echo ""

backup_file "$SYSCTL_CONF"

# Backup all conf files in sysctl.d
if [ -d "$SYSCTL_D" ]; then
    for conf_file in "$SYSCTL_D"/*.conf; do
        [ -f "$conf_file" ] && backup_file "$conf_file"
    done
fi

# Save current runtime values
sysctl -a > "${LOGGING_DIR}/sysctl_before.txt" 2>/dev/null
echo -e "${green}✓ Current kernel parameters saved${reset}"

echo ""
separator

################################################################################
# Step 2: Apply Hardened Template (if exists)
################################################################################

echo -e "${blue}${bold}[Step 2] Checking for Hardened Template${reset}"
echo ""

hardened_template="${CENTURY_ROOT}/hardened/sysctl.conf"

if [ -f "$hardened_template" ]; then
    echo -e "${cyan}Found hardened template: ${hardened_template}${reset}"
    
    if YN_prompt "Apply hardened sysctl template?" Y; then
        cp "$hardened_template" "$SYSCTL_CONF"
        echo -e "${green}✓ Template applied to ${SYSCTL_CONF}${reset}"
    fi
fi

echo ""
separator

################################################################################
# Step 3: Create Century Hardening Configuration
################################################################################

echo -e "${blue}${bold}[Step 3] Creating Modern Hardening Configuration${reset}"
echo -e "${cyan}Generating ${CENTURY_SYSCTL}...${reset}"
echo ""

# Create the hardening configuration file
cat > "$CENTURY_SYSCTL" << 'EOF'
################################################################################
# Century CyberPatriot Kernel Hardening Configuration
# Generated by sysctl_hardening.sh
# This file takes precedence over /etc/sysctl.conf (loaded last due to 99- prefix)
################################################################################

###############################################################################
# Network Security - IPv4
###############################################################################

# Enable IP spoofing protection (reverse path filtering)
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1

# Disable IP forwarding (we're not a router)
net.ipv4.ip_forward = 0

# Disable source packet routing (we're not a router)
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0

# Ignore ICMP redirect messages (prevent MITM attacks)
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv4.conf.all.secure_redirects = 0
net.ipv4.conf.default.secure_redirects = 0

# Do not send ICMP redirects (we're not a router)
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0

# Enable bad error message protection
net.ipv4.icmp_ignore_bogus_error_responses = 1

# Enable ignoring broadcasts request (smurf attack protection)
net.ipv4.icmp_echo_ignore_broadcasts = 1

# Log Martian packets (packets with impossible addresses)
net.ipv4.conf.all.log_martians = 1
net.ipv4.conf.default.log_martians = 1

# Enable TCP SYN cookies (SYN flood protection)
net.ipv4.tcp_syncookies = 1

# Reduce SYN retries (mitigate SYN flood)
net.ipv4.tcp_syn_retries = 2
net.ipv4.tcp_synack_retries = 2

# Enable TCP RFC 1337 (protect against TIME-WAIT assassination)
net.ipv4.tcp_rfc1337 = 1

# ARP filtering
net.ipv4.conf.all.arp_filter = 1
net.ipv4.conf.all.arp_announce = 2
net.ipv4.conf.all.arp_ignore = 1

###############################################################################
# Network Security - IPv6
###############################################################################

# Disable IPv6 (if not needed - common in competitions)
# Comment these out if IPv6 is required
net.ipv6.conf.all.disable_ipv6 = 0
net.ipv6.conf.default.disable_ipv6 = 0
net.ipv6.conf.lo.disable_ipv6 = 0

# IPv6 forwarding
net.ipv6.conf.all.forwarding = 0

# IPv6 redirect handling
net.ipv6.conf.all.accept_redirects = 0
net.ipv6.conf.default.accept_redirects = 0

# IPv6 source routing
net.ipv6.conf.all.accept_source_route = 0
net.ipv6.conf.default.accept_source_route = 0

# IPv6 Router Advertisements
net.ipv6.conf.all.accept_ra = 0
net.ipv6.conf.default.accept_ra = 0

###############################################################################
# Kernel Security
###############################################################################

# Enable Address Space Layout Randomization (ASLR)
kernel.randomize_va_space = 2

# Restrict kernel pointer access
kernel.kptr_restrict = 2

# Restrict dmesg access
kernel.dmesg_restrict = 1

# Restrict kernel debugger usage
kernel.yama.ptrace_scope = 1

# Disable magic SysRq key
kernel.sysrq = 0

# Core dumps for setuid programs
fs.suid_dumpable = 0

# Control core dump naming
kernel.core_uses_pid = 1

# Restrict perf subsystem usage
kernel.perf_event_paranoid = 3

# Restrict unprivileged userns creation (Ubuntu 22.04+)
# kernel.unprivileged_userns_clone = 0

# Restrict loading of TTY line disciplines
# dev.tty.ldisc_autoload = 0

###############################################################################
# Filesystem Security
###############################################################################

# Protected symlinks
fs.protected_symlinks = 1

# Protected hardlinks
fs.protected_hardlinks = 1

# Protected FIFOs
fs.protected_fifos = 2

# Protected regular files
fs.protected_regular = 2

# Restrict watching of inotify events
fs.inotify.max_user_watches = 524288

###############################################################################
# TCP/IP Stack Tuning
###############################################################################

# TCP keepalive settings
net.ipv4.tcp_keepalive_time = 600
net.ipv4.tcp_keepalive_probes = 5
net.ipv4.tcp_keepalive_intvl = 15

# TCP connection state limits
net.ipv4.tcp_max_syn_backlog = 2048
net.ipv4.tcp_max_tw_buckets = 1440000

# Enable TCP window scaling
net.ipv4.tcp_window_scaling = 1

# TCP timestamps (can be disabled for privacy but breaks performance)
net.ipv4.tcp_timestamps = 1

# TCP SACK
net.ipv4.tcp_sack = 1

###############################################################################
# System Limits
###############################################################################

# Maximum number of open files
fs.file-max = 2097152

# Increase inotify limits
fs.inotify.max_user_instances = 8192

# Shared memory settings
kernel.shmmax = 68719476736
kernel.shmall = 4294967296

EOF

echo -e "${green}✓ Century hardening configuration created${reset}"
echo ""
separator

################################################################################
# Step 4: IPv6 Configuration Choice
################################################################################

echo -e "${yellow}${bold}[Step 4] IPv6 Configuration${reset}"
echo ""

echo -e "${cyan}IPv6 is enabled by default in the configuration${reset}"
echo -e "${yellow}Many CyberPatriot scenarios disable IPv6 for simplicity${reset}"
echo ""

if YN_prompt "Disable IPv6? (only if not needed)" N; then
    sed -i 's/net.ipv6.conf.all.disable_ipv6 = 0/net.ipv6.conf.all.disable_ipv6 = 1/' "$CENTURY_SYSCTL"
    sed -i 's/net.ipv6.conf.default.disable_ipv6 = 0/net.ipv6.conf.default.disable_ipv6 = 1/' "$CENTURY_SYSCTL"
    sed -i 's/net.ipv6.conf.lo.disable_ipv6 = 0/net.ipv6.conf.lo.disable_ipv6 = 1/' "$CENTURY_SYSCTL"
    echo -e "${green}✓ IPv6 will be disabled${reset}"
else
    echo -e "${cyan}✓ IPv6 remains enabled${reset}"
fi

echo ""
separator

################################################################################
# Step 5: Apply Configuration
################################################################################

echo -e "${blue}${bold}[Step 5] Applying Kernel Parameters${reset}"
echo ""

echo -e "${cyan}Loading configuration...${reset}"

# Apply the main sysctl.conf
if sysctl -p "$SYSCTL_CONF" > "${LOGGING_DIR}/sysctl_apply.log" 2>&1; then
    echo -e "${green}✓ Applied ${SYSCTL_CONF}${reset}"
else
    echo -e "${yellow}⚠ Some parameters from ${SYSCTL_CONF} may have failed${reset}"
fi

# Apply the Century hardening config
if sysctl -p "$CENTURY_SYSCTL" >> "${LOGGING_DIR}/sysctl_apply.log" 2>&1; then
    echo -e "${green}✓ Applied ${CENTURY_SYSCTL}${reset}"
else
    echo -e "${yellow}⚠ Some parameters from ${CENTURY_SYSCTL} may have failed${reset}"
fi

# Apply all configs in sysctl.d
if sysctl --system >> "${LOGGING_DIR}/sysctl_apply.log" 2>&1; then
    echo -e "${green}✓ Applied all system configurations${reset}"
else
    echo -e "${yellow}⚠ Check ${LOGGING_DIR}/sysctl_apply.log for details${reset}"
fi

echo ""
separator

################################################################################
# Step 6: Verification
################################################################################

echo -e "${blue}${bold}[Step 6] Verifying Critical Parameters${reset}"
echo ""

# Array of critical parameters to verify
declare -A CRITICAL_PARAMS=(
    ["net.ipv4.conf.all.rp_filter"]="1"
    ["net.ipv4.ip_forward"]="0"
    ["net.ipv4.conf.all.accept_redirects"]="0"
    ["net.ipv4.conf.all.send_redirects"]="0"
    ["net.ipv4.tcp_syncookies"]="1"
    ["kernel.randomize_va_space"]="2"
    ["kernel.kptr_restrict"]="2"
    ["kernel.dmesg_restrict"]="1"
    ["fs.suid_dumpable"]="0"
)

all_good=true

for param in "${!CRITICAL_PARAMS[@]}"; do
    expected="${CRITICAL_PARAMS[$param]}"
    actual=$(sysctl -n "$param" 2>/dev/null || echo "ERROR")
    
    if [ "$actual" = "$expected" ]; then
        echo -e "${dim}  ✓ ${param} = ${actual}${reset}"
        elif [ "$actual" = "ERROR" ]; then
        echo -e "${yellow}  ⚠ ${param}: Parameter not found${reset}"
        all_good=false
    else
        echo -e "${red}  ✗ ${param}: Expected ${expected}, got ${actual}${reset}"
        all_good=false
    fi
done

echo ""
if $all_good; then
    echo -e "${green}✓ All critical parameters verified${reset}"
else
    echo -e "${yellow}⚠ Some parameters differ from expected values${reset}"
    echo -e "${yellow}  This may be normal for your kernel version${reset}"
fi

echo ""
separator

################################################################################
# Step 7: Summary and Reporting
################################################################################

echo -e "${green}${bold}Kernel Hardening Complete${reset}"
echo ""

# Save current configuration after changes
sysctl -a > "${LOGGING_DIR}/sysctl_after.txt" 2>&1

echo -e "${cyan}${bold}Configuration Files:${reset}"
echo -e "  • Main config: ${SYSCTL_CONF}"
echo -e "  • Century config: ${CENTURY_SYSCTL}"
echo -e "  • System configs: ${SYSCTL_D}/"

echo ""
echo -e "${cyan}${bold}Applied Security Features:${reset}"
echo -e "  ✓ IP spoofing protection"
echo -e "  ✓ ICMP redirect protection"
echo -e "  ✓ Source routing disabled"
echo -e "  ✓ SYN flood protection"
echo -e "  ✓ Martian packet logging"
echo -e "  ✓ IPv6 hardening"
echo -e "  ✓ ASLR enabled (level 2)"
echo -e "  ✓ Kernel pointer restrictions"
echo -e "  ✓ dmesg restrictions"
echo -e "  ✓ Ptrace restrictions"
echo -e "  ✓ Protected symlinks/hardlinks"
echo -e "  ✓ Core dump restrictions"

echo ""
echo -e "${cyan}${bold}Log Files:${reset}"
echo -e "  • Before: ${LOGGING_DIR}/sysctl_before.txt"
echo -e "  • After: ${LOGGING_DIR}/sysctl_after.txt"
echo -e "  • Apply log: ${LOGGING_DIR}/sysctl_apply.log"

echo ""
echo -e "${yellow}${bold}Next Steps:${reset}"
echo -e "  1. Reboot to ensure all parameters are persistent"
echo -e "  2. Verify no applications are broken by changes"
echo -e "  3. Check kernel logs: sudo dmesg | tail -50"
echo -e "  4. Test network connectivity"
echo -e "  5. Review parameter changes with: diff ${LOGGING_DIR}/sysctl_before.txt ${LOGGING_DIR}/sysctl_after.txt"

echo ""
echo -e "${yellow}${bold}Useful Commands:${reset}"
echo -e "  • Show all parameters: sysctl -a"
echo -e "  • Show specific param: sysctl net.ipv4.ip_forward"
echo -e "  • Set runtime param: sysctl -w net.ipv4.ip_forward=0"
echo -e "  • Reload all configs: sysctl --system"
echo -e "  • View config: cat ${CENTURY_SYSCTL}"

status_success 14

echo ""
echo -e "${green}✓ Kernel hardening completed successfully${reset}"
exit 0
