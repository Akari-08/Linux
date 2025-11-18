# Century Scripts v2.0 - Enhanced CyberPatriot Hardening Suite

## Overview

Century Scripts v2.0 is a complete rewrite of the CyberPatriot Linux hardening toolkit with a focus on:
- **Modularity**: Reusable libraries and independent modules
- **Safety**: Comprehensive backups, confirmations, and error handling
- **Logging**: Detailed tracking of all actions and findings
- **Reporting**: Automatic summary generation with actionable insights
- **Competition-Ready**: Incorporates techniques from bigBrainStrat and CyberPatriot best practices

## Table of Contents

1. [Architecture](#architecture)
2. [Installation](#installation)
3. [Quick Start](#quick-start)
4. [Library Reference](#library-reference)
5. [Module Guide](#module-guide)
6. [Configuration](#configuration)
7. [Security Checks](#security-checks)
8. [Logging and Reporting](#logging-and-reporting)
9. [Best Practices](#best-practices)
10. [Troubleshooting](#troubleshooting)

## Architecture

### Directory Structure

```
century/
├── lib/                          # Shared libraries
│   ├── logger.py                 # Python logging framework
│   ├── utils.py                  # Python utility functions
│   ├── config.py                 # Configuration management
│   ├── cyberpatriot_checks.py    # Security checker module
│   └── common_functions.sh       # Bash function library
│
├── logging/                      # Log files (timestamped)
│   ├── session_*.log             # Session logs
│   ├── *_summary.txt             # Module summaries
│   └── *.json                    # JSON-formatted logs
│
├── backups/                      # File backups (timestamped)
│   └── session_*/                # Per-session backups
│
├── reports/                      # Generated reports
│   └── *_summary_*.txt           # Comprehensive reports
│
├── lists/                        # Configuration lists
│   ├── malicious_apps.txt        # Prohibited software
│   ├── non_critical_services.txt # Services to disable
│   └── *.txt                     # Other lists
│
├── century_enhanced.py           # Enhanced orchestrator (NEW)
├── century.py                    # Original orchestrator
├── *_enhanced.sh                 # Enhanced bash modules (NEW)
├── *.sh                          # Original bash modules
├── config.json                   # Configuration file
└── status.txt                    # Module execution status
```

### Core Components

#### 1. Python Libraries

**logger.py** - Comprehensive logging system
- Multiple log levels (DEBUG, INFO, WARNING, ERROR, CRITICAL, SUCCESS)
- JSON and text output formats
- Action and finding tracking
- Automatic summary generation

**utils.py** - Utility functions
- BackupManager for file safety
- User interaction (confirmations, menus)
- Command execution wrappers
- File operations with error handling

**config.py** - Configuration management
- Centralized settings
- JSON configuration file support
- Per-component configuration (logging, backup, safety, security)

**cyberpatriot_checks.py** - Security checker
- Unauthorized user detection
- Malware indicator scanning
- Suspicious service identification
- SUID file checking
- Startup script analysis
- More security checks...

#### 2. Bash Libraries

**common_functions.sh** - Comprehensive bash functions
- Colored logging functions
- User interaction functions
- Backup and restore functions
- Service management
- Command execution with error handling
- Status tracking and reporting

## Installation

### Prerequisites

```bash
# Update system
sudo apt-get update

# Install Python 3 (if not already installed)
sudo apt-get install -y python3 python3-pip

# Install required Python packages
pip3 install colorama

# Ensure bash is available
bash --version
```

### Setup

```bash
# Navigate to century directory
cd ~/Linux/century

# Make scripts executable
chmod +x *.sh
chmod +x century_enhanced.py

# Create necessary directories (automatic on first run)
mkdir -p logging backups reports

# Test installation
python3 century_enhanced.py --help
```

## Quick Start

### Running the Enhanced Orchestrator

```bash
# Run with sudo (required for most modules)
sudo python3 century_enhanced.py
```

### Interactive Menu

The enhanced orchestrator provides an interactive menu:

```
▸ SYSTEM
  1. Configure APT              ○ Not Run
  2. Harden Cron               ○ Not Run
  ...

▸ USERS
  5. Manage Users              ○ Not Run
  ...

Special Options:
  21. Run Security Scan (CyberPatriot checks)
  88. Run All Modules
  99. Generate Report
   0. Exit
```

### Running Individual Modules

**Option 1: Through orchestrator**
```bash
sudo python3 century_enhanced.py
# Select module number from menu
```

**Option 2: Direct execution (enhanced scripts)**
```bash
sudo bash hidden_users_enhanced.sh
```

**Option 3: Direct execution (original scripts)**
```bash
sudo bash hidden_users.sh
```

### Running Security Scan

```bash
# Through orchestrator
sudo python3 century_enhanced.py
# Select option 21

# Or directly in Python
sudo python3 -c "
from lib.cyberpatriot_checks import CyberPatriotChecker
from lib.logger import get_logger
logger = get_logger('security_scan')
checker = CyberPatriotChecker(logger)
results = checker.run_all_checks()
logger.close()
"
```

## Library Reference

### Python Logger API

```python
from lib.logger import get_logger, ActionType, LogLevel

# Create logger
logger = get_logger("my_module")

# Log messages
logger.info("Information message")
logger.success("Operation successful")
logger.warning("Warning message")
logger.error("Error occurred")
logger.critical("Critical issue")

# Log actions (tracked for reporting)
logger.log_action(
    ActionType.USER_REMOVED,
    "Removed unauthorized user",
    details={'username': 'baduser'},
    success=True
)

# Log security findings
logger.log_finding(
    "UNAUTHORIZED_USER",
    "CRITICAL",
    "User with UID 0 detected",
    details={'username': 'hacker', 'uid': 0}
)

# Generate summary and close
logger.close()
```

### Python Utils API

```python
from lib.utils import *

# User confirmation
if confirm_action("Proceed with operation?", default=True):
    # User confirmed
    pass

# Backup manager
backup_mgr = BackupManager("backups")
backup_mgr.backup_file("/etc/passwd", "Before user changes")

# Status messages
print_status("Operation successful", "success")
print_status("Warning occurred", "warning")
print_status("Error detected", "error")

# Section headers
print_section("User Management", Fore.CYAN)

# Command execution
returncode, stdout, stderr = run_command("ls -la", timeout=30)

# Menu creation
options = [
    ("opt1", "First option"),
    ("opt2", "Second option"),
]
selections = create_menu("Choose options", options, allow_multiple=True)
```

### Bash Functions API

```bash
#!/bin/bash
source lib/common_functions.sh

# Initialize logging
init_logging "my_module"

# Log messages
log_info "Information message"
log_success "Operation successful"
log_warning "Warning message"
log_error "Error occurred"

# Log actions
log_action "USER_REMOVED" "Removed user" "username=baduser"

# Log findings
log_finding "CRITICAL" "UNAUTHORIZED_USER" "User with UID 0" "username=hacker,uid=0"

# User confirmation
if confirm_action "Proceed with operation?" y; then
    # User confirmed
    log_info "User confirmed"
fi

# Backup files
backup_file "/etc/passwd" "Before user changes"

# Execute with logging
execute_command "apt-get update" "Update successful" "Update failed"

# Update status
status_success 5  # Mark line 5 in status.txt as success

# Generate report
generate_summary_report "my_module"
```

### Configuration API

```python
from lib.config import get_config

# Get global configuration
config = get_config()

# Access settings
log_dir = config.paths.log_dir
require_confirmation = config.safety.require_confirmation

# Modify settings
config.logging.min_level = "DEBUG"
config.backup.auto_backup = True

# Save configuration
config.save_to_file("config.json")
```

## Module Guide

### Enhanced vs Original Modules

**Enhanced modules** (e.g., `hidden_users_enhanced.sh`) include:
- ✅ Comprehensive logging
- ✅ Automatic backups
- ✅ User confirmations
- ✅ Error handling and recovery
- ✅ Detailed progress reporting
- ✅ Summary generation

**Original modules** (e.g., `hidden_users.sh`) are:
- ⚠️ Legacy scripts
- ⚠️ Limited error handling
- ⚠️ Basic logging
- ℹ️ Still functional but not recommended

### Creating a New Enhanced Module

```bash
#!/bin/bash
################################################################################
# Century Scripts - My New Module
# Description of what this module does
# Version 2.0
################################################################################

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common_functions.sh" || {
    echo "ERROR: Cannot load common functions library"
    exit 1
}

# Initialize module
MODULE_NAME="my_module"
init_logging "$MODULE_NAME"
readonly STATUS_LINE=25  # Your line number in status.txt

################################################################################
# Main Functions
################################################################################

do_something() {
    print_section "Doing Something"
    
    log_info "Starting operation..."
    
    # Backup before modifying
    backup_file "/etc/myconfig" "Before modification"
    
    # Perform operation with error handling
    if execute_command "some-command" "Command successful" "Command failed"; then
        log_action "CONFIG_CHANGED" "Modified configuration" "file=/etc/myconfig"
        return 0
    else
        log_error "Operation failed"
        return 1
    fi
}

################################################################################
# Main Execution
################################################################################

main() {
    require_root
    
    print_banner "My New Module" "$COLOR_BLUE"
    
    # Safety confirmation
    if ! confirm_action "Run this module?" y; then
        log_info "User cancelled"
        exit 2
    fi
    
    # Run operations
    if do_something; then
        status_success "$STATUS_LINE"
        generate_summary_report "$MODULE_NAME"
        exit 0
    else
        status_failed "$STATUS_LINE"
        exit 1
    fi
}

main "$@"
```

## Configuration

### config.json Structure

```json
{
  "paths": {
    "century_root": "/home/user/Linux/century",
    "log_dir": "/home/user/Linux/century/logging",
    "backup_dir": "/home/user/Linux/century/backups",
    "report_dir": "/home/user/Linux/century/reports"
  },
  "logging": {
    "console_output": true,
    "json_output": true,
    "min_level": "INFO",
    "log_rotation": true,
    "max_log_files": 50
  },
  "backup": {
    "auto_backup": true,
    "backup_before_modify": true,
    "max_backups_per_file": 10,
    "compression": false
  },
  "safety": {
    "require_confirmation": true,
    "require_explicit_yes": false,
    "allow_root_operations": true,
    "check_permissions_before_modify": true,
    "dry_run_mode": false
  },
  "security_checks": {
    "check_malware": true,
    "check_unauthorized_users": true,
    "check_suspicious_services": true,
    "check_startup_scripts": true,
    "check_suid_files": true,
    "check_world_writable": true,
    "check_empty_passwords": true,
    "check_duplicate_uids": true
  }
}
```

### Customizing Configuration

```python
# Create custom configuration
from lib.config import CenturyConfig

config = CenturyConfig()
config.safety.require_confirmation = False  # Auto-confirm all
config.logging.min_level = "DEBUG"  # Verbose logging
config.backup.auto_backup = True  # Always backup
config.save_to_file("config.json")
```

## Security Checks

### CyberPatriot Checks Module

The `cyberpatriot_checks.py` module provides comprehensive security scanning:

1. **Unauthorized Users**
   - Users with UID 0 (hidden root)
   - Users with empty passwords
   - Duplicate UIDs
   - Users with unusual shells

2. **Malware Indicators**
   - Suspicious processes
   - Excessive network connections
   - Executable files in /tmp

3. **Suspicious Services**
   - Insecure services (telnet, rsh, etc.)
   - Services on unusual/malicious ports

4. **SUID Files**
   - Unauthorized SUID binaries
   - SUID files in suspicious locations

5. **File Permissions**
   - World-writable files in sensitive locations

6. **Startup Scripts**
   - Suspicious patterns in rc.local
   - Recently modified systemd services

7. **Prohibited Content**
   - Media files (MP3, MP4, etc.)
   - Large files in user directories

### Running Security Checks

```bash
# Through orchestrator
sudo python3 century_enhanced.py
# Select option 21

# Direct execution
sudo python3 << 'EOF'
from lib.cyberpatriot_checks import CyberPatriotChecker
from lib.logger import get_logger

logger = get_logger("security_scan")
checker = CyberPatriotChecker(logger)
results = checker.run_all_checks()

print("\n=== Security Scan Results ===")
for check_name, findings in results.items():
    print(f"{check_name}: {len(findings)} findings")

logger.close()
EOF
```

## Logging and Reporting

### Log File Types

1. **Session Logs** (`logging/session_TIMESTAMP.log`)
   - Text format with timestamps
   - All log messages from a session
   - Color codes removed for file storage

2. **JSON Logs** (`logging/MODULE_TIMESTAMP.json`)
   - Machine-readable format
   - Structured data for analysis
   - Complete action and finding details

3. **Summary Files** (`logging/MODULE_summary.txt`)
   - Human-readable summaries
   - Action counts and statistics
   - Error and warning lists

### Report Structure

```
================================================================================
CENTURY SCRIPTS EXECUTION SUMMARY - module_name
Generated: 2025-11-18 12:34:56
================================================================================

ACTIONS PERFORMED: 15
  - FILE_MODIFIED: 5
  - USER_REMOVED: 3
  - SERVICE_DISABLED: 7

SECURITY FINDINGS: 8
  - CRITICAL: 2
  - HIGH: 3
  - MEDIUM: 3

ERRORS: 1
  - Failed to disable service xyz

WARNINGS: 2
  - User chose not to remove hidden root accounts
  - Manual review required for duplicate UIDs

FILES MODIFIED: 5
  - /etc/passwd
  - /etc/shadow
  - /etc/ssh/sshd_config
  - /etc/sysctl.conf
  - /etc/sudoers

LOG FILE: logging/session_20251118_123456.log
REPORT FILE: reports/module_summary_20251118_123456.txt

================================================================================
```

## Best Practices

### For CyberPatriot Competitions

1. **Initial Setup**
   ```bash
   # Clone repository
   cd ~/Linux/century
   
   # Run security scan first
   sudo python3 century_enhanced.py
   # Select option 21 (Security Scan)
   
   # Review findings carefully
   less logging/cyberpatriot_checks_*.log
   ```

2. **Execute Modules Systematically**
   ```bash
   # Start with system configuration
   # 1. Configure APT
   # 2. Harden Cron
   # 3. Set File Permissions
   
   # Then user security
   # 5. Manage Users
   # 6. Check Sudoers
   # 7. Change Passwords
   # 8. Set Password Policy
   
   # Network and services
   # 4. Setup Firewall
   # 10. Disable Services
   # 13. Harden SSH
   
   # System hardening
   # 12. Harden PAM
   # 14. Harden Sysctl
   # 16. Disable Core Dumps
   
   # Auditing
   # 17. Nmap Self Scan
   # 18. Find Bad Files
   # 19. ClamAV Scan
   ```

3. **Review Logs Regularly**
   ```bash
   # Check latest summary
   cat logging/*_summary.txt | tail -100
   
   # Review findings
   grep -r "CRITICAL\|HIGH" logging/
   ```

4. **Backup Important Files**
   ```bash
   # Backups are automatic, but you can list them
   ls -lh backups/session_*/
   ```

5. **Generate Final Report**
   ```bash
   # Through orchestrator
   sudo python3 century_enhanced.py
   # Select option 99 (Generate Report)
   ```

### For Script Development

1. **Always source common_functions.sh**
2. **Initialize logging at the start**
3. **Backup files before modification**
4. **Use confirm_action for dangerous operations**
5. **Log all actions and findings**
6. **Update status file on completion**
7. **Generate summary report**
8. **Handle errors gracefully**

## Troubleshooting

### Common Issues

**Issue: "Cannot load common functions library"**
```bash
# Ensure you're in the century directory
cd ~/Linux/century

# Check if lib/common_functions.sh exists
ls -l lib/common_functions.sh

# Make it executable
chmod +x lib/common_functions.sh
```

**Issue: "Permission denied"**
```bash
# Most modules require root
sudo python3 century_enhanced.py
sudo bash hidden_users_enhanced.sh
```

**Issue: "Module not found: colorama"**
```bash
# Install Python dependencies
pip3 install colorama
# Or system-wide
sudo apt-get install python3-colorama
```

**Issue: "Status file not found"**
```bash
# Create default status file
cd ~/Linux/century
echo -e "2\n2\n2\n2\n2\n2\n2\n2\n2\n2\n2\n2\n2\n2\n2\n2\n2\n2\n2\n2" > status.txt
```

### Debug Mode

**Enable debug logging in Python:**
```python
from lib.logger import get_logger, LogLevel
logger = get_logger("module", min_level=LogLevel.DEBUG)
```

**Enable verbose output in Bash:**
```bash
# Add to script
set -x  # Print commands as they execute
```

### Getting Help

```bash
# Check logs for errors
tail -100 logging/session_*.log

# Review summary
cat logging/*_summary.txt

# Check status
cat status.txt
```

## Advanced Features

### Dry Run Mode

```python
# Enable in config
from lib.config import get_config
config = get_config()
config.safety.dry_run_mode = True
config.save_to_file("config.json")

# Now scripts will simulate but not execute changes
```

### Custom Security Checks

```python
from lib.cyberpatriot_checks import CyberPatriotChecker
from lib.logger import get_logger

class MyCustomChecker(CyberPatriotChecker):
    def check_my_custom_rule(self):
        # Your custom security check
        findings = []
        # ... check logic ...
        return findings
```

### Batch Execution

```bash
# Run all modules non-interactively
sudo python3 << 'EOF'
from century_enhanced import CenturyOrchestrator

orchestrator = CenturyOrchestrator()
orchestrator.config.safety.require_confirmation = False
orchestrator.run_all_modules()
orchestrator.cleanup()
EOF
```

## Contributing

When adding new modules or features:

1. Follow the established patterns
2. Use the common function libraries
3. Add comprehensive logging
4. Include error handling
5. Document your changes
6. Test thoroughly

## License

Century Scripts - Enhanced CyberPatriot Hardening Suite
For educational and competition use.

## Support

For issues or questions:
- Check logs in `logging/` directory
- Review documentation
- Check status file for module execution status

---

**Version:** 2.0.0
**Last Updated:** 2025-11-18
**Compatibility:** Ubuntu 20.04+, Debian 10+
