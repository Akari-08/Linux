#!/bin/bash
################################################################################
# Century Scripts - AIDE (Advanced Intrusion Detection Environment) Integration
# Provides file integrity monitoring and baseline management
# Detection-first, scoring-safe, idempotent execution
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

# AIDE paths
AIDE_CONF="/etc/aide/aide.conf"
AIDE_CONF_D="/etc/aide/aide.conf.d"
AIDE_DB="/var/lib/aide/aide.db"
AIDE_DB_NEW="/var/lib/aide/aide.db.new"
AIDE_DB_DIR="/var/lib/aide"
AIDE_LOG="${LOGGING_DIR}/aide_hardening.txt"

# Export the config location so aide sub-processes can find it
export AIDECONF="$AIDE_CONF"

################################################################################
# FUNCTION: Log AIDE finding
################################################################################
log_aide_finding() {
    local severity="$1"
    local description="$2"
    local details="${3:-}"
    
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$severity] $description" >> "$AIDE_LOG"
    [ -n "$details" ] && echo "    Details: $details" >> "$AIDE_LOG"
}

################################################################################
# FUNCTION: Check if AIDE is installed
################################################################################
check_aide_installed() {
    echo -e "${cyan}${bold}[INFO] Checking AIDE Installation${reset}"
    
    if command_exists aide; then
        local aide_version=$(aide --version 2>&1 | head -1)
        echo -e "${green}✓ AIDE is installed: $aide_version${reset}"
        log_aide_finding "INFO" "AIDE installed" "$aide_version"
        return 0
    else
        echo -e "${yellow}⚠ AIDE is not installed${reset}"
        return 1
    fi
}

################################################################################
# FUNCTION: Install AIDE
################################################################################
install_aide() {
    echo -e "${cyan}${bold}[INFO] Installing AIDE${reset}"
    
    if YN_prompt "Install AIDE (Advanced Intrusion Detection Environment)?" Y; then
        echo -e "${cyan}Installing AIDE package...${reset}"
        
        # Update package list
        echo -e "${dim}Updating package list...${reset}"
        if ! apt-get update -qq 2>&1 | tee -a "$AIDE_LOG"; then
            echo -e "${yellow}⚠ Warning: apt-get update had issues (continuing)${reset}"
        fi
        
        # Install AIDE with explicit error checking
        echo -e "${dim}Installing aide package...${reset}"
        apt-get install -y aide 2>&1 | tee -a "$AIDE_LOG"
        local install_status=${PIPESTATUS[0]}
        
        if [ $install_status -eq 0 ]; then
            # Verify installation
            if command_exists aide; then
                local aide_version=$(aide --version 2>&1 | head -1)
                echo -e "${green}✓ AIDE installed successfully${reset}"
                echo -e "${dim}  Version: $aide_version${reset}"
                log_aide_finding "INFO" "AIDE installed successfully" "$aide_version"
                return 0
            else
                echo -e "${red}✗ AIDE installation completed but binary not found${reset}"
                log_aide_finding "ERROR" "AIDE binary not found after installation"
                return 1
            fi
        else
            echo -e "${red}✗ Failed to install AIDE (exit code: $install_status)${reset}"
            log_aide_finding "ERROR" "Failed to install AIDE" "Exit code: $install_status"
            return 1
        fi
    else
        echo -e "${yellow}AIDE installation skipped${reset}"
        return 1
    fi
}

