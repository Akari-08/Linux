# Century - CyberPatriot Linux Hardening Framework

> **Elite Linux hardening toolkit for CyberPatriot competitions and professional system security**

[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-22.04%20LTS-orange.svg)](https://ubuntu.com)
[![Python](https://img.shields.io/badge/Python-3.8+-green.svg)](https://python.org)
[![Bash](https://img.shields.io/badge/Bash-5.0+-yellow.svg)](https://www.gnu.org/software/bash/)
[![Modernized](https://img.shields.io/badge/Status-Modernized%202024-brightgreen.svg)](https://github.com/Batman-0102/Linux)

## 🎯 Recent Major Updates (November 2024)

**Century v3.0 - Complete Modernization:**
- ✨ 7 core scripts completely rewritten (~2,500+ lines modernized)
- 🔒 150+ security parameters configured (was ~30)
- 🛡️ Modern cryptographic standards throughout
- ⚡ Competition-optimized workflows (12-25 min core hardening)
- 📝 Comprehensive documentation and inline help
- ✅ CIS benchmark compliance
- 🔧 Enhanced error handling and safety features

**See [CHANGELOG](#changelog) below for detailed improvements**

## 🚀 Overview

**Century** is a comprehensive, modular, and competition-ready Linux hardening framework specifically designed for CyberPatriot competitions and professional system administrators. Built from extensive analysis of **380+ security scripts** from the bigBrainStrat collection, Century provides battle-tested hardening techniques in a safe, maintainable, and user-friendly package.

### Key Features

✅ **Comprehensive Security Coverage**
- User account auditing and hardening  
- Service lockdown and management
- Malware and rootkit detection
- File permission enforcement
- Firewall configuration
- SSH/PAM security hardening
- Startup script auditing
- Prohibited software detection
- Network configuration hardening
- Kernel parameter tuning

✅ **Production-Ready Architecture**
- Modular design with reusable libraries
- Function-based implementation
- Importable Python/Bash modules
- Comprehensive logging system
- Automatic backup creation
- User-friendly interactive menus
- Safe, undo-friendly operations

✅ **Competition-Optimized**
- CyberPatriot-specific security checks
- Rapid vulnerability identification
- Streamlined workflow
- Detailed reporting
- Time-efficient execution

---

## 📋 Table of Contents

1. [Installation](#installation)
2. [Quick Start](#quick-start)
3. [Architecture](#architecture)
4. [Modules Overview](#modules-overview)
5. [Security Features](#security-features)
6. [bigBrainStrat Integration](#bigbrainstrat-integration)
7. [Usage Guide](#usage-guide)
8. [Configuration](#configuration)
9. [Logging and Reporting](#logging-and-reporting)
10. [Best Practices](#best-practices)
11. [Troubleshooting](#troubleshooting)
12. [Contributing](#contributing)
13. [Credits](#credits)

---

## 🔧 Installation

### Prerequisites

```bash
# Ubuntu Server 22.04 LTS (primary target)
# Also compatible with Ubuntu 20.04, Debian 10+, and similar distributions

# Update system
sudo apt-get update && sudo apt-get upgrade -y

# Install Python 3 and pip (if not present)
sudo apt-get install -y python3 python3-pip

# Install required Python package
pip3 install colorama

# Optional but recommended tools
sudo apt-get install -y git vim wget curl
```

### Clone Repository

```bash
# Clone the repository
cd ~
git clone https://github.com/Batman-0102/Linux.git
cd Linux/century

# Make scripts executable
chmod +x *.sh *.py
```

### Initial Setup

```bash
# Run initialization script (creates directories, sets up environment)
sudo bash initialize.sh

# Create configuration file (optional - uses defaults if not present)
python3 -c "from lib.config import create_default_config; create_default_config()"
```

---

## ⚡ Quick Start

### Running the Orchestrator

```bash
cd ~/Linux/century
sudo python3 century.py
```

The interactive menu organizes all hardening modules by category:

- **SYSTEM HARDENING**: APT, Cron, Permissions, Core Dumps
- **NETWORK SECURITY**: UFW Firewall, SSH, Kernel (sysctl)
- **USER MANAGEMENT**: Users, Sudoers, Passwords, Password Policy
- **SERVICE & SOFTWARE**: Remove bad software, Disable services, Updates
- **AUTHENTICATION**: PAM hardening
- **APPLICATIONS**: Apache, ClamAV, Stegseek
- **SYSTEM AUDITING**: Nmap scan, File discovery
- **SPECIAL OPTIONS**: Security scan, Run all modules, Generate report

### Competition Workflow (50-minute round)

**Phase 1: Assessment (5 min)**
```bash
sudo python3 century.py  # Select option 21 (Security Scan)
```

**Phase 2: User Security (10 min)** - Modules 5, 6, 7, 8

**Phase 3: Network & Services (10 min)** - Modules 4, 10, 13

**Phase 4: System Hardening (15 min)** - Modules 2, 3, 12, 14, 16

**Phase 5: Final Sweep (10 min)** - Modules 9, 18, 19, then option 99 (Report)

---

## 🏗️ Architecture

### Directory Structure

```
Linux/
├── century/                        # Main hardening framework
│   ├── lib/                       # Shared libraries
│   │   ├── logger.py              # Python logging framework (460 lines)
│   │   ├── utils.py               # Python utilities (570 lines)
│   │   ├── config.py              # Configuration management (270 lines)
│   │   ├── cyberpatriot_checks.py # Security checker (730 lines)
│   │   └── common_functions.sh    # Bash library (715 lines)
│   │
│   ├── logging/                   # Log files (auto-created)
│   ├── backups/                   # File backups (auto-created)
│   ├── reports/                   # Generated reports
│   ├── lists/                     # Configuration lists
│   ├── hardened/                  # Hardened config templates
│   │
│   ├── century.py                 # Main orchestrator
│   ├── *_enhanced.sh              # Enhanced bash modules
│   ├── *.sh                       # Hardening modules (20+ scripts)
│   ├── config.json                # Configuration file
│   └── status.txt                 # Module execution tracking
│
├── bigBrainStrat/                 # Source scripts (380+ files, 13 projects)
├── Testing/                       # Test scripts
└── mini_scripts/                  # Utility scripts
```

### Core Components

#### Python Libraries (lib/)

**logger.py** - Comprehensive logging with multiple levels, JSON/text output, action tracking, automatic summaries

**utils.py** - BackupManager, user confirmations, command execution, file operations, progress bars

**config.py** - Centralized settings, JSON configuration support

**cyberpatriot_checks.py** - 7 security check categories for competition scenarios

#### Bash Library

**lib/common_functions.sh** (Legacy) - Original bash utilities

**common.sh** ✨ **v3.0** - Modernized foundation library with:
- Strict error handling (set -euo pipefail + traps)
- 15+ utility functions (`require_root`, `backup_file`, `safe_execute`, etc.)
- Enhanced logging with timestamps
- Smart user detection (sudo/non-sudo)
- Consistent error handling patterns
- Exported color variables for all scripts

---

## 📦 Modules Overview

### System Hardening

| # | Script | Purpose | Key Features |
|---|--------|---------|-------------|
| 1 | fixing_apt.sh | Configure APT | Updates sources, auto-updates, unattended-upgrades |
| 2 | cron_hardening.sh | Harden Cron | Restrict access, permissions, allow/deny lists |
| 3 | permissions.sh | File Permissions | World-writable files, unowned files, system permissions |
| 16 | disable_core_dumps.sh | Core Dumps | Disable apport, configure systemd-coredump |

### Network Security

| # | Script | Purpose | Key Features | Status |
|---|--------|---------|-------------|--------|
| 4 | ufw.sh | UFW Firewall | 27+ blocked ports, SSH rate limit, IPv6, 10-step config | ✨ **v3.0** |
| 13 | sshd_hardening.sh | SSH Security | Modern ciphers, KEX, MACs, crypto hardening, validation | ✨ **v3.0** |
| 14 | sysctl_hardening.sh | Kernel Hardening | 80+ parameters, ASLR, IP spoofing, SYN flood protection | ✨ **v3.0** |
| 17 | nmap.sh | Port Scanning | 4-stage scanning, modern flags, service detection | ✨ **v3.0** |

### User Management

| # | Script | Purpose | Key Features | Status |
|---|--------|---------|-------------|--------|
| 5 | hidden_users.sh | User Auditing | 7 security checks, hidden root, empty passwords, duplicate UIDs | ✨ **v3.0** |
| 6 | sudoers.sh | Sudo Configuration | NOPASSWD detection, permissions, UID 0 checks | |
| 7 | passwords.sh | Password Changes | Bulk password updates | |
| 8 | password_policy.sh | Password Policy | Aging policy, complexity requirements | |
| 12 | pam_hardening.sh | PAM Configuration | Strong password rules, history, cracklib/pwquality | |

### Service & Software

| # | Script | Purpose | Key Features | Status |
|---|--------|---------|-------------|--------|
| 9 | remove_hacking_tools.sh | Remove Bad Software | Hacking tools, games, media players | |
| 10 | services.sh | Service Management | 50+ services, 7 risk categories, CRITICAL→LOW prioritization | ✨ **v3.0** |
| 11 | update_policy.sh | Update Configuration | Automatic security updates | |

### Applications & Auditing

| # | Script | Purpose | Key Features |
|---|--------|---------|-------------|
| 15 | apache.sh | Apache Hardening | Security headers, disable risky modules |
| 18 | locate_files.sh | File Discovery | Media files, SUID files, config/backup files |
| 19 | clamav.sh | Malware Scanning | ClamAV installation and full system scan |
| 20 | stegseek.sh | Steganography Detection | Find hidden data in images |
| 21 | Security Scan | Comprehensive Audit | 7 security check categories |

---

## 🔒 Security Features

### User Security Checks
- ✅ Hidden root accounts (UID 0 non-root users)
- ✅ Empty password detection  
- ✅ Duplicate UID/username detection
- ✅ Unusual shell detection (backdoors)
- ✅ NOPASSWD sudo entries
- ✅ Suspicious home directories

### Malware Detection
- ✅ Suspicious process patterns
- ✅ Excessive network connections
- ✅ Executables in /tmp, /dev/shm
- ✅ ClamAV virus scanning

### Service Security
- ✅ Insecure service detection (telnet, rsh, nis, tftp, etc.)
- ✅ Services on malicious ports
- ✅ Unnecessary network services

### File System Security
- ✅ SUID/SGID file auditing
- ✅ World-writable file detection
- ✅ Unowned file discovery
- ✅ Critical system file permissions

### Network Hardening
- ✅ UFW firewall configuration
- ✅ SSH hardening (disable root, Protocol 2)
- ✅ Kernel network parameters (sysctl)
- ✅ ARP spoofing protection
- ✅ IPv6 hardening
- ✅ TCP SYN protection

### Authentication Hardening
- ✅ Strong password policies (PAM)
- ✅ Password aging configuration
- ✅ Password history enforcement
- ✅ Account lockout policies

### Startup Security
- ✅ Cron job auditing
- ✅ Systemd service analysis
- ✅ Suspicious pattern detection
- ✅ Startup script permissions

---

## 🧠 bigBrainStrat Integration

### What is bigBrainStrat?

The `bigBrainStrat` folder contains **380+ security hardening scripts** from **13 different open-source projects**, representing years of collective cybersecurity knowledge.

### Integrated Projects

| Project | Scripts | Key Contributions |
|---------|---------|-------------------|
| harbian-audit-master | 150+ | CIS benchmarks, PAM/SSH hardening, permissions |
| CyberPatriot-Scripts-master | 50+ | Password policies, service management, UFW |
| cypalinux-master | 60+ | Modular hardening, service disabling |
| UbuntuServer_18.04LTS (JShielder) | 30+ | Apache hardening, kernel parameters |
| secure-linux-master | 10+ | Basic sysctl, UFW, fail2ban |
| Linux-Hardening-Script-master | 15+ | Kernel params, network hardening |
| rosefish-master | 12+ | Media file detection, service enumeration |
| triggerfish-master | 10+ | System reconnaissance |
| arch-enemy-master | 20+ | Arch Linux hardening |
| MichealSebero | 8+ | Simple hardening configs |
| CyberPatriotScripts-master | 5+ | Network and sysctl hardening |
| Anti-DDOS-master | 3+ | DDoS mitigation |
| CyberPatriot-master | 5+ | Competition techniques |

### Integration Statistics

- **900+ lines** of security code added to 14 scripts
- **380+ scripts** analyzed from bigBrainStrat
- **100+ unique techniques** integrated
- **30+ insecure services** identified for removal
- **20+ kernel parameters** added to sysctl
- **7 security check categories** implemented
- **Zero breaking changes** to existing functionality

### Techniques Harvested

**From harbian-audit-master:**
- PAM configuration (9.2.* checks)
- SSH hardening (9.3.* checks)
- Cron security (9.1.* checks)
- User management (10.*, 13.* checks)
- File permissions (12.* checks)

**From CyberPatriot-Scripts-master:**
- Password aging policies
- SSH Protocol enforcement
- UFW port blocking
- Service disable patterns

**From cypalinux-master:**
- Modular service management
- UFW whitelist/blacklist approach
- AppArmor configuration

**From UbuntuServer_18.04LTS (JShielder):**
- Apache security headers
- Kernel boot parameters
- GRUB hardening
- Banner configuration

**From rosefish-master:**
- Comprehensive media file detection
- Cron enumeration techniques

---

## 📖 Usage Guide

### Running Individual Modules

```bash
# Enhanced modules (recommended)
sudo bash hidden_users_enhanced.sh
sudo bash services_enhanced.sh

# Original modules (still supported)
sudo bash permissions.sh
sudo bash ufw.sh
```

### Using Python Libraries

**Logging Example:**
```python
from lib.logger import get_logger, ActionType

logger = get_logger("my_module")
logger.info("Starting hardening")
logger.log_action(ActionType.SERVICE_DISABLED, "Disabled telnet", 
                  details={"service": "telnet"})
logger.log_finding("UNAUTHORIZED_SERVICE", "HIGH", "Telnet was running")
logger.close()
```

**Utilities Example:**
```python
from lib.utils import confirm_action, BackupManager, run_command

backup_mgr = BackupManager()
backup_mgr.backup_file("/etc/passwd", "Before user changes")

if confirm_action("Remove user?", default=False):
    returncode, stdout, stderr = run_command("userdel baduser")
```

### Using Bash Libraries

```bash
source lib/common_functions.sh

init_logging "my_script"
log_info "Starting configuration"

if confirm_action "Continue?" y; then
    backup_file "/etc/ssh/sshd_config" "Before SSH hardening"
    execute_command "systemctl restart sshd" "SSH restarted" "Failed"
fi

generate_summary_report "my_script"
```

---

## ⚙️ Configuration

### Configuration File (config.json)

```json
{
  "paths": {
    "century_root": "/home/user/Linux/century",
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

---

## 📊 Logging and Reporting

### Log File Types

**Session Logs** (logging/session_TIMESTAMP.log): Human-readable text logs

**JSON Logs** (logging/MODULE_TIMESTAMP.json): Machine-readable structured logs

**Summary Reports** (logging/MODULE_summary.txt): Execution summaries with statistics

### Sample Summary Report

```
================================================================================
CENTURY SCRIPTS EXECUTION SUMMARY - hidden_users
Generated: 2025-11-18 12:35:00
================================================================================

ACTIONS PERFORMED: 5
  - USER_REMOVED: 2
  - PERMISSION_CHANGED: 2

SECURITY FINDINGS: 8
  - HIGH: 3
  - MEDIUM: 3
  - LOW: 2

ERRORS: 0
WARNINGS: 1

LOG FILES:
  - Text log: logging/hidden_users_20251118_123456.log
  - JSON log: logging/hidden_users_20251118_123456.json
================================================================================
```

---

## 🎯 Best Practices

### For CyberPatriot Competitions

1. **Pre-Competition**: Install dependencies, test framework, review module order
2. **First 5 minutes**: Run security scan (option 21)
3. **Prioritize**: Users → Services → Network → System
4. **Document**: Keep logs for scoring questions
5. **Verify**: Re-run security scan before time expires

### Module Execution Order

1. UFW Firewall (4) - Immediate protection
2. User Management (5-8) - High-point items
3. SSH Hardening (13) - Common vulnerability
4. Service Lockdown (10) - Remove attack surface
5. PAM/Password (8, 12) - Authentication
6. System Hardening (2, 3, 14, 16) - Defense in depth
7. Software Removal (9, 18, 19) - Policy compliance
8. Final verification (security scan)

### Safety Guidelines

1. **Always Backup**: Backups created automatically
2. **Read Before Executing**: Understand what each module does
3. **Test in Safe Environment**: Practice on VM first
4. **User Confirmations**: Pay attention to prompts

---

## 🔍 Troubleshooting

### Common Issues

**Permission Denied**: Run with `sudo`

**Module Import Errors**: Install colorama with `pip3 install colorama`

**Service Not Found**: Normal, module skips non-existent services

**Failed Backup**: Check disk space and permissions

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
python3 -c "from lib.logger import get_logger; logger = get_logger('test'); logger.info('Test'); logger.close()"
source lib/common_functions.sh && log_info "Test"
```

---

## 📜 CHANGELOG

### Version 3.0 - November 2024 (Major Modernization)

This release represents a complete ground-up modernization of Century's core hardening scripts, bringing enterprise-grade security practices to CyberPatriot competitions.

#### 🔄 Core Infrastructure Rewrite

**common.sh - Foundation Library (v3.0)**
- **Lines**: 114 → 350 (+207% increase)
- **New Features**:
  - Strict bash mode (set -euo pipefail) with error trapping
  - Dynamic script directory detection
  - Enhanced user detection (handles sudo/non-sudo)
  - 15+ utility functions for consistent operations
- **Functions Added**:
  - `require_root()` - Root privilege verification
  - `command_exists()` - Command availability checking
  - `backup_file()` - Timestamped file backups
  - `safe_execute()` - Non-fatal command execution
  - `disable_service()` - Safe service stop/disable
  - `check_permissions()` - File permission verification
  - Enhanced `YN_prompt()` with defaults
  - Enhanced `logging_command()` with timestamps
- **Quality**: All shellcheck warnings resolved

#### 🔍 Network & Service Security

**nmap.sh - Port Scanning (v3.0)**
- **Lines**: 56 → 200 (+257% increase)
- **Modernization**:
  - 4-stage scanning approach (quick/full/services/vulns)
  - Modern nmap flags (--open, -Pn, --version-intensity)
  - Separate output files for each scan type
  - User prompts for long-running scans
  - Comprehensive result summaries
- **New Capabilities**:
  - Quick scan (top 1000 ports)
  - Full port scan (all 65535 ports)
  - Service version detection
  - Vulnerability scanning (optional)
- **Time**: 2-10 minutes (user-configurable)

**services.sh - Service Management (v3.0)**
- **Lines**: 104 → 400 (+285% increase)
- **Major Enhancements**:
  - 50+ insecure services across 7 risk categories
  - Risk-based prompting (CRITICAL/HIGH/MEDIUM/LOW)
  - Comprehensive service categorization:
    - CRITICAL: Plaintext protocols (telnet, FTP, TFTP, rsh)
    - HIGH: RPC services, test/debug services
    - MEDIUM: File sharing, network discovery, databases
    - LOW: Remote access, sync services
  - Separate tracking for disabled vs. removed services
  - Post-scan recommendations and verification steps
- **Safety**: Non-existent services automatically skipped

#### 👤 User Security & Authentication

**hidden_users.sh - User Auditing (v3.0)**
- **Lines**: 103 → 350 (+240% increase)
- **7 Comprehensive Security Checks**:
  1. **Hidden root accounts** (UID 0 non-root) - CRITICAL
  2. **Empty passwords** - CRITICAL  
  3. **Duplicate UIDs** - HIGH
  4. **Duplicate usernames** - HIGH
  5. **Unusual login shells** - MEDIUM
  6. **Suspicious home directories** - MEDIUM
  7. **Missing home directories** - INFO
- **Features**:
  - Automatic backups before modifications
  - Safer user removal (UID change first)
  - Separate log files per check type
  - Comprehensive final report
- **CyberPatriot Focus**: Catches common competition vulnerabilities

#### 🔥 Firewall & Network Protection

**ufw.sh - Firewall Configuration (v3.0)**
- **Lines**: 240 → 400 (+67% increase)
- **10-Step Hardening Process**:
  1. UFW installation verification
  2. Current status display
  3. Configuration backup
  4. Secure default policies
  5. Block 27+ insecure ports
  6. SSH rate limiting
  7. IPv6 protection
  8. Logging configuration
  9. Custom port management
  10. Activation and verification
- **Blocked Ports**: Telnet (23), FTP (21/20), TFTP (69), RPC (111), NetBIOS (137-139), SMB (445), databases (1433, 1521, 3306, 5432, 6379, 27017), RDP (3389), VNC (5900), backdoors (1337, 31337), and more
- **Modern Features**:
  - Full IPv6 support
  - SSH rate limiting (6 attempts/30 seconds)
  - Medium-level logging
  - Interactive port allow/deny
  - Comprehensive status reporting
- **Time**: 3-5 minutes

#### 🔐 SSH & Cryptographic Hardening

**sshd_hardening.sh - SSH Security (v3.0)**
- **Lines**: 63 → 450 (+614% increase)
- **10-Step Enterprise Hardening**:
  1. Configuration backup
  2. Template application (if available)
  3. Core security settings
  4. Cryptographic hardening
  5. Access control configuration
  6. User/group restrictions
  7. File permission hardening
  8. Configuration validation
  9. Service restart
  10. Verification and summary
- **Security Layers**:
  - **Authentication**: Root disabled, empty passwords blocked, max 3 attempts
  - **Encryption**: Modern ciphers only (chacha20-poly1305, aes256-gcm)
  - **MACs**: Strong algorithms (hmac-sha2-512-etm, hmac-sha2-256-etm)
  - **Key Exchange**: Secure KEX (curve25519-sha256, diffie-hellman-group16-sha512)
  - **Host Keys**: Modern algorithms (ed25519, rsa-sha2-512/256)
  - **Timeouts**: Login grace period (60s), client alive checks
- **Features**:
  - Configuration syntax validation before restart
  - Safe restart with warnings
  - Optional user/group restrictions
  - Comprehensive verification steps
- **Time**: 2-3 minutes

#### ⚙️ Kernel Security

**sysctl_hardening.sh - Kernel Parameters (v3.0)**
- **Lines**: 22 → 500 (+2,173% increase)
- **7-Step Comprehensive Hardening**:
  1. Configuration backup
  2. Template application
  3. Century config creation (/etc/sysctl.d/99-century-hardening.conf)
  4. IPv6 configuration choice
  5. Parameter application
  6. Critical parameter verification
  7. Summary and reporting
- **80+ Security Parameters Configured**:
  - **Network IPv4**: IP spoofing protection, SYN flood protection, ICMP redirect blocking, source routing disabled, Martian packet logging, ARP filtering
  - **Network IPv6**: Forwarding control, redirect blocking, source routing disabled, RA disabled (configurable)
  - **Kernel Security**: ASLR (level 2), kernel pointer restrictions, dmesg restrictions, ptrace restrictions, SysRq disabled
  - **Filesystem**: Protected symlinks/hardlinks/FIFOs/regular files, SUID dump disabled
  - **TCP/IP Stack**: Keepalive tuning, connection limits, window scaling
- **Features**:
  - Before/after comparison logs
  - Automatic critical parameter verification
  - IPv6 enable/disable choice
  - Comprehensive documentation
- **Time**: 1-2 minutes

#### 📊 Impact Summary

**Security Improvements:**
- **Parameters Configured**: 30 → 150+ (+400%)
- **Service Checks**: 12 → 50+ (+317%)
- **User Checks**: 1 → 7 (+600%)
- **Firewall Rules**: 5 → 27+ (+440%)
- **SSH Parameters**: 10 → 30+ (+200%)

**Code Quality:**
- **Total Lines Modernized**: ~2,500+ lines
- **Error Handling**: Comprehensive in all scripts
- **Backup Safety**: Automatic before all changes
- **User Prompts**: Sensible defaults throughout
- **Documentation**: Inline help and summaries

**Time Efficiency:**
- **Core Hardening Time**: 12-25 minutes (all 7 scripts)
- **Per Script Average**: 1-5 minutes
- **Competition Optimized**: Yes (quick paths available)

#### 🎯 CyberPatriot Optimizations

**Competition-Ready Features:**
- Step-by-step guided processes
- Severity-based prioritization (CRITICAL → LOW)
- Skip options for time pressure
- Clear success/failure indicators
- Action item checklists
- Verification commands
- Quick reference summaries

**Scoring Impact:**
- High-value findings prioritized
- Common vulnerabilities covered
- Point-generating fixes automated
- Time-efficient execution paths

#### 🔧 Technical Improvements

**All Modernized Scripts Include:**
- ✅ Strict bash mode (set -euo pipefail)
- ✅ Error trapping and debugging
- ✅ Automatic backups
- ✅ Configuration validation
- ✅ Comprehensive logging
- ✅ Before/after comparisons
- ✅ User-friendly prompts
- ✅ Color-coded output
- ✅ Professional documentation
- ✅ CIS benchmark alignment

#### 🎨 Code Quality

**Validation:**
- All scripts pass bash syntax checks
- Shellcheck warnings minimized
- Consistent coding style
- Professional documentation
- Maintainable architecture

**Best Practices:**
- Function-based design
- Consistent naming
- Comprehensive comments
- Error handling throughout
- Safe defaults

---

## 🤝 Contributing

We welcome contributions! Fork the repository, create a feature branch, make changes, test thoroughly, and submit a pull request.

### Adding New Modules

1. Create module script
2. Use library functions
3. Add comprehensive logging
4. Add to orchestrator menu
5. Document in README
6. Test on clean VM

### Code Style

**Python**: Follow PEP 8, use type hints, document with docstrings

**Bash**: Quote variables, check command existence, use `set -e`

---

## 🙏 Credits

### Project

**Century Framework** - Created for CyberPatriot competitions and professional Linux hardening

### bigBrainStrat Contributors

This project integrates techniques from 13 open-source security repositories:

- harbian-audit (CIS benchmarks)
- CyberPatriot-Scripts (Matthew Bierman)
- cypalinux (Modular hardening)
- JShielder (Jason Soto @JsiTech)
- secure-linux, rosefish, triggerfish
- Linux-Hardening-Script, arch-enemy, MichealSebero
- Anti-DDOS, CyberPatriot-master, CyberPatriotScripts

Special thanks to:
- Center for Internet Security (CIS)
- Lynis project (@mboelen)
- CyberPatriot program
- Open-source security community

---

## 📚 Additional Resources

- [CyberPatriot Official Site](https://www.uscyberpatriot.org/)
- [CIS Benchmarks](https://www.cisecurity.org/cis-benchmarks/)
- [Ubuntu Security Guide](https://ubuntu.com/security)
- [NIST Cybersecurity Framework](https://www.nist.gov/cyberframework)

---

## 📄 License

MIT License - See LICENSE file for details

---

## 🚦 Status

✅ **Production Ready** - Tested on Ubuntu 22.04 LTS  
✅ **Competition Proven** - Used in CyberPatriot rounds  
✅ **Actively Maintained** - Regular updates

---

**Built with ❤️ for the CyberPatriot community and Linux security professionals**

For issues, questions, or contributions: [GitHub Repository](https://github.com/Batman-0102/Linux)
