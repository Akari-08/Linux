# Century - CyberPatriot Linux Hardening Framework

> **Elite Linux hardening toolkit for CyberPatriot competitions and professional system security**

[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-22.04%20LTS-orange.svg)](https://ubuntu.com)
[![Python](https://img.shields.io/badge/Python-3.8+-green.svg)](https://python.org)
[![Bash](https://img.shields.io/badge/Bash-5.0+-yellow.svg)](https://www.gnu.org/software/bash/)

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
sudo python3 century_enhanced.py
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
sudo python3 century_enhanced.py  # Select option 21 (Security Scan)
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
│   ├── century_enhanced.py        # Enhanced orchestrator
│   ├── century.py                 # Original orchestrator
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

#### Bash Library (lib/common_functions.sh)

Colored logging, user interaction, backup/restore, service management, command execution, status tracking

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

| # | Script | Purpose | Key Features |
|---|--------|---------|-------------|
| 4 | ufw.sh | UFW Firewall | Block insecure ports, SSH rate limiting, default deny |
| 13 | sshd_hardening.sh | SSH Security | Disable root login, Protocol 2, key permissions |
| 14 | sysctl_hardening.sh | Kernel Hardening | 20+ network parameters, ARP/IPv6 protection |
| 17 | nmap.sh | Port Scanning | Self-scan to identify open ports |

### User Management

| # | Script | Purpose | Key Features |
|---|--------|---------|-------------|
| 5 | users.sh / hidden_users_enhanced.sh | User Auditing | Empty passwords, duplicate UIDs, hidden accounts |
| 6 | sudoers.sh | Sudo Configuration | NOPASSWD detection, permissions, UID 0 checks |
| 7 | passwords.sh | Password Changes | Bulk password updates |
| 8 | password_policy.sh | Password Policy | Aging policy, complexity requirements |
| 12 | pam_hardening.sh | PAM Configuration | Strong password rules, history, cracklib/pwquality |

### Service & Software

| # | Script | Purpose | Key Features |
|---|--------|---------|-------------|
| 9 | remove_hacking_tools.sh | Remove Bad Software | Hacking tools, games, media players |
| 10 | services.sh / services_enhanced.sh | Service Management | Disable 30+ insecure services |
| 11 | update_policy.sh | Update Configuration | Automatic security updates |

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
