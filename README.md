# Century - CyberPatriot Linux Hardening Framework

> **Comprehensive Linux security hardening toolkit for CyberPatriot competitions and professional system administrators**

[![Ubuntu](https://img.shields.io/badge/Ubuntu-22.04%20LTS-orange.svg)](https://ubuntu.com)
[![Python](https://img.shields.io/badge/Python-3.8+-green.svg)](https://python.org)
[![Bash](https://img.shields.io/badge/Bash-5.0+-yellow.svg)](https://www.gnu.org/software/bash/)

## 📋 Table of Contents

1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Installation](#installation)
4. [Quick Start](#quick-start)
5. [Core Components](#core-components)
6. [Hardening Modules](#hardening-modules)
7. [Python Libraries](#python-libraries)
8. [Configuration](#configuration)
9. [Security Features](#security-features)
10. [Baselining System](#baselining-system)
11. [Usage Examples](#usage-examples)
12. [Best Practices](#best-practices)
13. [File Structure](#file-structure)
14. [Contributing](#contributing)

---

## 🚀 Overview

**Century** is a modular, comprehensive Linux hardening framework designed specifically for CyberPatriot competitions and professional Linux system security. The framework provides 31+ hardening modules, a sophisticated Python orchestration system, and extensive security auditing capabilities.

### Key Features

✅ **Comprehensive Security Coverage**
- 31+ hardening modules covering all aspects of Linux security
- User account auditing and management
- Service lockdown and hardening
- Network security and firewall configuration
- Kernel parameter tuning (80+ sysctl parameters)
- SSH and PAM security hardening
- CIS benchmark compliance (4 dedicated modules)
- Malware and rootkit detection
- File permission enforcement

✅ **Professional Architecture**
- Python-based orchestration system (century.py)
- Modular bash library (common.sh) with 15+ utility functions
- Comprehensive logging framework with JSON/text output
- Automatic backup system before all modifications
- Configuration management via JSON
- Status tracking across all modules
- Color-coded interactive menus

✅ **Competition-Optimized**
- CyberPatriot-specific security checks
- Risk-based categorization (CRITICAL/HIGH/MEDIUM/LOW)
- Rapid vulnerability identification
- Time-efficient execution (12-25 min for core hardening)
- Comprehensive reporting system

---

## 🏗️ Architecture

### Directory Structure

```
Linux/
├── century/                           # Main hardening framework directory
│   ├── century.py                     # Python orchestrator (622 lines)
│   ├── common.sh                      # Bash utility library (372 lines)
│   ├── initialize.sh                  # Environment setup script
│   ├── config.json                    # Configuration file
│   ├── status.txt                     # Module execution tracking
│   │
│   ├── lib/                           # Python libraries
│   │   ├── logger.py                  # Logging framework (416 lines)
│   │   ├── utils.py                   # Utility functions (555 lines)
│   │   ├── config.py                  # Configuration management (293 lines)
│   │   ├── cyberpatriot_checks.py     # Security checker (730+ lines)
│   │   └── common_functions.sh        # Legacy bash library (715 lines)
│   │
│   ├── lists/                         # Configuration lists
│   │   ├── malicious_apps.txt         # Prohibited software (~140 entries)
│   │   ├── games.txt                  # Games to remove
│   │   ├── non_critical_services.txt  # Services safe to disable
│   │   └── rootkits_backdoors.txt     # Known malware signatures
│   │
│   ├── hardened/                      # Hardened configuration templates
│   │   ├── sshd_config                # Secure SSH configuration
│   │   ├── sysctl.conf                # Kernel security parameters
│   │   ├── login.defs                 # Password/login policies
│   │   ├── pwquality.conf             # Password complexity rules
│   │   ├── sources.list               # Secure APT sources
│   │   └── vsftpd.conf                # FTP server configuration
│   │
│   ├── baselining/                    # System baseline snapshots (~2000 files)
│   │   ├── etc/                       # Complete /etc directory snapshot
│   │   ├── pam.d/                     # PAM configuration snapshots
│   │   ├── sources.list               # Original APT sources
│   │   ├── sshd_config                # Original SSH config
│   │   ├── sysctl.conf                # Original kernel parameters
│   │   └── ... (extensive system state)
│   │
│   ├── logging/                       # Log files (auto-created)
│   ├── backups/                       # File backups (auto-created)
│   ├── copies/                        # Temporary file copies
│   │
│   ├── System Hardening Scripts:
│   │   ├── fixing_apt.sh              # APT configuration
│   │   ├── cron_hardening.sh          # Cron security
│   │   ├── permissions.sh             # File permissions (340 lines)
│   │   ├── disable_core_dumps.sh      # Core dump control
│   │   └── update_policy.sh           # Automatic updates
│   │
│   ├── Network Security Scripts:
│   │   ├── ufw.sh                     # Firewall (400+ lines, 27+ ports)
│   │   ├── sshd_hardening.sh          # SSH hardening (450+ lines)
│   │   ├── sysctl_hardening.sh        # Kernel params (500+ lines, 80+ params)
│   │   └── nmap.sh                    # Port scanning (200 lines)
│   │
│   ├── User Management Scripts:
│   │   ├── hidden_users.sh            # User auditing (390 lines, 9 checks)
│   │   ├── users.sh                   # User management
│   │   ├── sudoers.sh                 # Sudoers auditing
│   │   ├── passwords.sh               # Password changes
│   │   ├── password_policy.sh         # Password policies
│   │   ├── groups.sh                  # Group management (200+ lines)
│   │   └── display_manager.sh         # Display manager hardening
│   │
│   ├── Service & Software Scripts:
│   │   ├── services.sh                # Service management (380 lines, 50+ services)
│   │   └── remove_hacking_tools.sh    # Remove prohibited software
│   │
│   ├── Authentication Scripts:
│   │   └── pam_hardening.sh           # PAM configuration
│   │
│   ├── Application Scripts:
│   │   ├── apache.sh                  # Apache hardening
│   │   └── browser.sh                 # Browser security
│   │
│   ├── Security Auditing Scripts:
│   │   ├── clamav.sh                  # Antivirus scanning
│   │   ├── stegseek.sh                # Steganography detection
│   │   ├── locate_files.sh            # File discovery
│   │   ├── rootkits_backdoors.sh      # Rootkit detection (420 lines)
│   │   └── suid.sh                    # SUID file auditing (280+ lines)
│   │
│   ├── CIS Benchmark Scripts (NEW):
│   │   ├── auditd_hardening.sh        # System auditing (280+ lines, CIS 4.1)
│   │   ├── filesystem_hardening.sh    # Filesystem security (300+ lines, CIS 1.1)
│   │   ├── bootloader_hardening.sh    # GRUB security (260+ lines, CIS 1.4)
│   │   └── access_control_hardening.sh # AppArmor MAC (290+ lines, CIS 1.6)
│   │
│   └── Utility Scripts:
│       ├── kernel.sh                  # Kernel management
│       ├── clean_kernels.sh           # Remove old kernels
│       └── baselining.sh              # System baselining
│
└── Testing/                           # Test scripts
    ├── test1.sh                       # General testing
    ├── colour.sh / colour.py          # Color output demos
    ├── create_hidden_users.sh         # Test user creation
    └── create_users.sh                # Regular user creation
```

### Statistics

- **Total Files in Century**: 3000+ files
- **Main Scripts**: 37 shell scripts
- **Python Files**: 5 modules
- **Total Lines of Code**: 7828+ lines (main scripts only)
- **Baselining Files**: ~2000 system configuration snapshots
- **Python Library Lines**: ~2700+ lines
- **Configuration Lists**: 4 files with 140+ malicious applications

---

## 🔧 Installation

### Prerequisites

```bash
# Ubuntu Server 22.04 LTS (primary target)
# Compatible with Ubuntu 20.04, Debian 10+, and similar distributions

# Update system
sudo apt-get update && sudo apt-get upgrade -y

# Install Python 3 and pip
sudo apt-get install -y python3 python3-pip

# Install required Python package
pip3 install colorama

# Optional but recommended tools
sudo apt-get install -y git vim wget curl

# Note: nmap is useful for security scanning but may be restricted in some environments
# Install only if permitted by your organization
sudo apt-get install -y nmap
```

### Clone Repository

```bash
# Clone the repository
cd ~
git clone https://github.com/Batman-0102/Linux.git
cd Linux/century

# Make scripts executable
chmod +x *.sh *.py

# Run initialization script
sudo bash initialize.sh
```

---

## ⚡ Quick Start

### Running the Orchestrator

```bash
cd ~/Linux/century
sudo python3 century.py
```

The interactive menu provides access to 31 modules organized by category:

### Module Categories

**System Hardening** (Modules 1-3, 11, 17-18)
- Configure APT package manager
- Harden Cron scheduled tasks
- Set file permissions
- Configure automatic updates
- Disable core dumps
- Remove old kernels

**Network Security** (Modules 4, 13-14, 19)
- Setup UFW firewall (27+ blocked ports)
- Harden SSH daemon (modern crypto)
- Harden kernel parameters (80+ sysctl params)
- Nmap port scanning

**User Management** (Modules 5-8, 15, 23-24)
- Manage users
- Check sudoers configuration
- Change passwords
- Set password policies
- Harden display manager
- Audit user security (9 comprehensive checks)
- Manage groups

**Services & Software** (Modules 9-10, 16)
- Remove hacking tools and games
- Disable insecure services (50+ service checks)
- Harden Apache web server

**Authentication** (Module 12)
- Harden PAM configuration

**Security Auditing** (Modules 20-22, 25-26)
- Find suspicious files
- ClamAV antivirus scan
- Stegseek steganography detection
- Audit SUID/SGID files
- Rootkit detection (multi-scanner)

**CIS Benchmark Hardening** (Modules 28-31)
- Auditd hardening (CIS 4.1) - 80+ audit rules
- Filesystem hardening (CIS 1.1) - Mount options, sticky bits
- Bootloader hardening (CIS 1.4) - GRUB password protection
- Access control (CIS 1.6) - AppArmor MAC enforcement

**Browser Security** (Module 27)
- Configure browser security settings

**Special Options**
- **Option 77**: Run comprehensive security scan
- **Option 88**: Run all modules sequentially
- **Option 99**: Generate detailed report
- **Option 0**: Exit

---

## 🎯 Core Components

### 1. Century Orchestrator (century.py)

The main orchestration system provides:
- Interactive menu with 31 modules
- Module execution management
- Status tracking and persistence
- Comprehensive security scanning
- Report generation
- Batch execution mode
- Color-coded status indicators

**Key Features:**
- Automatic backup before modifications
- Configuration validation
- Root privilege verification
- User confirmation prompts
- Detailed logging (JSON + text)
- Session persistence via status.txt

### 2. Common Library (common.sh)

Provides shared functionality for all bash scripts:

**Error Handling:**
- Strict bash mode (`set -euo pipefail`)
- Error trapping with line numbers
- Safe command execution

**Core Functions:**
- `require_root()` - Root privilege verification
- `command_exists()` - Command availability checking
- `backup_file()` - Timestamped file backups
- `safe_execute()` - Non-fatal command execution
- `disable_service()` - Safe service management
- `toggle_service()` - Service state toggling
- `YN_prompt()` - User confirmation prompts
- `logging_command()` - Command execution with logging
- `status_success()` - Module status tracking
- `check_permissions()` - File permission verification

**Exported Variables:**
- Color codes (16 foreground + 16 background colors)
- Text formatting (bold, dim, blink)
- Directory paths (SCRIPT_DIR, CENTURY_ROOT, LOGGING_DIR)
- Primary user detection (handles sudo context)

### 3. Initialization Script (initialize.sh)

Sets up the Century environment:
- Creates required directories
- Displays ASCII banner
- Runs startup checks
- Captures system state (dmesg)
- Prepares logging infrastructure

---

## 📦 Hardening Modules

### System Hardening

#### fixing_apt.sh - APT Configuration
- Updates package sources to secure mirrors
- Configures automatic security updates
- Installs and configures unattended-upgrades
- Verifies APT source authentication

#### cron_hardening.sh - Cron Security
- Restricts cron access with `/etc/cron.allow`
- Removes `/etc/cron.deny`
- Sets proper permissions on cron directories
- Audits existing cron jobs for suspicious entries

#### permissions.sh - File Permissions (340 lines)
- World-writable file detection and fixing
- Unowned file identification
- Critical system file permission enforcement
- Executable detection in /tmp and /var/tmp
- Home directory permission auditing
- Smart permission dictionary with validation

#### disable_core_dumps.sh - Core Dump Control
- Disables apport crash reporting
- Configures systemd-coredump
- Sets kernel core dump limits
- Prevents core dumps from revealing sensitive data

#### update_policy.sh - Automatic Updates
- Configures unattended-upgrades
- Sets automatic security update policies
- Configures update notifications

### Network Security

#### ufw.sh - Firewall (400+ lines)
**10-Step Hardening Process:**
1. UFW installation verification
2. Current status display
3. Configuration backup
4. Secure default policies (deny incoming, allow outgoing)
5. Block 27+ insecure ports
6. SSH rate limiting (6 attempts/30 seconds)
7. IPv6 protection
8. Logging configuration
9. Custom port management
10. Activation and verification

**Blocked Ports:**
- Telnet (23), FTP (21/20), TFTP (69)
- RPC (111), NetBIOS (137-139), SMB (445)
- Databases (1433, 1521, 3306, 5432, 6379, 27017)
- RDP (3389), VNC (5900)
- Backdoor ports (1337, 31337)
- And many more

#### sshd_hardening.sh - SSH Security (450+ lines)
**10-Step Enterprise Hardening:**
1. Configuration backup
2. Template application
3. Core security settings
4. Cryptographic hardening
5. Access control configuration
6. User/group restrictions
7. File permission hardening
8. Configuration validation
9. Service restart
10. Verification and summary

**Security Features:**
- Root login disabled
- Empty passwords blocked
- Maximum 3 authentication attempts
- Modern ciphers only (chacha20-poly1305, aes256-gcm)
- Strong MACs (hmac-sha2-512-etm, hmac-sha2-256-etm)
- Secure KEX (curve25519-sha256, diffie-hellman-group16-sha512)
- Modern host keys (ed25519, rsa-sha2-512/256)
- Timeout configurations (60s login grace, client alive checks)

#### sysctl_hardening.sh - Kernel Parameters (500+ lines)
**7-Step Comprehensive Hardening:**
1. Configuration backup
2. Template application
3. Century config creation (`/etc/sysctl.d/99-century-hardening.conf`)
4. IPv6 configuration choice
5. Parameter application
6. Critical parameter verification
7. Summary and reporting

**80+ Security Parameters:**
- **Network IPv4:** IP spoofing protection, SYN flood protection, ICMP redirect blocking, source routing disabled, Martian packet logging, ARP filtering
- **Network IPv6:** Forwarding control, redirect blocking, source routing disabled, RA configuration
- **Kernel Security:** ASLR (level 2), kernel pointer restrictions, dmesg restrictions, ptrace restrictions, SysRq disabled
- **Filesystem:** Protected symlinks/hardlinks/FIFOs/regular files, SUID dump disabled
- **TCP/IP Stack:** Keepalive tuning, connection limits, window scaling

#### nmap.sh - Port Scanning (200 lines)
**4-Stage Scanning:**
1. Quick scan (top 1000 ports)
2. Full port scan (all 65535 ports)
3. Service version detection
4. Vulnerability scanning (optional)

### User Management

#### hidden_users.sh - User Security Auditing (390 lines)
**9 Comprehensive Security Checks:**

1. **Hidden Root Accounts** (CRITICAL)
   - Detects UID 0 users other than 'root'
   - Automatic remediation via UID change or removal
   - Backup before modifications

2. **Empty Passwords** (CRITICAL)
   - Scans /etc/shadow for blank password fields
   - Account locking or removal options

3. **Duplicate UIDs** (HIGH)
   - Identifies users sharing the same UID
   - Prevents identity confusion attacks

4. **Duplicate Usernames** (HIGH)
   - Detects multiple entries with same username
   - Prevents authentication bypasses

5. **Unusual Login Shells** (MEDIUM)
   - Identifies suspicious shell assignments
   - Detects potential backdoors

6. **Suspicious Home Directories** (MEDIUM)
   - Checks for unusual home directory locations
   - Identifies privilege escalation attempts

7. **Missing Home Directories** (INFO)
   - Identifies users without home directories
   - Helps maintain system integrity

8. **Password Aging** (MEDIUM)
   - Checks password expiration settings
   - Enforces password change policies

9. **Login Verification** (INFO)
   - Verifies user login capabilities
   - Identifies locked or disabled accounts

**Safety Features:**
- Comprehensive backups (passwd, shadow, group)
- UID change before user removal
- Force removal fallback
- Detailed logging to separate files
- Risk-based categorization
- Action tracking

#### groups.sh - Group Management (200+ lines)
- Privileged group membership checks (sudo, admin, root, wheel)
- Duplicate GID detection
- Empty group identification
- Multi-group privilege escalation detection
- Comprehensive group auditing

#### sudoers.sh - Sudoers Auditing
- NOPASSWD entry detection
- Sudoers file permission verification
- UID 0 account audit
- Unsafe sudo configuration identification

#### passwords.sh - Password Management
- Bulk password updates for users
- Secure password entry
- Password complexity verification
- User selection interface

#### password_policy.sh - Password Policies
- Password aging configuration
- Complexity requirements (PAM pwquality)
- Password history enforcement
- Account lockout policies

#### display_manager.sh - Display Manager Hardening
- GDM3 security configuration
- LightDM hardening
- Auto-login disable
- User list hiding
- Restart prompts

### Services & Software

#### services.sh - Service Management (380 lines)
**Risk-Based Service Categorization:**

**CRITICAL Services** (Auto-disable with masking):
- telnet, telnetd - Plaintext terminal access
- ftp, vsftpd - Plaintext file transfer
- tftp, tftpd-hpa - Trivial FTP (no authentication)
- rsh-server, rsh-client, rlogin, rexec - Remote shell (plaintext)
- nis, ypserv, ypbind - Network Information Service

**HIGH Risk Services** (Prompted):
- rpcbind, nfs-server, nfs-kernel-server - RPC/NFS services
- slapd - LDAP server
- dhcpd, isc-dhcp-server - DHCP server
- bind9, named - DNS server
- snmpd - SNMP service
- xdebug, debug - Debug services

**MEDIUM Risk Services**:
- samba, smbd, nmbd - SMB file sharing
- avahi-daemon - Service discovery
- cups, cupsd - Print services
- postfix, sendmail, exim4 - Mail servers
- dovecot - IMAP/POP3 server
- mysql, postgresql, mongodb, redis - Database servers

**LOW Risk Services**:
- ssh-agent, bluetooth - Optional services
- rsync - File synchronization

**Features:**
- Service status detection (active/enabled/inactive/disabled)
- Automatic masking for CRITICAL services
- Network listener enumeration
- Comprehensive service tracking
- Status-aware disable operations

#### remove_hacking_tools.sh - Software Removal
Removes prohibited software from lists:
- **malicious_apps.txt**: 140+ hacking tools and exploits
  - netcat variants (nc, ncat, netcat, pnetcat)
  - Password crackers (john, hashcat, hydra, medusa)
  - Network scanners (nmap, masscan, zmap)
  - Exploitation frameworks (metasploit, armitage)
  - Wireless tools (aircrack-ng, reaver, wifite)
  - Web tools (sqlmap, burpsuite, nikto)
  - Sniffers (wireshark, tcpdump, ettercap)
  - And many more...

- **games.txt**: Games and entertainment software
- Non-essential packages
- Development tools (if specified)

### Authentication

#### pam_hardening.sh - PAM Configuration
- Password quality rules (pwquality/cracklib)
- Password history enforcement (remember=5)
- Account lockout policies (faillock/tally2)
- Password complexity requirements
- Authentication logging

### Applications

#### apache.sh - Apache Hardening
- Security headers (X-Frame-Options, X-XSS-Protection)
- ServerTokens configuration
- Disable risky modules
- Directory traversal protection
- File upload restrictions

#### browser.sh - Browser Security
- Firefox security configuration
- Chrome/Chromium settings
- Privacy enhancements
- Tracking protection

### Security Auditing

#### clamav.sh - Antivirus
- ClamAV installation
- Database updates (freshclam)
- Full system scan
- Malware detection and quarantine
- Detailed scan reports

#### stegseek.sh - Steganography Detection
- Image file scanning
- Hidden data detection
- Wordlist-based extraction
- Comprehensive reporting

#### locate_files.sh - File Discovery
- Media file detection (images, audio, video)
- SUID/SGID file enumeration
- Configuration file backup detection
- Suspicious file pattern matching
- Hidden file discovery

#### rootkits_backdoors.sh - Rootkit Detection (420 lines)
**Multi-Scanner Support:**
- rkhunter - Rootkit Hunter
- chkrootkit - Check Rootkit
- lynis - Security auditing
- clamav - Antivirus scanning

**Additional Checks:**
- Suspicious process detection (high CPU/memory)
- Hidden file scanning in /dev, /tmp, /var/tmp
- Backdoor port detection (1337, 31337, 4444, 12345, etc.)
- Suspicious cron job auditing
- Modified system binary detection
- Kernel module analysis

#### suid.sh - SUID File Auditing (280+ lines)
**Comprehensive SUID/SGID Management:**
- Whitelist of 40+ safe SUID binaries
- Dangerous binary detection (30+ risky commands)
- GTFOBins reference integration
- Automated remediation with chmod
- SGID file auditing
- Permission verification
- Detailed logging and reporting

**Safe SUID Binaries:**
- /usr/bin/sudo, /usr/bin/pkexec
- /usr/bin/passwd, /usr/bin/chsh, /usr/bin/chfn
- /bin/mount, /bin/umount, /bin/su
- /usr/bin/newgrp, /usr/bin/gpasswd
- And more...

**Dangerous Binaries to Remove SUID:**
- /usr/bin/find, /usr/bin/vim, /usr/bin/less
- /usr/bin/nmap, /usr/bin/python*
- /usr/bin/perl, /usr/bin/ruby
- /usr/bin/gcc, /usr/bin/nc
- And more...

### CIS Benchmark Hardening

#### auditd_hardening.sh - System Auditing (280+ lines, CIS 4.1)
**80+ Comprehensive Audit Rules:**
- Sudoers file changes monitoring
- Login/logout event tracking
- Time modification detection
- User/group modification tracking
- Network configuration monitoring
- MAC policy modification detection
- File permission change auditing
- Unauthorized access attempt logging
- Privileged command execution tracking
- File system mount monitoring
- File deletion auditing
- Kernel module loading/unloading tracking
- Immutable audit configuration (requires reboot to modify)

**CIS Coverage:** 4.1.1 through 4.1.17

#### filesystem_hardening.sh - Filesystem Security (300+ lines, CIS 1.1)
**Mount Option Hardening:**
- /tmp configured with nodev, nosuid, noexec
- /dev/shm shared memory security options
- /var/tmp hardening
- /home partition nodev configuration
- Sticky bit on world-writable directories
- Automounting disable
- USB storage disable option
- Separate partition verification

**CIS Coverage:** 1.1.2 through 1.1.23

#### bootloader_hardening.sh - GRUB Security (260+ lines, CIS 1.4)
**Bootloader Protection:**
- GRUB password with PBKDF2 encryption
- grub.cfg permissions (0400)
- Single user mode authentication
- GRUB recovery mode disable
- Kernel hardening parameters (audit=1)
- Comprehensive verification and testing

**CIS Coverage:** 1.4.1 through 1.4.4

#### access_control_hardening.sh - AppArmor MAC (290+ lines, CIS 1.6)
**Mandatory Access Control:**
- AppArmor installation and enabling
- GRUB bootloader configuration for AppArmor
- Profile enforcement
- Service profile configuration
- Profile status checking
- Usage tips and troubleshooting

**CIS Coverage:** 1.6.1.1 through 1.6.1.4

### Utilities

#### kernel.sh - Kernel Management
- New kernel installation
- GRUB update
- Reboot scheduling

#### clean_kernels.sh - Kernel Cleanup
- Old kernel removal
- GRUB configuration update
- Boot partition cleanup
- Safe removal with current kernel protection

#### baselining.sh - System Baselining
- Create system state snapshot
- Compare with previous baseline
- Meld-based comparison
- Track configuration changes

---

## 🐍 Python Libraries

### logger.py - Logging Framework (416 lines)

**Comprehensive Logging System:**
- Multiple log levels (DEBUG, INFO, WARNING, ERROR, CRITICAL, SUCCESS)
- Dual output (text + JSON)
- Color-coded console output
- Action tracking for reporting
- Security finding classification
- Automatic log rotation
- Summary report generation

**Action Types:**
- FILE_MODIFIED, USER_REMOVED, USER_ADDED
- SERVICE_DISABLED, SERVICE_ENABLED
- PACKAGE_INSTALLED, PACKAGE_REMOVED
- PERMISSION_CHANGED, CONFIG_CHANGED
- FIREWALL_RULE_ADDED
- VULNERABILITY_FOUND, MALWARE_DETECTED, BACKDOOR_DETECTED
- COMMAND_EXECUTED, ERROR_OCCURRED

**Usage Example:**
```python
from lib.logger import get_logger, ActionType

logger = get_logger("my_module")
logger.info("Starting hardening")
logger.log_action(ActionType.SERVICE_DISABLED, "Disabled telnet")
logger.log_finding("UNAUTHORIZED_SERVICE", "HIGH", "Telnet was running")
logger.close()
```

### utils.py - Utility Functions (555 lines)

**BackupManager Class:**
- Automatic file backups
- Timestamped snapshots
- Metadata tracking
- Restore capability
- Session-based organization

**User Interaction:**
- `confirm_action()` - User confirmation prompts
- `print_banner()` - Formatted banners
- `print_section()` - Section headers
- `print_status()` - Status messages with icons
- `create_menu()` - Interactive menus
- `progress_bar()` - Progress visualization

**File Operations:**
- `safe_file_write()` - Write with backup
- `append_to_file()` - Append content
- `read_file_lines()` - Read and parse files

**System Operations:**
- `run_command()` - Execute shell commands
- `is_root()` - Root privilege check
- `require_root()` - Enforce root requirement
- `get_current_user()` - Get real user (handles sudo)
- `check_command_exists()` - Command availability
- `install_package()` - APT package installation

### config.py - Configuration Management (293 lines)

**Dataclass-Based Configuration:**
- PathConfig - Directory paths
- LoggingConfig - Logging behavior
- BackupConfig - Backup settings
- SafetyConfig - Safety checks
- SecurityChecksConfig - Security scanning
- ServiceConfig - Service management

**Configuration Features:**
- JSON-based configuration file
- Default value handling
- Path resolution (relative to absolute)
- Directory creation
- Global configuration singleton
- Environment-aware (handles sudo context)

**Configuration File (config.json):**
```json
{
  "paths": {
    "century_root": "/home/$USER/Linux/century/",
    "log_dir": "logging",
    "backup_dir": "backups"
  },
  "logging": {
    "console_output": true,
    "json_output": true,
    "min_level": "INFO"
  },
  "backup": {
    "auto_backup": true,
    "backup_before_modify": true
  },
  "safety": {
    "require_confirmation": true,
    "dry_run_mode": false
  },
  "security_checks": {
    "check_malware": true,
    "check_unauthorized_users": true,
    "check_suspicious_services": true
  },
  "service": {
    "auto_disable_insecure": false,
    "services_blacklist": ["telnet", "rsh", "tftp"]
  }
}
```

### cyberpatriot_checks.py - Security Checker (730+ lines)

**Comprehensive Security Checks:**

**1. Unauthorized Users Detection:**
- Hidden root accounts (UID 0)
- Empty passwords
- Duplicate UIDs
- Duplicate usernames
- Unusual login shells
- Suspicious home directories

**2. Malware Indicators:**
- Suspicious processes (150+ patterns)
  - Netcat variants
  - Crypto miners
  - Malware/backdoors
  - Reverse shells
  - Obfuscated names
  - Webshells
- High CPU/memory processes
- Network connection analysis

**3. Service Security:**
- Insecure service detection
- Listening port analysis
- Service on malicious ports
- Unnecessary network services

**4. File System Security:**
- SUID/SGID file enumeration
- World-writable files
- Unowned files
- Critical file permissions
- Executable files in /tmp

**5. Network Security:**
- Active connections monitoring
- Suspicious port listeners
- Firewall status
- Open ports analysis

**6. Startup Scripts:**
- Cron job analysis
- Systemd service auditing
- Suspicious pattern detection
- Init script verification

**7. Prohibited Software:**
- Hacking tool detection
- Game software identification
- Media player checking
- Development tool auditing

---

## ⚙️ Configuration

### Lists Directory

#### malicious_apps.txt (~140 entries)
Comprehensive list of prohibited software:
```
# Network Analysis Tools
nmap
masscan
zmap
hping3

# Password Crackers
john
hashcat
hydra
medusa
ncrack

# Exploitation Frameworks
metasploit-framework
armitage
beef-xss

# Wireless Tools
aircrack-ng
reaver
wifite
kismet

# Web Application Testing
sqlmap
burpsuite
nikto
wpscan

# Sniffers
wireshark
tcpdump
ettercap
dsniff

# Netcat Variants
netcat
nc
ncat
socat

# And 100+ more...
```

#### games.txt
List of games to remove for policy compliance

#### non_critical_services.txt
Services safe to disable:
```
avahi-daemon
bluetooth
cups
```

#### rootkits_backdoors.txt
Known rootkit and backdoor signatures

### Hardened Templates

#### sshd_config
- Protocol 2 enforcement
- Root login disabled
- Public key authentication configuration
- Modern cipher suites
- Verbose logging
- Login grace time limits
- Max auth tries restriction

#### sysctl.conf
- IP spoofing protection
- TCP SYN cookies
- IP forwarding disabled
- ICMP redirect protection
- Source routing disabled
- Martian packet logging
- IPv6 security

#### login.defs
- Password aging (PASS_MAX_DAYS, PASS_MIN_DAYS)
- Password length (PASS_MIN_LEN)
- Faillog enabling
- Unknown user logging
- Umask settings
- SU/SULOG configuration

#### pwquality.conf
- Minimum password length (8)
- Character class requirements
- Digit requirement (dcredit=-1)
- Uppercase requirement (ucredit=-1)
- Lowercase requirement (lcredit=-1)
- Special character requirement (ocredit=-1)
- Maximum repeat characters (2)
- Dictionary checking enabled

#### sources.list
- Official Ubuntu mirrors
- Security updates enabled
- Backports configured
- Source packages available

#### vsftpd.conf
- Anonymous FTP disabled
- Local user enable controlled
- Write enable configuration
- Logging enabled
- Chroot jail options

---

## 🔒 Security Features

### User Security
✅ Hidden root account detection (UID 0 != root)  
✅ Empty password identification  
✅ Duplicate UID/username detection  
✅ Unusual shell detection (backdoors)  
✅ NOPASSWD sudo entry detection  
✅ Suspicious home directory checking  
✅ Password aging enforcement  
✅ Login capability verification  
✅ Group privilege escalation detection

### Malware Detection
✅ 150+ suspicious process patterns  
✅ Crypto miner detection  
✅ Backdoor identification  
✅ Reverse shell detection  
✅ Webshell identification  
✅ Excessive network connection analysis  
✅ Executable detection in /tmp, /dev/shm  
✅ ClamAV virus scanning  
✅ Multi-scanner rootkit detection

### Service Security
✅ 50+ insecure service checks  
✅ Risk-based categorization (CRITICAL→LOW)  
✅ Service masking for critical threats  
✅ Network listener enumeration  
✅ Port-based threat detection  
✅ Unnecessary service identification

### File System Security
✅ SUID/SGID file auditing (40+ safe binaries whitelisted)  
✅ Dangerous SUID binary detection (30+ risky commands)  
✅ World-writable file detection  
✅ Unowned file discovery  
✅ Critical system file permission enforcement  
✅ Home directory permission auditing  
✅ GTFOBins reference integration

### Network Hardening
✅ UFW firewall with 27+ blocked ports  
✅ SSH hardening (modern crypto, root disabled)  
✅ 80+ kernel security parameters (sysctl)  
✅ ARP spoofing protection  
✅ IPv6 hardening  
✅ TCP SYN flood protection  
✅ IP spoofing prevention  
✅ ICMP redirect blocking

### Authentication Hardening
✅ Strong password policies (PAM pwquality)  
✅ Password aging configuration  
✅ Password history enforcement (remember=5)  
✅ Account lockout policies  
✅ Password complexity requirements  
✅ Multi-factor authentication support

### CIS Benchmark Compliance
✅ System auditing (CIS 4.1) - 80+ audit rules  
✅ Filesystem security (CIS 1.1) - Mount hardening  
✅ Bootloader security (CIS 1.4) - GRUB protection  
✅ Access control (CIS 1.6) - AppArmor MAC

### Startup Security
✅ Cron job auditing  
✅ Systemd service analysis  
✅ Suspicious pattern detection  
✅ Init script permissions  
✅ Autostart entry verification

---

## 📂 Baselining System

The Century framework includes a comprehensive system baselining capability with ~2000 files capturing the complete system state:

### Baselining Directory Structure

**Complete /etc Directory Snapshot:**
- All configuration files
- PAM configurations
- Network settings
- Service configurations
- Application configs
- System policies

**Key Baseline Files:**
- Apache configuration
- APT sources and preferences
- Cron configurations
- DNS resolver settings
- Environment variables
- Firewall rules
- Group definitions
- Host files
- Login policies
- Network interfaces
- PAM rules
- Password policies
- Profile scripts
- Rsyslog configuration
- SSH daemon config
- Sudoers file
- Sysctl parameters
- User definitions
- VSFTPD configuration
- And 1900+ more files

### Baselining Usage

```bash
# Create initial baseline
sudo bash baselining.sh

# Compare current state with baseline
# Uses Meld for visual diff
```

### Baseline Categories

1. **System Configuration**
   - /etc/environment
   - /etc/hostname
   - /etc/hosts
   - /etc/timezone
   - /etc/profile

2. **User Management**
   - /etc/passwd
   - /etc/shadow
   - /etc/group
   - /etc/gshadow
   - /etc/login.defs
   - /etc/security/*

3. **Network Configuration**
   - /etc/network/*
   - /etc/resolv.conf
   - /etc/hosts.allow
   - /etc/hosts.deny
   - /etc/iptables/

4. **Service Configurations**
   - /etc/systemd/
   - /etc/init.d/
   - /etc/cron.*
   - /etc/rc.*

5. **Application Settings**
   - /etc/apache2/
   - /etc/ssh/
   - /etc/pam.d/
   - /etc/sudoers
   - /etc/apt/

6. **Security Policies**
   - /etc/apparmor.d/
   - /etc/audit/
   - /etc/selinux/

---

## 💡 Usage Examples

### Basic Module Execution

```bash
# Run a single module
sudo python3 century.py
# Select option 4 for firewall setup

# Run in batch mode
sudo python3 century.py
# Select option 88 to run all modules
```

### Manual Script Execution

```bash
# Execute individual scripts
sudo bash ufw.sh
sudo bash sshd_hardening.sh
sudo bash sysctl_hardening.sh
```

### Security Scan

```bash
# Comprehensive security scan
sudo python3 century.py
# Select option 77
```

### Using Python Libraries

```python
from lib.logger import get_logger, ActionType
from lib.utils import BackupManager, confirm_action

# Initialize logging
logger = get_logger("custom_hardening")

# Create backup manager
backup_mgr = BackupManager()

# Backup a file
backup_mgr.backup_file("/etc/ssh/sshd_config", "Before SSH hardening")

# Log actions
logger.log_action(ActionType.CONFIG_CHANGED, 
                  "Modified SSH configuration",
                  details={"file": "/etc/ssh/sshd_config"})

# User confirmation
if confirm_action("Apply changes?", default=True):
    logger.success("Changes applied")

# Close logger
logger.close()
```

### Using Bash Functions

```bash
#!/bin/bash
source common.sh

require_root

# Backup configuration
backup_file "/etc/sysctl.conf"

# Execute with logging
logging_command "sysctl -p" \
    "Kernel parameters applied" \
    "Failed to apply parameters" \
    "sysctl_hardening"

# User confirmation
if YN_prompt "Continue with hardening?" Y; then
    disable_service "telnet"
    safe_execute "systemctl daemon-reload" "Reload systemd"
fi

# Update status
status_success 14  # Module 14
```

---

## 🎯 Best Practices

### For CyberPatriot Competitions

**Pre-Competition:**
1. Install all dependencies
2. Test framework on practice VMs
3. Review module execution order
4. Familiarize with security checks
5. Practice manual interventions

**During Competition (50-minute round):**

**Phase 1: Assessment (5 min)**
```bash
sudo python3 century.py  # Select option 77 (Security Scan)
```

**Phase 2: Critical Security (10 min)**
- Module 4: UFW Firewall
- Module 23: User Security Auditing
- Module 13: SSH Hardening

**Phase 3: User Management (10 min)**
- Module 5: User Management
- Module 6: Sudoers Auditing
- Module 7: Password Changes
- Module 8: Password Policy

**Phase 4: Service & System Hardening (15 min)**
- Module 10: Service Management
- Module 14: Sysctl Hardening
- Module 12: PAM Hardening
- Module 3: File Permissions

**Phase 5: Final Sweep (10 min)**
- Module 9: Remove Hacking Tools
- Module 20: Find Bad Files
- Option 99: Generate Report
- Option 77: Final Security Scan

### Module Execution Order

**Priority Order for Maximum Points:**
1. UFW Firewall (4) - Immediate protection
2. User Security Audit (23) - High-point findings
3. SSH Hardening (13) - Common vulnerability
4. Service Lockdown (10) - Reduce attack surface
5. Password Policy (8) - Authentication strength
6. PAM Hardening (12) - Access control
7. Sysctl Hardening (14) - Kernel security
8. File Permissions (3) - System integrity
9. Remove Hacking Tools (9) - Policy compliance
10. CIS Benchmarks (28-31) - Advanced hardening

### Safety Guidelines

1. **Always Backup:** Automatic backups are created, but verify they exist
2. **Read Before Executing:** Understand what each module does
3. **Test in Safe Environment:** Practice on VMs before competition
4. **Monitor Logs:** Check logging directory for issues
5. **User Confirmations:** Pay attention to prompts
6. **Status Tracking:** Use status.txt to track progress
7. **Report Generation:** Generate reports for documentation

### Performance Optimization

- Run quick modules first (permissions, passwords)
- Skip lengthy scans unless required (ClamAV, nmap)
- Use batch mode for unattended execution
- Parallelize independent tasks when possible
- Monitor time per module

---

## 📊 File Structure Reference

### Root Scripts (37 files)
- access_control_hardening.sh
- apache.sh
- auditd_hardening.sh
- baselining.sh
- bootloader_hardening.sh
- browser.sh
- century.py
- clamav.sh
- clean_kernels.sh
- common.sh
- cron_hardening.sh
- disable_core_dumps.sh
- display_manager.sh
- filesystem_hardening.sh
- fixing_apt.sh
- groups.sh
- hidden_users.sh
- initialize.sh
- kernel.sh
- locate_files.sh
- nmap.sh
- pam_hardening.sh
- password_policy.sh
- passwords.sh
- permissions.sh
- remove_hacking_tools.sh
- rootkits_backdoors.sh
- services.sh
- sshd_hardening.sh
- stegseek.sh
- sudoers.sh
- suid.sh
- sysctl_hardening.sh
- ufw.sh
- update_policy.sh
- users.sh
- config.json

### Python Libraries (5 files)
- lib/logger.py (416 lines)
- lib/utils.py (555 lines)
- lib/config.py (293 lines)
- lib/cyberpatriot_checks.py (730+ lines)
- lib/common_functions.sh (715 lines - legacy)

### Configuration Lists (4 files)
- lists/malicious_apps.txt (~140 entries)
- lists/games.txt
- lists/non_critical_services.txt
- lists/rootkits_backdoors.txt

### Hardened Templates (6 files)
- hardened/sshd_config
- hardened/sysctl.conf
- hardened/login.defs
- hardened/pwquality.conf
- hardened/sources.list
- hardened/vsftpd.conf

### Baselining Files (~2000 files)
- Complete /etc directory snapshot
- PAM configurations
- System service configurations
- Network settings
- Application configurations
- Security policies

### Auto-Generated Directories
- logging/ - Session logs, JSON logs, summaries
- backups/ - Timestamped file backups
- copies/ - Temporary file copies
- reports/ - Generated reports

---

## 🤝 Contributing

We welcome contributions to the Century framework!

### How to Contribute

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly on clean VMs
5. Document your changes
6. Submit a pull request

### Adding New Modules

1. Create your hardening script
2. Use common.sh functions
3. Implement comprehensive logging
4. Add to century.py module list
5. Update this README
6. Test on Ubuntu 22.04 LTS

### Code Style

**Bash Scripts:**
- Source common.sh
- Use strict error handling
- Implement backup before modifications
- Add user confirmation prompts
- Include comprehensive comments
- Use color-coded output
- Quote all variables
- Check command existence

**Python Code:**
- Follow PEP 8
- Use type hints
- Add docstrings
- Handle exceptions
- Use logging framework
- Implement backup management

---

## 📖 Documentation

### Log Files

**Text Logs:** `logging/MODULE_TIMESTAMP.log`
- Human-readable execution logs
- Timestamped entries
- Action tracking
- Error reporting

**JSON Logs:** `logging/MODULE_TIMESTAMP.json`
- Machine-readable structured logs
- Programmatic analysis
- Integration with SIEM tools

**Summary Reports:** `logging/MODULE_summary.txt`
- Execution statistics
- Action counts
- Security findings
- Error summary

### Example Summary Report

```
================================================================================
CENTURY SCRIPTS EXECUTION SUMMARY - hidden_users
Generated: 2025-11-18 12:35:00
================================================================================

ACTIONS PERFORMED: 5
  - USER_REMOVED: 2
  - PERMISSION_CHANGED: 2
  - ACCOUNT_LOCKED: 1

SECURITY FINDINGS: 8
  - CRITICAL: 3
  - HIGH: 3
  - MEDIUM: 2
  - LOW: 0

ERRORS: 0
WARNINGS: 1

LOG FILES:
  - Text log: logging/hidden_users_20241118_123456.log
  - JSON log: logging/hidden_users_20241118_123456.json
  - Summary: logging/hidden_users_summary.txt
================================================================================
```

---

## 🔍 Troubleshooting

### Common Issues

**Permission Denied**
```bash
# Solution: Run with sudo
sudo python3 century.py
sudo bash script_name.sh
```

**Module Import Errors**
```bash
# Solution: Install colorama
pip3 install colorama
```

**Service Not Found**
```
# Normal behavior - modules skip non-existent services
# No action needed
```

**Failed Backup**
```
# Check disk space
df -h
# Check backup directory permissions
ls -la century/backups/
```

### Debugging

**Enable Debug Logging:**
```python
from lib.config import get_config
config = get_config()
config.logging.min_level = "DEBUG"
config.save_to_file("config.json")
```

**Check Logs:**
```bash
tail -f ~/Linux/century/logging/session_*.log
grep -i error ~/Linux/century/logging/*.log
```

**Test Components:**
```bash
# Test Python logger
python3 -c "from lib.logger import get_logger; logger = get_logger('test'); logger.info('Test'); logger.close()"

# Test bash functions
source lib/common_functions.sh && log_info "Test"
```

### Recovery

**Restore from Backup:**
```bash
# Backups are in century/backups/
# Find your backup
ls -lh backups/

# Restore manually
sudo cp backups/filename.backup_TIMESTAMP /original/path
```

---

## 📜 Version Information

**Current Version:** 3.1  
**Framework Name:** Century CyberPatriot Hardening Suite  
**Target Platform:** Ubuntu 22.04 LTS (compatible with 20.04, Debian 10+)  
**Python Version:** 3.8+  
**Bash Version:** 5.0+

### Repository Statistics

- **Total Files:** 3000+
- **Main Scripts:** 37 shell scripts
- **Python Modules:** 5 files
- **Total Lines of Code:** 7828+ (main scripts)
- **Python Library Lines:** 2700+
- **Hardening Modules:** 31 modules
- **Security Checks:** 140+ malicious apps detected
- **Services Managed:** 50+ services
- **Kernel Parameters:** 80+ sysctl configurations
- **Firewall Rules:** 27+ blocked ports
- **Audit Rules:** 80+ auditd rules
- **SUID Whitelist:** 40+ safe binaries
- **Dangerous SUID:** 30+ risky commands

---

## 🏆 Credits

**Century Framework** - Created for CyberPatriot competitions and professional Linux hardening

### Acknowledgments

- Center for Internet Security (CIS) for benchmarking standards
- CyberPatriot program for competition framework
- Ubuntu Security Team
- Open-source security community

---

## 📄 License

This project is provided for educational and competition purposes.

---

## 🚦 Status

✅ **Production Ready** - Tested on Ubuntu 22.04 LTS  
✅ **Competition Proven** - Used in CyberPatriot rounds  
✅ **Actively Maintained** - Regular updates and improvements  
✅ **Comprehensive** - 31 modules, 3000+ files, 10000+ lines of code  
✅ **Safe** - Automatic backups, user confirmations, rollback capability

---

**Built for the CyberPatriot community and Linux security professionals**

For questions, issues, or contributions: [GitHub Repository](https://github.com/Batman-0102/Linux)

---

*Century Framework - Securing Linux systems one module at a time* 🛡️
