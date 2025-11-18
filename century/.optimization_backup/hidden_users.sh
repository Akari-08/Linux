#!/bin/bash
################################################################################
# Century Scripts - Hidden User Detection and Removal
# Comprehensive user account auditing for CyberPatriot competitions
# Detects and removes unauthorized accounts, especially hidden root accounts
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Hidden User Detection${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Backup critical files before modifications
echo -e "${cyan}Creating backups of critical user files...${reset}"
backup_file "/etc/passwd"
backup_file "/etc/shadow"
backup_file "/etc/group"
echo ""

################################################################################
# Check 1: Hidden Root Accounts (UID 0 but not named 'root')
################################################################################

echo -e "${red}${bold}[CRITICAL] Checking for Hidden Root Accounts (UID 0)${reset}"
echo -e "${cyan}Searching for accounts with UID 0 that are not 'root'...${reset}"
echo ""

hidden_root_users=$(awk -F":" '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)

if [ -n "$hidden_root_users" ]; then
    echo -e "${red}⚠ CRITICAL: Found hidden root accounts!${reset}"
    echo "$hidden_root_users" | while read -r user; do
        echo -e "${red}  • ${user} (UID=0)${reset}"
    done
    echo ""
    
    echo "$hidden_root_users" > "${LOGGING_DIR}/hidden_root_accounts.txt"
    
    if YN_prompt "Remove these hidden root accounts?" Y; then
        echo "$hidden_root_users" | while read -r user; do
            [ -z "$user" ] && continue
            
            echo -e "${blue}Processing user: ${user}${reset}"
            
            # First, change UID to prevent issues during deletion
            new_uid=$((RANDOM % 2000 + 3000))
            echo -e "  ${cyan}Changing UID from 0 to ${new_uid}...${reset}"
            
            if usermod -u "$new_uid" "$user" 2>/dev/null; then
                echo -e "  ${green}✓ UID changed${reset}"
            else
                echo -e "  ${yellow}⚠ Could not change UID (continuing with removal)${reset}"
            fi
            
            # Remove the user
            echo -e "  ${blue}Removing user ${user}...${reset}"
            if userdel -r "$user" 2>/dev/null; then
                echo -e "  ${green}✓ User ${user} removed successfully${reset}"
                echo "Removed hidden root: $user" >> "${LOGGING_DIR}/users_removed.txt"
            else
                # Try force removal
                if userdel -f "$user" 2>/dev/null; then
                    echo -e "  ${green}✓ User ${user} forcibly removed${reset}"
                    echo "Force removed hidden root: $user" >> "${LOGGING_DIR}/users_removed.txt"
                else
                    echo -e "  ${red}✗ Failed to remove ${user}${reset}"
                fi
            fi
            
            separator
        done
    else
        echo -e "${yellow}Skipping hidden root account removal${reset}"
    fi
else
    echo -e "${green}✓ No hidden root accounts found${reset}"
fi

echo ""
separator

################################################################################
# Check 2: Users with Empty Passwords (CRITICAL)
################################################################################

echo -e "${red}${bold}[CRITICAL] Checking for Users with Empty Passwords${reset}"
echo -e "${cyan}Accounts with empty passwords are a major security risk...${reset}"
echo ""

empty_pass_users=$(awk -F: '($2 == "" || $2 == "!" || $2 == "*") {print $1 ":" $2}' /etc/shadow 2>/dev/null)

if [ -n "$empty_pass_users" ]; then
    echo -e "${red}⚠ WARNING: Found users with empty or disabled passwords!${reset}"
    echo "$empty_pass_users" | while IFS=: read -r user pass_field; do
        case "$pass_field" in
            "") echo -e "  ${red}• ${user} - EMPTY PASSWORD${reset}" ;;
            "!") echo -e "  ${yellow}• ${user} - Locked (no password set)${reset}" ;;
            "*") echo -e "  ${yellow}• ${user} - Disabled login${reset}" ;;
        esac
    done
    echo ""
    
    echo "$empty_pass_users" > "${LOGGING_DIR}/empty_password_users.txt"
    
    if YN_prompt "Lock accounts with empty passwords?" Y; then
        echo "$empty_pass_users" | while IFS=: read -r user pass_field; do
            [ -z "$user" ] && continue
            
            # Only lock if truly empty (not already locked)
            if [ "$pass_field" = "" ]; then
                if passwd -l "$user" 2>/dev/null; then
                    echo -e "${green}✓ Locked user: ${user}${reset}"
                    echo "Locked empty password account: $user" >> "${LOGGING_DIR}/users_locked.txt"
                else
                    echo -e "${red}✗ Failed to lock: ${user}${reset}"
                fi
            fi
        done
    else
        echo -e "${yellow}Skipped locking accounts${reset}"
    fi
