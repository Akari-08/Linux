#!/bin/bash
################################################################################
# Century Scripts - Group Management and Auditing
# Enhanced for CyberPatriot with comprehensive group security checks
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Group Management${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Backup group files
echo -e "${cyan}Creating backups...${reset}"
backup_file "/etc/group"
backup_file "/etc/gshadow"
echo ""

separator

################################################################################
# Display All Regular Groups (GID >= 1000)
################################################################################

echo -e "${cyan}${bold}Regular Groups (GID >= 1000):${reset}"
echo ""
echo -e "${cyan}$(printf '%-20s %-8s %s' 'Group Name' 'GID' 'Members')${reset}"
echo -e "${dim}────────────────────────────────────────────────────${reset}"

awk -F: '$3 >= 1000 && $1 != "nogroup" && $1 != "nobody" {
    printf "%-20s %-8s %s\n", $1, $3, $4
}' /etc/group | sort -t: -k2 -n

echo ""
total_groups=$(awk -F: '$3 >= 1000 && $1 != "nogroup" && $1 != "nobody" {count++} END {print count}' /etc/group)
echo -e "${cyan}Total regular groups: ${total_groups}${reset}"

separator

################################################################################
# Check for Suspicious Group Memberships
################################################################################

echo -e "${yellow}${bold}Checking Privileged Group Memberships:${reset}"
echo ""

# Important privileged groups to audit
declare -A PRIVILEGED_GROUPS=(
    ["sudo"]="Full system administration privileges"
    ["admin"]="Administrative privileges"
    ["root"]="Root group membership"
    ["wheel"]="Administrative group (Red Hat style)"
    ["adm"]="System log reading access"
    ["disk"]="Raw disk access"
    ["shadow"]="Password file access"
    ["staff"]="Additional privileges"
)

for group in "${!PRIVILEGED_GROUPS[@]}"; do
    if getent group "$group" &>/dev/null; then
        members=$(getent group "$group" | cut -d: -f4)
        if [ -n "$members" ]; then
            echo -e "${yellow}⚠ Group '${group}': ${PRIVILEGED_GROUPS[$group]}${reset}"
            echo -e "${cyan}  Members: ${members}${reset}"
            echo ""
        fi
    fi
done

separator

################################################################################
# Check for Groups with Duplicate GIDs
################################################################################

echo -e "${yellow}${bold}Checking for Duplicate Group IDs:${reset}"
echo ""

duplicate_gids=$(awk -F: '{print $3}' /etc/group | sort | uniq -d)

if [ -n "$duplicate_gids" ]; then
    echo -e "${red}⚠ Found duplicate GIDs:${reset}"
    echo "$duplicate_gids" | while read -r gid; do
        echo -e "${red}  GID ${gid} used by:${reset}"
        awk -F: -v gid="$gid" '$3 == gid {print "    • " $1}' /etc/group
    done
    echo ""
else
    echo -e "${green}✓ No duplicate GIDs found${reset}"
fi

separator

################################################################################
# Check for Empty Groups
################################################################################

echo -e "${cyan}${bold}Empty Groups (no members):${reset}"
echo ""

empty_groups=$(awk -F: '$4 == "" && $3 >= 1000 {print $1 " (GID: " $3 ")"}' /etc/group)

if [ -n "$empty_groups" ]; then
    echo "$empty_groups" | while read -r group; do
        echo -e "${dim}  • ${group}${reset}"
    done
    echo ""
    echo -e "${cyan}Consider removing unused groups${reset}"
else
    echo -e "${green}✓ All groups have members or are system groups${reset}"
fi

separator

################################################################################
# System Groups Summary
################################################################################

echo -e "${cyan}${bold}System Groups (GID < 1000):${reset}"
echo ""

system_group_count=$(awk -F: '$3 < 1000 {count++} END {print count}' /etc/group)
echo -e "${cyan}Total system groups: ${system_group_count}${reset}"
echo ""

separator

################################################################################
# Interactive Group Management
################################################################################

echo -e "${cyan}${bold}Group Management Options:${reset}"
echo ""

if YN_prompt "View detailed group information?" N; then
    echo ""
    echo -e "${cyan}All groups with members:${reset}"
    echo ""
    
    while IFS=: read -r name _ gid members; do
        if [ -n "$members" ]; then
            printf "${cyan}%-20s${reset} (GID: %-5s) Members: ${yellow}%s${reset}\n" "$name" "$gid" "$members"
        fi
    done < /etc/group
    echo ""
fi

if YN_prompt "Check for users in multiple privileged groups?" N; then
    echo ""
    echo -e "${cyan}Users with multiple privileged group memberships:${reset}"
    echo ""
    
    # Get all users
    all_users=$(awk -F: '$3 >= 1000 && $1 != "nobody" {print $1}' /etc/passwd)
    
    echo "$all_users" | while read -r user; do
        # Get all groups for this user
        user_groups=$(groups "$user" 2>/dev/null | cut -d: -f2 | xargs)
        
        # Count privileged groups
        priv_count=0
        priv_list=""
        
        for priv_group in sudo admin root wheel adm disk shadow; do
            if echo "$user_groups" | grep -wq "$priv_group"; then
                priv_count=$((priv_count + 1))
                priv_list="$priv_list $priv_group"
            fi
        done
        
        if [ $priv_count -gt 1 ]; then
            echo -e "${yellow}  • ${user}:${reset}$priv_list"
        fi
    done
    echo ""
fi

separator

echo ""
echo -e "${cyan}Logs saved to: ${LOGGING_DIR}/${reset}"
echo ""

exit 0