################################################################################
# FUNCTION: Verify AIDE configuration security
################################################################################
verify_aide_config() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        AIDE Configuration Verification${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    local config_issues=0
    
    # 1. Check if config file exists and has correct permissions
    echo -e "${cyan}Checking AIDE configuration file...${reset}"
    
    if [ -f "$AIDE_CONF" ]; then
        echo -e "${green}✓ Configuration file exists: $AIDE_CONF${reset}"
        
        # Check permissions (should be 644 or more restrictive)
        local conf_perms=$(stat -c "%a" "$AIDE_CONF" 2>/dev/null)
        local conf_owner=$(stat -c "%U:%G" "$AIDE_CONF" 2>/dev/null)
        
        echo -e "${dim}  Permissions: $conf_perms, Owner: $conf_owner${reset}"
        
        if [ "$conf_owner" != "root:root" ]; then
            echo -e "${yellow}⚠ Configuration not owned by root:root${reset}"
            log_aide_finding "MEDIUM" "AIDE config ownership issue" "$conf_owner"
            config_issues=$((config_issues + 1))
            
            if YN_prompt "Fix configuration ownership?" Y; then
                chown root:root "$AIDE_CONF"
                echo -e "${green}✓ Ownership fixed${reset}"
            fi
        fi
        
        if [ "$conf_perms" != "644" ] && [ "$conf_perms" != "640" ] && [ "$conf_perms" != "600" ]; then
            echo -e "${yellow}⚠ Configuration permissions may be too permissive: $conf_perms${reset}"
            log_aide_finding "LOW" "AIDE config permissions" "$conf_perms"
            
            if YN_prompt "Set secure permissions (644)?" Y; then
                chmod 644 "$AIDE_CONF"
                echo -e "${green}✓ Permissions set to 644${reset}"
            fi
        fi
    else
        echo -e "${red}✗ Configuration file not found: $AIDE_CONF${reset}"
        log_aide_finding "ERROR" "AIDE config not found"
        config_issues=$((config_issues + 1))
    fi
    
    # 2. Check config.d directory
    if [ -d "$AIDE_CONF_D" ]; then
        echo -e "${green}✓ Configuration directory exists: $AIDE_CONF_D${reset}"
        
        local conf_d_perms=$(stat -c "%a" "$AIDE_CONF_D" 2>/dev/null)
        if [ "$conf_d_perms" != "755" ] && [ "$conf_d_perms" != "750" ]; then
            echo -e "${yellow}⚠ Config directory permissions: $conf_d_perms${reset}"
        fi
    fi
    
    # 3. Verify database directory exists and is secure
    echo -e "${cyan}Checking AIDE database directory...${reset}"
    
    if [ -d "$AIDE_DB_DIR" ]; then
        echo -e "${green}✓ Database directory exists: $AIDE_DB_DIR${reset}"
        
        local db_dir_perms=$(stat -c "%a" "$AIDE_DB_DIR" 2>/dev/null)
        local db_dir_owner=$(stat -c "%U:%G" "$AIDE_DB_DIR" 2>/dev/null)
        
        echo -e "${dim}  Permissions: $db_dir_perms, Owner: $db_dir_owner${reset}"
        
        # Database directory should be root-owned and restricted
        if [ "$db_dir_owner" != "root:root" ]; then
            echo -e "${red}⚠ CRITICAL: Database directory not owned by root!${reset}"
            log_aide_finding "CRITICAL" "AIDE DB directory ownership" "$db_dir_owner"
            config_issues=$((config_issues + 1))
            
            if YN_prompt "Fix database directory ownership?" Y; then
                chown root:root "$AIDE_DB_DIR"
                echo -e "${green}✓ Ownership fixed${reset}"
            fi
        fi
        
        # Should be 700 or 750
        if [ "$db_dir_perms" != "700" ] && [ "$db_dir_perms" != "750" ] && [ "$db_dir_perms" != "755" ]; then
            echo -e "${yellow}⚠ Database directory permissions may be insecure: $db_dir_perms${reset}"
            
            if YN_prompt "Set secure permissions (700)?" Y; then
                chmod 700 "$AIDE_DB_DIR"
                echo -e "${green}✓ Permissions set to 700${reset}"
            fi
        fi
    else
        echo -e "${yellow}⚠ Database directory does not exist${reset}"
        
        if YN_prompt "Create database directory?" Y; then
            mkdir -p "$AIDE_DB_DIR"
            chmod 700 "$AIDE_DB_DIR"
            chown root:root "$AIDE_DB_DIR"
            echo -e "${green}✓ Database directory created with secure permissions${reset}"
        fi
    fi
    
    return $config_issues
}

