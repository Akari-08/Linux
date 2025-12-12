#!/bin/bash
################################################################################
# Century Scripts - Comprehensive File Permission Hardening
# Optimized for CyberPatriot with modern permission checks and auditing
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# Verify root access
require_root

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century Permission Hardening${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Initialize counters
FILES_FIXED=0
ISSUES_FOUND=0

################################################################################
# Core System Files Permission Hardening
################################################################################

echo -e "${cyan}${bold}Setting Critical System File Permissions${reset}"
echo ""

# Backup critical files first
echo -e "${cyan}Creating backups...${reset}"
backup_file "/etc/passwd"
backup_file "/etc/shadow"
backup_file "/etc/group"
backup_file "/etc/gshadow"
echo ""

# Remove immutable flags if set (allows modification)
echo -e "${cyan}Removing immutable flags...${reset}"
for file in /etc/passwd /etc/passwd- /etc/shadow /etc/shadow- /etc/group /etc/group- /etc/gshadow /etc/gshadow-; do
    [ -f "$file" ] && chattr -i "$file" 2>/dev/null || true
done
echo ""

# Define critical system files with their proper permissions
declare -A SYSTEM_FILES=(
    ["/etc/passwd"]="644:root:root"
    ["/etc/passwd-"]="600:root:root"
    ["/etc/shadow"]="640:root:shadow"
    ["/etc/shadow-"]="600:root:shadow"
    ["/etc/group"]="644:root:root"
    ["/etc/group-"]="600:root:root"
    ["/etc/gshadow"]="640:root:shadow"
    ["/etc/gshadow-"]="600:root:shadow"
    ["/etc/sudoers"]="440:root:root"
    ["/etc/sudoers.d"]="750:root:root"
)

echo -e "${cyan}Applying secure permissions to critical files...${reset}"
echo ""

for file in "${!SYSTEM_FILES[@]}"; do
    if [ ! -e "$file" ]; then
        echo -e "${dim}${file}: Not found (skipping)${reset}"
        continue
    fi
    
    IFS=':' read -r perms owner group <<< "${SYSTEM_FILES[$file]}"
    
    # Get current permissions
    current_perms=$(stat -c "%a" "$file" 2>/dev/null)
    current_owner=$(stat -c "%U:%G" "$file" 2>/dev/null)
    
    # Check if changes needed
    needs_update=false
    if [ "$current_perms" != "$perms" ] || [ "$current_owner" != "$owner:$group" ]; then
        needs_update=true
    fi
    
    if $needs_update; then
        echo -e "${blue}Fixing: ${file}${reset}"
        echo -e "  Current: ${current_perms} ${current_owner}"
        echo -e "  Target:  ${perms} ${owner}:${group}"
        
        # Set ownership
        if chown "$owner:$group" "$file" 2>/dev/null; then
            # Set permissions
            if chmod "$perms" "$file" 2>/dev/null; then
                echo -e "  ${green}✓ Fixed${reset}"
                ((FILES_FIXED++))
            else
                echo -e "  ${red}✗ Failed to set permissions${reset}"
            fi
        else
            echo -e "  ${red}✗ Failed to set ownership${reset}"
        fi
        echo ""
    else
        echo -e "${green}✓ ${file}: Already secure${reset}"
    fi
done

separator || true

################################################################################
# Additional Critical Files
################################################################################

echo -e "${cyan}${bold}Additional System Files${reset}"
echo ""

# hosts.allow and hosts.deny
for file in /etc/hosts.allow /etc/hosts.deny; do
    if [ -f "$file" ]; then
        success=true

        if ! chmod 644 "$file" 2>/dev/null; then
            echo -e "${red}✗ Failed to set permissions on ${file}${reset}"
            success=false
        fi

        if ! chown root:root "$file" 2>/dev/null; then
            echo -e "${red}✗ Failed to set ownership on ${file}${reset}"
            success=false
        fi

        if $success; then
            echo -e "${green}✓ ${file}: 644 root:root${reset}"
            ((FILES_FIXED++))
        fi
    fi
done

# Banner files
for file in /etc/issue /etc/issue.net /etc/motd; do
    if [ -f "$file" ]; then
        success=true

        if ! chmod 644 "$file" 2>/dev/null; then
            echo -e "${red}✗ Failed to set permissions on ${file}${reset}"
            success=false
        fi

        if ! chown root:root "$file" 2>/dev/null; then
            echo -e "${red}✗ Failed to set ownership on ${file}${reset}"
            success=false
        fi

        if $success; then
            echo -e "${green}✓ ${file}: 644 root:root${reset}"
            ((FILES_FIXED++))
        fi
    fi
done

# GRUB configuration
GRUB_FILE="/boot/grub/grub.cfg"
if [ -f "$GRUB_FILE" ]; then
    success=true

    if ! chmod 600 "$GRUB_FILE" 2>/dev/null; then
        echo -e "${red}✗ Failed to set permissions on $GRUB_FILE${reset}"
        success=false
    fi

    if ! chown root:root "$GRUB_FILE" 2>/dev/null; then
        echo -e "${red}✗ Failed to set ownership on $GRUB_FILE${reset}"
        success=false
    fi

    if $success; then
        echo -e "${green}✓ $GRUB_FILE: 600 root:root${reset}"
        ((FILES_FIXED++))
    fi
fi

# Cron directories
for dir in /etc/cron.d /etc/cron.daily /etc/cron.hourly /etc/cron.monthly /etc/cron.weekly; do
    if [ -d "$dir" ]; then
        success=true

        if ! chmod 700 "$dir" 2>/dev/null; then
            echo -e "${red}✗ Failed to set permissions on ${dir}${reset}"
            success=false
        fi

        if ! chown root:root "$dir" 2>/dev/null; then
            echo -e "${red}✗ Failed to set ownership on ${dir}${reset}"
            success=false
        fi

        if $success; then
            echo -e "${green}✓ ${dir}: 700 root:root${reset}"
            ((FILES_FIXED++))
        fi
    fi
done

# separator || true

################################################################################
# World-Writable Files Scan
################################################################################

echo -e "${yellow}${bold}Scanning for World-Writable Files${reset}"
echo -e "${cyan}This may take a few minutes...${reset}"
echo ""

if YN_prompt "Search for world-writable files?" Y; then
    echo -e "${cyan}Scanning (excluding /proc, /sys, /dev)...${reset}"
    
    # More comprehensive exclusions
    world_writable=$(find / -xdev -type f -perm -0002 \
        ! -path "/proc/*" \
        ! -path "/sys/*" \
        ! -path "/dev/*" \
        ! -path "/run/*" \
        ! -path "/tmp/*" \
        ! -path "/var/tmp/*" \
        2>/dev/null | head -50)
    
    if [ -n "$world_writable" ]; then
        count=$(echo "$world_writable" | wc -l)
        ((ISSUES_FOUND+=$count))
        
        echo -e "${red}⚠ Found ${count} world-writable file(s):${reset}"
        echo "$world_writable" | while read -r file; do
            echo -e "${red}  • $file${reset}"
        done
        
        echo "$world_writable" > "${LOGGING_DIR}/world_writable_files.txt"
        echo ""
        echo -e "${cyan}Full list saved to: ${LOGGING_DIR}/world_writable_files.txt${reset}"
        
        if YN_prompt "Remove world-writable permission from these files?" N; then
            echo "$world_writable" | while read -r file; do
                if [ -f "$file" ]; then
                    chmod o-w "$file" 2>/dev/null && echo -e "${green}✓ Fixed: $file${reset}"
                fi
            done
        fi
    else
        echo -e "${green}✓ No suspicious world-writable files found${reset}"
    fi
else
    echo -e "${yellow}Skipped world-writable scan${reset}"
fi

echo ""
separator || true

################################################################################
# Unowned Files Scan
################################################################################

echo -e "${yellow}${bold}Scanning for Unowned Files${reset}"
echo ""

if YN_prompt "Search for unowned files?" Y; then
    echo -e "${cyan}Scanning (excluding /proc, /sys, /dev)...${reset}"
    
    unowned=$(find / -xdev \( -nouser -o -nogroup \) \
        ! -path "/proc/*" \
        ! -path "/sys/*" \
        ! -path "/dev/*" \
        2>/dev/null | head -50)
    
    if [ -n "$unowned" ]; then
        count=$(echo "$unowned" | wc -l)
        ((ISSUES_FOUND+=$count))
        
        echo -e "${red}⚠ Found ${count} unowned file(s):${reset}"
        echo "$unowned" | while read -r file; do
            echo -e "${red}  • $file${reset}"
        done
        
        echo "$unowned" > "${LOGGING_DIR}/unowned_files.txt"
        echo ""
        echo -e "${cyan}Full list saved to: ${LOGGING_DIR}/unowned_files.txt${reset}"
        echo -e "${yellow}Review and assign proper ownership manually${reset}"
    else
        echo -e "${green}✓ No unowned files found${reset}"
    fi
else
    echo -e "${yellow}Skipped unowned files scan${reset}"
fi

echo ""
separator || true

################################################################################
# Executable Files in /tmp and /var/tmp
################################################################################

echo -e "${yellow}${bold}Checking for Executables in Temporary Directories${reset}"
echo ""

for tmpdir in /tmp /var/tmp; do
    if [ -d "$tmpdir" ]; then
        echo -e "${cyan}Scanning ${tmpdir}...${reset}"
        
        exe_files=$(find "$tmpdir" -type f -executable 2>/dev/null | head -20)
        
        if [ -n "$exe_files" ]; then
            count=$(echo "$exe_files" | wc -l)
            ((ISSUES_FOUND+=$count))
            
            echo -e "${red}⚠ Found ${count} executable file(s) in ${tmpdir}:${reset}"
            echo "$exe_files" | while read -r file; do
                echo -e "${red}  • $file${reset}"
            done
            echo ""
        else
            echo -e "${green}✓ No executables in ${tmpdir}${reset}"
        fi
    fi
done

separator || true

################################################################################
# Home Directory Permissions
################################################################################

echo -e "${cyan}${bold}Auditing Home Directory Permissions${reset}"
echo ""

# Check if home directories are world-readable
awk -F: '$3 >= 1000 && $1 != "nobody" {print $6}' /etc/passwd | while read -r home; do
    if [ -d "$home" ]; then
        perms=$(stat -c "%a" "$home" 2>/dev/null)
        
        # Check if world-readable/writable
        if [[ "$perms" =~ [2367]$ ]]; then
            echo -e "${yellow}⚠ $home has permissions: $perms${reset}"
            echo -e "  ${yellow}Consider setting to 750 or 700${reset}"
            ((ISSUES_FOUND++))
        fi
    fi
done

separator || true

################################################################################
# Directory Permission Summary
################################################################################

echo -e "${cyan}${bold}Important Directory Permissions${reset}"
echo ""

declare -A IMPORTANT_DIRS=(
    ["/root"]="700"
    ["/tmp"]="1777"
    ["/var/tmp"]="1777"
    ["/etc"]="755"
    ["/boot"]="755"
)

echo -e "${cyan}Checking important directories...${reset}"
echo ""

for dir in "${!IMPORTANT_DIRS[@]}"; do
    if [ -d "$dir" ]; then
        current=$(stat -c "%a" "$dir")
        expected="${IMPORTANT_DIRS[$dir]}"
        
        if [ "$current" = "$expected" ]; then
            echo -e "${green}✓ ${dir}: ${current}${reset}"
        else
            echo -e "${yellow}⚠ ${dir}: ${current} (should be ${expected})${reset}"
        fi
    fi
done

separator || true

################################################################################
# Summary
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Permission Hardening Summary${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

echo -e "${green}Files Fixed: ${FILES_FIXED}${reset}"
echo -e "${yellow}Issues Found: ${ISSUES_FOUND}${reset}"
echo ""

if [ $ISSUES_FOUND -eq 0 ]; then
    echo -e "${green}✓ File permissions are properly configured${reset}"
else
    echo -e "${yellow}⚠ Review issues found and remediate as needed${reset}"
fi

echo ""
echo -e "${cyan}Logs saved to:${reset}"
echo -e "  ${cyan}• ${LOGGING_DIR}/world_writable_files.txt${reset}"
echo -e "  ${cyan}• ${LOGGING_DIR}/unowned_files.txt${reset}"
echo ""

echo -e "${yellow}Important Notes:${reset}"
echo -e "  ${cyan}• Shadow files permissions may vary by distribution${reset}"
echo -e "  ${cyan}• Some files may need manual review${reset}"
echo -e "  ${cyan}• Run this script after system changes${reset}"
echo ""

echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

exit 0