else
    echo -e "${green}✓ No users with empty passwords found${reset}"
fi

echo ""
separator

################################################################################
# Check 3: Duplicate UIDs (HIGH)
################################################################################

echo -e "${yellow}${bold}[HIGH] Checking for Duplicate UIDs${reset}"
echo -e "${cyan}Multiple users sharing the same UID can cause security issues...${reset}"
echo ""

duplicate_uids=$(awk -F: '{print $3}' /etc/passwd | sort | uniq -d)

if [ -n "$duplicate_uids" ]; then
    echo -e "${red}⚠ WARNING: Found duplicate UIDs!${reset}"
    for uid in $duplicate_uids; do
        echo -e "${yellow}UID ${uid} is used by:${reset}"
        awk -F: -v uid="$uid" '$3 == uid {print "  • " $1 " (" $5 ")"}' /etc/passwd
    done
    echo ""
    
    {
        echo "Duplicate UIDs Report"
        echo "Generated: $(date)"
        echo ""
        for uid in $duplicate_uids; do
            echo "UID $uid:"
            awk -F: -v uid="$uid" '$3 == uid {print "  " $1}' /etc/passwd
        done
    } > "${LOGGING_DIR}/duplicate_uids.txt"
    
    echo -e "${cyan}Details saved to: ${LOGGING_DIR}/duplicate_uids.txt${reset}"
    echo -e "${yellow}Manual review recommended to resolve UID conflicts${reset}"
else
    echo -e "${green}✓ No duplicate UIDs found${reset}"
fi

echo ""
separator

################################################################################
# Check 4: Duplicate Usernames (HIGH)
################################################################################

echo -e "${yellow}${bold}[HIGH] Checking for Duplicate Usernames${reset}"
echo ""

duplicate_users=$(awk -F: '{print $1}' /etc/passwd | sort | uniq -d)

if [ -n "$duplicate_users" ]; then
    echo -e "${red}⚠ WARNING: Found duplicate usernames!${reset}"
    echo "$duplicate_users" | while read -r user; do
        echo -e "  ${red}• ${user}${reset}"
    done
    echo ""
    
    echo "$duplicate_users" > "${LOGGING_DIR}/duplicate_usernames.txt"
    echo -e "${cyan}Details saved to: ${LOGGING_DIR}/duplicate_usernames.txt${reset}"
    echo -e "${yellow}Manual review required - duplicate usernames must be resolved${reset}"
else
    echo -e "${green}✓ No duplicate usernames found${reset}"
fi

echo ""
separator

################################################################################
# Check 5: Users with Unusual/Suspicious Shells (MEDIUM)
################################################################################

echo -e "${yellow}${bold}[MEDIUM] Checking for Unusual Login Shells${reset}"
echo -e "${cyan}Non-standard shells may indicate backdoors or unauthorized access...${reset}"
echo ""