################################################################################
# FUNCTION: Check for database tampering
################################################################################
check_database_tampering() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        AIDE Database Integrity Check${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    local tampering_detected=false
    
    # 1. Check if database exists
    echo -e "${cyan}Checking AIDE database...${reset}"
    
    if [ -f "$AIDE_DB" ]; then
        echo -e "${green}✓ AIDE database exists: $AIDE_DB${reset}"
        
        # Get database info
        local db_size=$(stat -c "%s" "$AIDE_DB" 2>/dev/null)
        local db_mtime=$(stat -c "%y" "$AIDE_DB" 2>/dev/null | cut -d. -f1)
        local db_perms=$(stat -c "%a" "$AIDE_DB" 2>/dev/null)
        local db_owner=$(stat -c "%U:%G" "$AIDE_DB" 2>/dev/null)
        
        echo -e "${dim}  Size: $db_size bytes${reset}"
        echo -e "${dim}  Modified: $db_mtime${reset}"
        echo -e "${dim}  Permissions: $db_perms, Owner: $db_owner${reset}"
        
        # Check for suspicious permissions
        if [ "$db_owner" != "root:root" ]; then
            echo -e "${red}⚠ CRITICAL: Database not owned by root - possible tampering!${reset}"
            log_aide_finding "CRITICAL" "AIDE database ownership issue" "$db_owner"
            tampering_detected=true
        fi
        
        # Database should not be world-readable
        if [ "$db_perms" = "644" ] || [ "$db_perms" = "666" ] || [ "$db_perms" = "777" ]; then
            echo -e "${yellow}⚠ Database has permissive permissions: $db_perms${reset}"
            log_aide_finding "MEDIUM" "AIDE database permissions" "$db_perms"
            
            if YN_prompt "Set secure database permissions (600)?" Y; then
                chmod 600 "$AIDE_DB"
                echo -e "${green}✓ Database permissions secured${reset}"
            fi
        fi
        
        # Check if database is empty or suspiciously small
        if [ "$db_size" -lt 1000 ]; then
            echo -e "${yellow}⚠ Database is suspiciously small (${db_size} bytes)${reset}"
            log_aide_finding "MEDIUM" "AIDE database unusually small" "$db_size bytes"
        fi
        
        elif [ -f "$AIDE_DB.gz" ]; then
        echo -e "${green}✓ AIDE database exists (compressed): ${AIDE_DB}.gz${reset}"
        
        local db_owner=$(stat -c "%U:%G" "$AIDE_DB.gz" 2>/dev/null)
        if [ "$db_owner" != "root:root" ]; then
            echo -e "${red}⚠ CRITICAL: Database not owned by root!${reset}"
            log_aide_finding "CRITICAL" "AIDE database ownership" "$db_owner"
            tampering_detected=true
        fi
    else
        echo -e "${yellow}⚠ No AIDE database found - baseline not initialized${reset}"
        log_aide_finding "INFO" "No AIDE database found"
    fi
    
    # 2. Check for new database (from recent scan)
    if [ -f "$AIDE_DB_NEW" ]; then
        echo -e "${cyan}New database from recent scan exists: $AIDE_DB_NEW${reset}"
        
        local new_db_mtime=$(stat -c "%y" "$AIDE_DB_NEW" 2>/dev/null | cut -d. -f1)
        echo -e "${dim}  Created: $new_db_mtime${reset}"
    fi
    
    # 3. Check AIDE binary integrity
    echo -e "${cyan}Checking AIDE binary integrity...${reset}"
    
    local aide_path=$(which aide 2>/dev/null)
    if [ -n "$aide_path" ]; then
        local aide_pkg=$(dpkg -S "$aide_path" 2>/dev/null | cut -d: -f1)
        if [ -n "$aide_pkg" ]; then
            echo -e "${dim}AIDE binary from package: $aide_pkg${reset}"
            
            # Verify binary hasn't been modified
            if command_exists debsums; then
                local binary_check=$(debsums -c aide 2>/dev/null | grep "$aide_path")
                if [ -n "$binary_check" ]; then
                    echo -e "${red}⚠ CRITICAL: AIDE binary may have been modified!${reset}"
                    log_aide_finding "CRITICAL" "AIDE binary modified" "$binary_check"
                    tampering_detected=true
                else
                    echo -e "${green}✓ AIDE binary integrity verified${reset}"
                fi
            fi
        fi
    fi
    
    # 4. Check configuration file integrity
    echo -e "${cyan}Checking configuration integrity...${reset}"
    
    if command_exists debsums && [ -f "$AIDE_CONF" ]; then
        local conf_check=$(debsums -c aide 2>/dev/null | grep -E "aide\.conf")
        if [ -n "$conf_check" ]; then
            echo -e "${yellow}⚠ AIDE configuration has been modified from package default${reset}"
            echo -e "${dim}  This may be expected if you've customized the configuration${reset}"
            log_aide_finding "INFO" "AIDE config modified from default"
        fi
    fi
    
    if [ "$tampering_detected" = "true" ]; then
        echo ""
        echo -e "${red}${bold}⚠ POTENTIAL TAMPERING DETECTED!${reset}"
        echo -e "${yellow}Review the findings above carefully.${reset}"
        return 1
    else
        echo -e "${green}✓ No obvious tampering detected${reset}"
        return 0
    fi
}

