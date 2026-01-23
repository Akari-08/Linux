#!/bin/bash
################################################################################
# Century Scripts - Comprehensive User Security Auditing
# Consolidated from hidden_users.sh and hidden_users_enhanced.sh
# Optimized for CyberPatriot competitions with enhanced detection and safety
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century User Security Auditing${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""
echo -e "${cyan}Performing comprehensive user account security checks...${reset}"
echo ""

# Backup critical files
echo -e "${cyan}Creating backups...${reset}"
backup_file "/etc/passwd"
backup_file "/etc/shadow"
backup_file "/etc/group"
echo ""

# Initialize counters
FINDINGS_CRITICAL=0
FINDINGS_HIGH=0
FINDINGS_MEDIUM=0
ACTIONS_TAKEN=0

################################################################################
# Function: Remove user safely
################################################################################
remove_user_safe() {
    local username="$1"
    local reason="$2"
    
    echo -e "${blue}Processing user: ${username}${reset}"
    echo -e "  Reason: ${reason}"
    
    # Change UID first to prevent issues
    local new_uid=$((RANDOM % 2000 + 3000))
    echo -e "  ${cyan}Changing UID to ${new_uid}...${reset}"
    
    if usermod -u "$new_uid" "$username" 2>/dev/null; then
        echo -e "  ${green}✓ UID changed${reset}"
    fi
    
    # Remove user with home directory
    echo -e "  ${blue}Removing user...${reset}"
    if userdel -r "$username" 2>/dev/null; then
        echo -e "  ${green}✓ User ${username} removed successfully${reset}"
        echo "$(date '+%Y-%m-%d %H:%M:%S') - Removed: $username - $reason" >> "${LOGGING_DIR}/users_removed.txt"
        ACTIONS_TAKEN=$((ACTIONS_TAKEN+ 1))
        return 0
    else
        # Try force removal
        if userdel -f "$username" 2>/dev/null; then
            echo -e "  ${green}✓ User ${username} forcibly removed${reset}"
            echo "$(date '+%Y-%m-%d %H:%M:%S') - Force removed: $username - $reason" >> "${LOGGING_DIR}/users_removed.txt"
            ACTIONS_TAKEN=$((ACTIONS_TAKEN+ 1))
            return 0
        else
            echo -e "  ${red}✗ Failed to remove ${username}${reset}"
            return 1
        fi
    fi
}

################################################################################
# Function: Lock user account
################################################################################
lock_user_account() {
    local username="$1"
    local reason="$2"
    
    echo -e "  ${blue}Locking account: ${username}${reset}"
    if passwd -l "$username" &>/dev/null; then
        echo -e "  ${green}✓ Account locked${reset}"
        echo "$(date '+%Y-%m-%d %H:%M:%S') - Locked: $username - $reason" >> "${LOGGING_DIR}/users_locked.txt"
        ACTIONS_TAKEN=$((ACTIONS_TAKEN+ 1))
        return 0
    else
        echo -e "  ${red}✗ Failed to lock account${reset}"
        return 1
    fi
}

separator

################################################################################
# Check 1: Hidden Root Accounts (UID 0 but not named 'root') - CRITICAL
################################################################################

echo -e "${red}${bold}[CRITICAL] Checking for Hidden Root Accounts (UID 0)${reset}"
echo -e "${cyan}Accounts with UID 0 have full root privileges...${reset}"
echo ""

hidden_root_users=$(awk -F: '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)

if [ -n "$hidden_root_users" ]; then
    count=$(echo "$hidden_root_users" | wc -l)
    ((FINDINGS_CRITICAL+=$count))
    
    echo -e "${red}⚠ CRITICAL: Found ${count} hidden root account(s)!${reset}"
    echo "$hidden_root_users" | while read -r user; do
        echo -e "${red}  • ${user} (UID=0)${reset}"
    done
    echo ""
    
    if YN_prompt "Remove these hidden root accounts?" Y; then
        echo "$hidden_root_users" | while read -r user; do
            [ -z "$user" ] && continue
            remove_user_safe "$user" "Hidden root account (UID 0)"
            echo ""
        done
    else
        echo -e "${yellow}⚠ WARNING: Keeping hidden root accounts is a major security risk!${reset}"
    fi
else
    echo -e "${green}✓ No hidden root accounts found${reset}"
fi

echo ""
separator

################################################################################
# Check 2: Users with Empty or Locked Passwords - CRITICAL
################################################################################

echo -e "${red}${bold}[CRITICAL] Checking for Password Vulnerabilities${reset}"
echo -e "${cyan}Checking for empty, locked, or invalid passwords...${reset}"
echo ""

# Users with truly empty passwords (immediate login)
empty_pass=$(awk -F: '$2 == "" {print $1}' /etc/shadow 2>/dev/null)
# Users with no password set (! or * - should be checked separately)
no_pass=$(awk -F: '($2 == "!" || $2 == "*") && $1 !~ /^(nobody|_apt|systemd-|messagebus|syslog|uuidd|daemon|bin|sys)/ {print $1 ":" $2}' /etc/shadow 2>/dev/null)

if [ -n "$empty_pass" ]; then
    count=$(echo "$empty_pass" | wc -l)
    ((FINDINGS_CRITICAL+=$count))
    
    echo -e "${red}⚠ CRITICAL: Found ${count} account(s) with EMPTY passwords!${reset}"
    echo "$empty_pass" | while read -r user; do
        echo -e "${red}  • ${user} (can login without password!)${reset}"
    done
    echo ""
    
    if YN_prompt "Lock these accounts immediately?" Y; then
        echo "$empty_pass" | while read -r user; do
            [ -z "$user" ] && continue
            lock_user_account "$user" "Empty password"
        done
    fi
    echo ""
fi

if [ -n "$no_pass" ]; then
    echo -e "${yellow}Found accounts with no password set (locked by default):${reset}"
    echo "$no_pass" | while read -r line; do
        user=$(echo "$line" | cut -d: -f1)
        status=$(echo "$line" | cut -d: -f2)
        echo -e "${yellow}  • ${user} (${status})${reset}"
    done
    echo -e "${cyan}Note: These accounts cannot login (normal for system accounts)${reset}"
    echo ""
fi

if [ -z "$empty_pass" ] && [ -z "$no_pass" ]; then
    echo -e "${green}✓ All accounts have proper password settings${reset}"
fi

separator

################################################################################
# Check 3: Duplicate UIDs - HIGH RISK
################################################################################

echo -e "${red}${bold}[HIGH] Checking for Duplicate UIDs${reset}"
echo -e "${cyan}Multiple users sharing the same UID can cause permission issues...${reset}"
echo ""

duplicate_uids=$(awk -F: '{print $3}' /etc/passwd | sort | uniq -d)

if [ -n "$duplicate_uids" ]; then
    echo -e "${red}⚠ Found duplicate UIDs:${reset}"
    echo "$duplicate_uids" | while read -r uid; do
        [ -z "$uid" ] && continue
        FINDINGS_HIGH=$((FINDINGS_HIGH+ 1))
        echo -e "${red}  UID ${uid} used by:${reset}"
        awk -F: -v uid="$uid" '$3 == uid {print "    • " $1}' /etc/passwd
    done
    echo ""
    echo -e "${yellow}Manual review required - check if these users should share UIDs${reset}"
else
    echo -e "${green}✓ No duplicate UIDs found${reset}"
fi

echo ""
separator

################################################################################
# Check 4: Duplicate Usernames - HIGH RISK
################################################################################

echo -e "${red}${bold}[HIGH] Checking for Duplicate Usernames${reset}"
echo -e "${cyan}Duplicate usernames can cause authentication confusion...${reset}"
echo ""

duplicate_names=$(awk -F: '{print $1}' /etc/passwd | sort | uniq -d)

if [ -n "$duplicate_names" ]; then
    count=$(echo "$duplicate_names" | wc -l)
    ((FINDINGS_HIGH+=$count))
    
    echo -e "${red}⚠ Found ${count} duplicate username(s):${reset}"
    echo "$duplicate_names" | while read -r name; do
        echo -e "${red}  • ${name}${reset}"
        grep "^${name}:" /etc/passwd | while read -r line; do
            echo -e "    $line"
        done
    done
    echo ""
    echo -e "${yellow}Manual review required${reset}"
else
    echo -e "${green}✓ No duplicate usernames found${reset}"
fi

echo ""
separator

################################################################################
# Check 5: Unusual Login Shells - MEDIUM RISK
################################################################################

echo -e "${yellow}${bold}[MEDIUM] Checking for Unusual Login Shells${reset}"
echo -e "${cyan}Non-standard shells might indicate backdoors...${reset}"
echo ""

# Standard shells
standard_shells="/bin/bash /bin/sh /usr/bin/bash /bin/dash /usr/sbin/nologin /bin/false"

unusual_shells=$(awk -F: '{print $7}' /etc/passwd | sort -u | while read -r shell; do
        [ -z "$shell" ] && continue
        if ! echo "$standard_shells" | grep -wq "$shell"; then
            echo "$shell"
        fi
done)

if [ -n "$unusual_shells" ]; then
    echo -e "${yellow}Found unusual shells:${reset}"
    echo "$unusual_shells" | while read -r shell; do
        [ -z "$shell" ] && continue
        FINDINGS_MEDIUM=$((FINDINGS_MEDIUM + 1))
        echo -e "${yellow}  Shell: ${shell}${reset}"
        echo -e "    Users:"
        awk -F: -v shell="$shell" '$7 == shell {print "      • " $1 " (UID " $3 ")"}' /etc/passwd
    done
    echo ""
    echo -e "${cyan}Review these shells - they might be legitimate or backdoors${reset}"
else
    echo -e "${green}✓ All users have standard shells${reset}"
fi

echo ""
separator

################################################################################
# Check 6: Suspicious Home Directories - MEDIUM RISK
################################################################################

echo -e "${yellow}${bold}[MEDIUM] Checking for Suspicious Home Directories${reset}"
echo -e "${cyan}Unusual home directories can indicate compromised accounts...${reset}"
echo ""

suspicious_homes=$(awk -F: '$3 >= 1000 && $6 !~ /^\/home\// && $6 != "/root" && $1 != "nobody" {print $1 ":" $6}' /etc/passwd)

if [ -n "$suspicious_homes" ]; then
    count=$(echo "$suspicious_homes" | wc -l)
    ((FINDINGS_MEDIUM+=$count))
    
    echo -e "${yellow}Found ${count} user(s) with unusual home directories:${reset}"
    echo "$suspicious_homes" | while read -r line; do
        user=$(echo "$line" | cut -d: -f1)
        home=$(echo "$line" | cut -d: -f2)
        echo -e "${yellow}  • ${user}: ${home}${reset}"
    done
    echo ""
    echo -e "${cyan}Review these manually - might be normal for service accounts${reset}"
else
    echo -e "${green}✓ All user home directories are standard${reset}"
fi

echo ""
separator

################################################################################
# Check 7: Missing Home Directories - INFO
################################################################################

echo -e "${cyan}${bold}[INFO] Checking for Missing Home Directories${reset}"
echo -e "${cyan}Users with non-existent home directories...${reset}"
echo ""

missing_homes=0
awk -F: '$3 >= 1000 {print $1 ":" $6}' /etc/passwd | while read -r line; do
    user=$(echo "$line" | cut -d: -f1)
    home=$(echo "$line" | cut -d: -f2)
    
    if [ ! -d "$home" ]; then
        missing_homes=$((missing_homes + 1))
        echo -e "${cyan}  • ${user}: ${home} (does not exist)${reset}"
    fi
done

if [ $missing_homes -eq 0 ]; then
    echo -e "${green}✓ All user home directories exist${reset}"
fi

echo ""
separator

################################################################################
# Check 8: Users Without Password Aging - MEDIUM RISK
################################################################################

echo -e "${yellow}${bold}[MEDIUM] Checking Password Aging Policies${reset}"
echo -e "${cyan}Users without password expiration requirements...${reset}"
echo ""

no_aging=$(awk -F: '$3 >= 1000 && $5 == "" {print $1}' /etc/shadow 2>/dev/null)

if [ -n "$no_aging" ]; then
    count=$(echo "$no_aging" | wc -l)
    ((FINDINGS_MEDIUM+=$count))
    
    echo -e "${yellow}Found ${count} user(s) without password aging:${reset}"
    echo "$no_aging" | while read -r user; do
        echo -e "${yellow}  • ${user}${reset}"
    done
    echo ""
    echo -e "${cyan}Consider running password_policy.sh to enforce aging${reset}"
else
    echo -e "${green}✓ All users have password aging configured${reset}"
fi

echo ""
separator

################################################################################
# Check 9: Authorized Users List (CyberPatriot Specific)
################################################################################

echo -e "${cyan}${bold}[INFO] User Account Summary${reset}"
echo ""

echo -e "${cyan}All regular user accounts (UID >= 1000):${reset}"
awk -F: '$3 >= 1000 && $1 != "nobody" {printf "  • %-20s UID: %-6s Shell: %s\n", $1, $3, $7}' /etc/passwd | sort

echo ""
echo -e "${cyan}Total regular users: $(awk -F: '$3 >= 1000 && $1 != "nobody" {count++} END {print count}' /etc/passwd)${reset}"

echo ""
separator

################################################################################
# Final Summary
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Security Audit Summary${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

echo -e "${red}Critical Findings: ${FINDINGS_CRITICAL}${reset}"
echo -e "${yellow}High Risk Findings: ${FINDINGS_HIGH}${reset}"
echo -e "${yellow}Medium Risk Findings: ${FINDINGS_MEDIUM}${reset}"
echo ""
echo -e "${green}Actions Taken: ${ACTIONS_TAKEN}${reset}"
echo ""

if [ $FINDINGS_CRITICAL -gt 0 ]; then
    echo -e "${red}⚠ CRITICAL issues found! Address immediately!${reset}"
    elif [ $FINDINGS_HIGH -gt 0 ]; then
    echo -e "${yellow}⚠ HIGH risk issues found! Review and remediate.${reset}"
else
    echo -e "${green}✓ No critical or high-risk issues found${reset}"
fi

echo ""
echo -e "${cyan}Logs saved to: ${LOGGING_DIR}/${reset}"
echo -e "${cyan}  • users_removed.txt${reset}"
echo -e "${cyan}  • users_locked.txt${reset}"
echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Exit with appropriate code
if [ $FINDINGS_CRITICAL -gt 0 ]; then
    exit 1
    elif [ $FINDINGS_HIGH -gt 0 ]; then
    exit 2
else
    exit 0
fi