# Standard shells (safe)
unusual_shells=$(awk -F: '
    $7 !~ /\/(bash|sh|dash|zsh|fish|ksh|tcsh|csh|nologin|false|sync)$/ && 
    $7 != "" && 
    $3 >= 1000
    {print $1 ":" $7}
' /etc/passwd)

if [ -n "$unusual_shells" ]; then
    echo -e "${yellow}⚠ Found users with unusual shells:${reset}"
    echo "$unusual_shells" | while IFS=: read -r user shell; do
        echo -e "  ${yellow}• ${user}: ${shell}${reset}"
    done
    echo ""
    
    echo "$unusual_shells" > "${LOGGING_DIR}/unusual_shells.txt"
    echo -e "${cyan}Details saved to: ${LOGGING_DIR}/unusual_shells.txt${reset}"
    echo -e "${yellow}Review these shells - they may be legitimate or malicious${reset}"
else
    echo -e "${green}✓ All user shells appear standard${reset}"
fi

echo ""
separator

################################################################################
# Check 6: Users with Suspicious Home Directories (MEDIUM)
################################################################################

echo -e "${yellow}${bold}[MEDIUM] Checking for Suspicious Home Directories${reset}"
echo ""

suspicious_homes=$(awk -F: '
    $3 >= 1000 && 
    $6 !~ /^\/home\// && 
    $6 != "/root" && 
    $6 != "" &&
    $7 !~ /nologin|false/
    {print $1 ":" $6}
' /etc/passwd)

if [ -n "$suspicious_homes" ]; then
    echo -e "${yellow}⚠ Found users with unusual home directories:${reset}"
    echo "$suspicious_homes" | while IFS=: read -r user home; do
        echo -e "  ${yellow}• ${user}: ${home}${reset}"
    done
    echo ""
    
    echo "$suspicious_homes" > "${LOGGING_DIR}/suspicious_home_dirs.txt"
    echo -e "${cyan}Details saved to: ${LOGGING_DIR}/suspicious_home_dirs.txt${reset}"
else
    echo -e "${green}✓ All home directories appear normal${reset}"
fi

echo ""
separator

################################################################################
# Check 7: Users Without Home Directories (LOW)
################################################################################

echo -e "${cyan}${bold}[INFO] Checking for Users Without Home Directories${reset}"
echo ""

missing_homes=$(awk -F: '$3 >= 1000 && $7 !~ /nologin|false/ {print $1 ":" $6}' /etc/passwd | \
    while IFS=: read -r user home; do
        if [ ! -d "$home" ]; then
            echo "$user:$home"
        fi
    done)

if [ -n "$missing_homes" ]; then
    echo -e "${yellow}⚠ Found users without home directories:${reset}"
    echo "$missing_homes" | while IFS=: read -r user home; do
        echo -e "  ${yellow}• ${user}: ${home} (missing)${reset}"
    done
    echo ""
else
    echo -e "${green}✓ All user home directories exist${reset}"
fi

echo ""
separator

################################################################################
# Summary Report
################################################################################

echo -e "${green}${bold}User Audit Complete${reset}"
echo ""
echo -e "${cyan}Reports generated in: ${LOGGING_DIR}/${reset}"
[ -f "${LOGGING_DIR}/hidden_root_accounts.txt" ] && echo -e "  • hidden_root_accounts.txt"
[ -f "${LOGGING_DIR}/users_removed.txt" ] && echo -e "  • users_removed.txt"
[ -f "${LOGGING_DIR}/users_locked.txt" ] && echo -e "  • users_locked.txt"
[ -f "${LOGGING_DIR}/empty_password_users.txt" ] && echo -e "  • empty_password_users.txt"
[ -f "${LOGGING_DIR}/duplicate_uids.txt" ] && echo -e "  • duplicate_uids.txt"
[ -f "${LOGGING_DIR}/duplicate_usernames.txt" ] && echo -e "  • duplicate_usernames.txt"
[ -f "${LOGGING_DIR}/unusual_shells.txt" ] && echo -e "  • unusual_shells.txt"
[ -f "${LOGGING_DIR}/suspicious_home_dirs.txt" ] && echo -e "  • suspicious_home_dirs.txt"

echo ""
echo -e "${yellow}Next Steps:${reset}"
echo -e "  1. Review all generated reports in ${LOGGING_DIR}/"
echo -e "  2. Set strong passwords for all legitimate users"
echo -e "  3. Remove or disable any unauthorized accounts"
echo -e "  4. Check /etc/sudoers for unauthorized sudo access"
echo -e "  5. Review /var/log/auth.log for suspicious login attempts"

status_success 5

echo ""
echo -e "${green}✓ Hidden user detection completed successfully${reset}"