################################################################################
# FUNCTION: Apply secure AIDE configuration
################################################################################
apply_secure_config() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        AIDE Secure Configuration${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    # Check if custom config already exists
    local century_aide_conf="$AIDE_CONF_D/99_century.conf"
    
    if [ -f "$century_aide_conf" ]; then
        echo -e "${cyan}Century AIDE configuration already exists${reset}"
        
        if ! YN_prompt "Replace existing Century AIDE configuration?" N; then
            echo -e "${yellow}Keeping existing configuration${reset}"
            return 0
        fi
    fi
    
    if YN_prompt "Apply Century's secure AIDE configuration?" Y; then
        echo -e "${cyan}Creating secure AIDE configuration...${reset}"
        
        mkdir -p "$AIDE_CONF_D"
        
        # Create Century's AIDE configuration
        cat > "$century_aide_conf" << 'EOF'
# Century Scripts - AIDE Configuration
# Optimized for CyberPatriot scoring and security monitoring

# Define what attributes to check for different rule types
# CONTENT_EX = p+i+n+u+g+s+b+m+c+md5+sha256
# Use strong hashing (SHA256) for critical files

# Critical system binaries - full integrity check
/sbin CONTENT_EX
/bin CONTENT_EX
/usr/sbin CONTENT_EX
/usr/bin CONTENT_EX

# System libraries
/lib CONTENT_EX
/lib64 CONTENT_EX
/usr/lib CONTENT_EX

# Critical configuration files
/etc/passwd CONTENT_EX
/etc/shadow CONTENT_EX
/etc/group CONTENT_EX
/etc/gshadow CONTENT_EX
/etc/sudoers CONTENT_EX
/etc/sudoers.d CONTENT_EX
/etc/ssh CONTENT_EX
/etc/pam.d CONTENT_EX
/etc/security CONTENT_EX

# Systemd configuration
/etc/systemd CONTENT_EX
/lib/systemd CONTENT_EX

# Cron and scheduled tasks
/etc/crontab CONTENT_EX
/etc/cron.d CONTENT_EX
/etc/cron.daily CONTENT_EX
/etc/cron.hourly CONTENT_EX
/etc/cron.weekly CONTENT_EX
/etc/cron.monthly CONTENT_EX
/var/spool/cron CONTENT_EX

# Init scripts
/etc/init.d CONTENT_EX
/etc/rc.local CONTENT_EX

# Network configuration
/etc/hosts CONTENT_EX
/etc/hosts.allow CONTENT_EX
/etc/hosts.deny CONTENT_EX
/etc/network CONTENT_EX
/etc/NetworkManager CONTENT_EX

# Kernel and boot
/boot CONTENT_EX

# Login configuration
/etc/login.defs CONTENT_EX
/etc/profile CONTENT_EX
/etc/profile.d CONTENT_EX
/etc/bash.bashrc CONTENT_EX

# Apt and package management
/etc/apt CONTENT_EX

# Desktop manager configs (Mint-specific)
/etc/lightdm CONTENT_EX
/etc/gdm3 CONTENT_EX

# XDG autostart (persistence vector)
/etc/xdg/autostart CONTENT_EX

# Exclusions - files that change frequently
!/var/log
!/var/cache
!/var/tmp
!/tmp
!/run
!/proc
!/sys
!/dev
!/var/lib/apt
!/var/lib/dpkg
!/var/lib/aide/aide.db.new
EOF
        
        chmod 644 "$century_aide_conf"
        chown root:root "$century_aide_conf"
        
        echo -e "${green}✓ Secure AIDE configuration applied${reset}"
        echo -e "${dim}Configuration file: $century_aide_conf${reset}"
        log_aide_finding "INFO" "Century AIDE config applied" "$century_aide_conf"
        
        return 0
    else
        echo -e "${yellow}Configuration not applied${reset}"
        return 1
    fi
}

