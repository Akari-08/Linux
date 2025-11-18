#!/bin/bash
################################################################################
# Century Scripts - Comprehensive Rootkit and Malware Detection
# Optimized for CyberPatriot with multiple scanning engines
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Rootkit & Malware Detection${reset}"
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
# Install Security Tools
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
    else
        echo -e "${red}Cannot proceed without security tools${reset}"
        exit 1
    fi
fi

separator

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
