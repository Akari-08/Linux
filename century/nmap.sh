#!/bin/bash
################################################################################
# Century Scripts - Nmap Port Scanner
# Performs local port scanning to identify open ports and services
# Updated with modern nmap flags and best practices
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Nmap Port Scanner${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Verify root access
require_root

################################################################################
# Install Nmap if not present
################################################################################

if ! command_exists nmap; then
    echo -e "${yellow}Nmap not found. Installing...${reset}"
    if YN_prompt "Install nmap package?" Y; then
        logging_command "apt-get update" "Updated package list" "Failed to update packages" "nmap"
        logging_command "apt-get install -y nmap" "Installed nmap successfully" "Failed to install nmap" "nmap"
    else
        echo -e "${red}Cannot proceed without nmap. Exiting.${reset}"
        exit 1
    fi
else
    echo -e "${green}✓ Nmap is already installed${reset}"
    nmap --version | head -2
fi

echo ""
separator

################################################################################
# Quick TCP Port Scan (Common Ports)
################################################################################

echo -e "${blue}${bold}[1/4] Quick TCP Scan - Common Ports${reset}"
echo -e "${cyan}Scanning top 1000 TCP ports on localhost...${reset}"
echo ""

# Modern nmap flags:
# -Pn: Skip host discovery (assume host is up)
# --top-ports 1000: Scan top 1000 most common ports
# -T4: Aggressive timing for faster scans
# --open: Only show open ports
# -oN: Output to normal format file

if logging_command "nmap -Pn --top-ports 1000 -T4 --open localhost -oN ${LOGGING_DIR}/nmap_quick.txt" \
    "Quick scan completed" "Quick scan failed"; then
    
    # Display summary of open ports
    echo ""
    echo -e "${green}Open ports found:${reset}"
    grep "^[0-9]" "${LOGGING_DIR}/nmap_quick.txt" | grep "open" || echo -e "${yellow}No open ports in top 1000${reset}"
fi

echo ""
separator

################################################################################
# Full TCP Port Scan (All Ports)
################################################################################

echo -e "${blue}${bold}[2/4] Full TCP Port Scan - All 65535 Ports${reset}"
echo -e "${cyan}This may take several minutes...${reset}"
echo ""

if YN_prompt "Perform full port scan (all 65535 ports)?" Y; then
    # -p-: Scan all 65535 ports
    # -T4: Aggressive timing
    # --open: Only show open ports
    # -oN: Normal output format
    
    logging_command "nmap -Pn -p- -T4 --open localhost -oN ${LOGGING_DIR}/nmap_full.txt" \
        "Full port scan completed" "Full port scan failed"
    
    echo ""
    echo -e "${green}Full scan results:${reset}"
    grep "^[0-9]" "${LOGGING_DIR}/nmap_full.txt" | grep "open" || echo -e "${yellow}No open ports found${reset}"
else
    echo -e "${yellow}Skipping full port scan${reset}"
fi

echo ""
separator

################################################################################
# Service Version Detection
################################################################################

echo -e "${blue}${bold}[3/4] Service Version Detection${reset}"
echo -e "${cyan}Detecting versions of services on open ports...${reset}"
echo ""

if YN_prompt "Perform service version detection?" Y; then
    # -sV: Service version detection
    # -sC: Default script scanning
    # --version-intensity 5: Medium intensity (0-9 scale)
    # -T4: Aggressive timing
    
    logging_command "nmap -Pn -sV -sC --version-intensity 5 -T4 --top-ports 100 localhost -oN ${LOGGING_DIR}/nmap_services.txt" \
        "Service detection completed" "Service detection failed"
    
    echo ""
    echo -e "${green}Service details:${reset}"
    grep "^[0-9]" "${LOGGING_DIR}/nmap_services.txt" | grep "open" || echo -e "${yellow}No services detected${reset}"
else
    echo -e "${yellow}Skipping service detection${reset}"
fi

echo ""
separator

################################################################################
# Vulnerability Scan (Optional - Can be slow)
################################################################################

echo -e "${blue}${bold}[4/4] Vulnerability Scanning (Optional)${reset}"
echo -e "${cyan}Uses NSE scripts to check for common vulnerabilities${reset}"
echo -e "${yellow}Warning: This scan can take 10+ minutes${reset}"
echo ""

if YN_prompt "Perform vulnerability scan?" N; then
    # --script vuln: Run vulnerability detection scripts
    # -T4: Aggressive timing
    # --top-ports 100: Only scan top 100 ports to save time
    
    echo -e "${blue}Starting vulnerability scan (this will take time)...${reset}"
    logging_command "nmap -Pn --script vuln -T4 --top-ports 100 localhost -oN ${LOGGING_DIR}/nmap_vulns.txt" \
        "Vulnerability scan completed" "Vulnerability scan failed"
    
    echo ""
    echo -e "${green}Vulnerability scan results saved to: ${LOGGING_DIR}/nmap_vulns.txt${reset}"
else
    echo -e "${yellow}Skipping vulnerability scan${reset}"
fi

echo ""
separator

################################################################################
# Summary
################################################################################

echo -e "${green}${bold}Nmap Scanning Complete${reset}"
echo ""
echo -e "${cyan}Results saved to:${reset}"
echo -e "  • ${LOGGING_DIR}/nmap_quick.txt    (Quick scan)"
[ -f "${LOGGING_DIR}/nmap_full.txt" ] && echo -e "  • ${LOGGING_DIR}/nmap_full.txt     (Full port scan)"
[ -f "${LOGGING_DIR}/nmap_services.txt" ] && echo -e "  • ${LOGGING_DIR}/nmap_services.txt (Service versions)"
[ -f "${LOGGING_DIR}/nmap_vulns.txt" ] && echo -e "  • ${LOGGING_DIR}/nmap_vulns.txt    (Vulnerabilities)"

echo ""
echo -e "${yellow}Action Items:${reset}"
echo -e "  1. Review all open ports and verify they are necessary"
echo -e "  2. Disable/block any unexpected open ports"
echo -e "  3. Update services with known vulnerabilities"
echo -e "  4. Configure firewall (UFW) to restrict access"

status_success 17

echo ""
echo -e "${green}✓ Nmap script completed successfully${reset}"