################################################################################
# FUNCTION: Initialize AIDE baseline
################################################################################
initialize_baseline() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        AIDE Baseline Initialization${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    # Check if database already exists
    if [ -f "$AIDE_DB" ] || [ -f "${AIDE_DB}.gz" ]; then
        echo -e "${yellow}⚠ An AIDE database already exists!${reset}"
        
        if [ -f "$AIDE_DB" ]; then
            local db_mtime=$(stat -c "%y" "$AIDE_DB" 2>/dev/null | cut -d. -f1)
            echo -e "${dim}  Database created: $db_mtime${reset}"
        fi
        
        echo ""
        echo -e "${yellow}WARNING: Reinitializing will overwrite the existing trusted baseline.${reset}"
        echo -e "${yellow}Only proceed if you're certain the current system state is clean.${reset}"
        echo ""
        
        if ! YN_prompt "Overwrite existing baseline? (This cannot be undone)" N; then
            echo -e "${green}Existing baseline preserved${reset}"
            return 0
        fi
        
        # Backup existing database
        local backup_time=$(date '+%Y%m%d_%H%M%S')
        if [ -f "$AIDE_DB" ]; then
            cp "$AIDE_DB" "${AIDE_DB}.backup_${backup_time}"
            echo -e "${cyan}Backed up existing database to: ${AIDE_DB}.backup_${backup_time}${reset}"
        fi
    fi
    
    if YN_prompt "Initialize AIDE baseline? (This may take several minutes)" Y; then
        echo -e "${cyan}Initializing AIDE baseline...${reset}"
        echo -e "${dim}This process scans the filesystem and creates a reference database.${reset}"
        echo -e "${dim}Please wait (this may take 5-15 minutes depending on system size)...${reset}"
        echo ""
        
        # Run AIDE initialization with explicit error checking
        local init_start=$(date +%s)
        aideinit 2>&1 | tee -a "$AIDE_LOG"
        local aideinit_status=${PIPESTATUS[0]}
        local init_end=$(date +%s)
        local init_duration=$((init_end - init_start))
        
        echo ""
        echo -e "${dim}Initialization took ${init_duration} seconds${reset}"
        
        if [ $aideinit_status -eq 0 ]; then
            # Check if new database was created
            if [ -f "$AIDE_DB_NEW" ]; then
                echo -e "${cyan}Moving new database to active position...${reset}"
                
                # On Debian/Ubuntu, aideinit creates aide.db.new
                # We need to move it to aide.db
                if [ -f "$AIDE_DB" ]; then
                    rm -f "$AIDE_DB"
                fi
                
                # Check for compressed database
                if [ -f "${AIDE_DB_NEW}.gz" ]; then
                    mv "${AIDE_DB_NEW}.gz" "${AIDE_DB}.gz"
                    elif [ -f "$AIDE_DB_NEW" ]; then
                    mv "$AIDE_DB_NEW" "$AIDE_DB"
                fi
                
                echo -e "${green}✓ AIDE baseline initialized successfully${reset}"
                log_aide_finding "INFO" "AIDE baseline initialized" "Duration: ${init_duration}s"
                
                # Set secure permissions
                if [ -f "$AIDE_DB" ]; then
                    chmod 600 "$AIDE_DB"
                    chown root:root "$AIDE_DB"
                    elif [ -f "${AIDE_DB}.gz" ]; then
                    chmod 600 "${AIDE_DB}.gz"
                    chown root:root "${AIDE_DB}.gz"
                fi
                
                echo -e "${dim}Database secured with permissions 600${reset}"
                
            else
                # Check if aide.db was created directly
                if [ -f "$AIDE_DB" ] || [ -f "${AIDE_DB}.gz" ]; then
                    echo -e "${green}✓ AIDE baseline initialized successfully${reset}"
                    log_aide_finding "INFO" "AIDE baseline initialized" "Duration: ${init_duration}s"
                else
                    echo -e "${red}✗ Database creation failed - no database file found${reset}"
                    log_aide_finding "ERROR" "AIDE baseline initialization failed - no database created"
                    return 1
                fi
            fi
            
            return 0
        else
            echo -e "${red}✗ AIDE initialization failed (exit code: $aideinit_status)${reset}"
            log_aide_finding "ERROR" "AIDE initialization command failed" "Exit code: $aideinit_status"
            return 1
        fi
    else
        echo -e "${yellow}Baseline initialization skipped${reset}"
        return 1
    fi
}

################################################################################
# FUNCTION: Run AIDE integrity check
################################################################################
run_integrity_check() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        AIDE Integrity Check${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    # Check if database exists
    if [ ! -f "$AIDE_DB" ] && [ ! -f "${AIDE_DB}.gz" ]; then
        echo -e "${red}✗ No AIDE database found${reset}"
        echo -e "${yellow}Please initialize a baseline first.${reset}"
        return 1
    fi
    
    if YN_prompt "Run AIDE integrity check? (This may take several minutes)" Y; then
        echo -e "${cyan}Running AIDE integrity check...${reset}"
        echo -e "${dim}Comparing current system state against baseline...${reset}"
        echo ""
        
        # Create report file
        local report_file="${LOGGING_DIR}/aide_check_$(date '+%Y%m%d_%H%M%S').txt"
        
        # Run AIDE check
        # AIDE returns:
        # 0 - no changes detected
        # 1-6 - changes detected (different types)
        # 7 - error
        
        aide --check --config "$AIDE_CONF" 2>&1 | tee "$report_file"
        local aide_exit=$?
        
        echo ""
        echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
        
        case $aide_exit in
            0)
                echo -e "${green}✓ No changes detected - system integrity verified${reset}"
                log_aide_finding "INFO" "Integrity check passed - no changes"
            ;;
            1|2|3|4|5|6)
                echo -e "${yellow}⚠ Changes detected since baseline was created${reset}"
                echo -e "${cyan}Review the report above for details.${reset}"
                log_aide_finding "WARNING" "Changes detected" "Exit code: $aide_exit"
                
                echo ""
                echo -e "${cyan}Report saved to: $report_file${reset}"
            ;;
            7|*)
                echo -e "${red}✗ AIDE check encountered an error${reset}"
                log_aide_finding "ERROR" "AIDE check failed" "Exit code: $aide_exit"
            ;;
        esac
        
        return $aide_exit
    else
        echo -e "${yellow}Integrity check skipped${reset}"
        return 0
    fi
}

################################################################################
# FUNCTION: Update AIDE database (after verified changes)
################################################################################
update_database() {
    echo ""
    echo -e "${blue}${bold}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo -e "${bold}${cyan}        AIDE Database Update${reset}"
    echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
    echo ""
    
    echo -e "${yellow}⚠ WARNING: This will update the baseline with current system state.${reset}"
    echo -e "${yellow}Only use this after verifying that detected changes are legitimate.${reset}"
    echo ""
    
    if ! YN_prompt "Update AIDE database with current system state?" N; then
        echo -e "${green}Database update cancelled${reset}"
        return 0
    fi
    
    echo -e "${cyan}Updating AIDE database...${reset}"
    
    # Run AIDE update
    if aide --update --config "$AIDE_CONF" 2>&1 | tee -a "$AIDE_LOG"; then
        # Move new database to active position
        if [ -f "$AIDE_DB_NEW" ]; then
            # Backup current database
            if [ -f "$AIDE_DB" ]; then
                mv "$AIDE_DB" "${AIDE_DB}.previous"
            fi
            mv "$AIDE_DB_NEW" "$AIDE_DB"
            chmod 600 "$AIDE_DB"
            chown root:root "$AIDE_DB"
            
            echo -e "${green}✓ AIDE database updated${reset}"
            log_aide_finding "INFO" "AIDE database updated"
            elif [ -f "${AIDE_DB_NEW}.gz" ]; then
            if [ -f "${AIDE_DB}.gz" ]; then
                mv "${AIDE_DB}.gz" "${AIDE_DB}.previous.gz"
            fi
            mv "${AIDE_DB_NEW}.gz" "${AIDE_DB}.gz"
            chmod 600 "${AIDE_DB}.gz"
            chown root:root "${AIDE_DB}.gz"
            
            echo -e "${green}✓ AIDE database updated${reset}"
            log_aide_finding "INFO" "AIDE database updated (compressed)"
        else
            echo -e "${yellow}⚠ No new database file found${reset}"
        fi
        
        return 0
    else
        echo -e "${red}✗ AIDE update failed${reset}"
        log_aide_finding "ERROR" "AIDE database update failed"
        return 1
    fi
}

################################################################################
# MAIN MENU
################################################################################

main_menu() {
    while true; do
        echo ""
        echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
        echo -e "${bold}${cyan}        Century AIDE Integration Menu${reset}"
        echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
        echo ""
        echo -e "${cyan}1.${reset} Check AIDE Installation"
        echo -e "${cyan}2.${reset} Verify Configuration & Check for Tampering"
        echo -e "${cyan}3.${reset} Apply Secure Configuration"
        echo -e "${cyan}4.${reset} Initialize Baseline Database"
        echo -e "${cyan}5.${reset} Run Integrity Check"
        echo -e "${cyan}6.${reset} Update Database (after verified changes)"
        echo -e "${cyan}7.${reset} Run All (recommended first-time setup)"
        echo -e "${cyan}0.${reset} Exit"
        echo ""
        
        read -rp "Select option: " choice
        
        case "$choice" in
            1)
                if ! check_aide_installed; then
                    install_aide
                fi
            ;;
            2)
                verify_aide_config
                check_database_tampering
            ;;
            3)
                apply_secure_config
            ;;
            4)
                initialize_baseline
            ;;
            5)
                run_integrity_check
            ;;
            6)
                update_database
            ;;
            7)
                echo -e "${cyan}Running complete AIDE setup...${reset}"
                
                if ! check_aide_installed; then
                    install_aide
                fi
                
                if check_aide_installed; then
                    verify_aide_config
                    check_database_tampering
                    apply_secure_config
                    
                    # Only initialize baseline if no database exists or user confirms
                    if [ ! -f "$AIDE_DB" ] && [ ! -f "${AIDE_DB}.gz" ]; then
                        initialize_baseline
                    else
                        echo ""
                        echo -e "${yellow}A baseline database already exists.${reset}"
                        if YN_prompt "Run integrity check instead of reinitializing?" Y; then
                            run_integrity_check
                        fi
                    fi
                fi
            ;;
            0)
                echo -e "${green}Exiting AIDE integration${reset}"
                return 0
            ;;
            *)
                echo -e "${red}Invalid option${reset}"
            ;;
        esac
        
        echo ""
        read -rp "Press Enter to continue..."
    done
}

################################################################################
# MAIN EXECUTION
################################################################################

echo ""
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo -e "${bold}${cyan}        Century - AIDE Intrusion Detection${reset}"
echo -e "${blue}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
echo ""

# Initialize log file
mkdir -p "$LOGGING_DIR"
echo "=== AIDE Hardening Started $(date) ===" >> "$AIDE_LOG"

# Run main menu
main_menu

echo "=== AIDE Hardening Completed $(date) ===" >> "$AIDE_LOG"

exit 0
