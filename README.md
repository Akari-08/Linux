# Century - CyberPatriot Linux Hardening Framework

> **National Finals-grade Linux security hardening and adversarial detection framework for CyberPatriot competitions**

[![Linux Mint](https://img.shields.io/badge/Linux%20Mint-21%20Vanessa-green.svg)](https://linuxmint.com)
[![Python](https://img.shields.io/badge/Python-3.8+-blue.svg)](https://python.org)
[![Bash](https://img.shields.io/badge/Bash-5.0+-yellow.svg)](https://www.gnu.org/software/bash/)

## Overview

**Century** is a modular Linux hardening and vulnerability detection framework purpose-built for CyberPatriot national-level competition images. The framework combines traditional hardening with adversarial detection capabilities designed to catch vulnerabilities that evade standard hardening scripts.

### Primary Target Environment

- **Operating System:** Linux Mint 21 (Vanessa)
- **Base:** Ubuntu 22.04 LTS derivative
- **Desktop:** Cinnamon + LightDM
- **Init System:** systemd
- **Network:** NetworkManager
- **Security:** AppArmor

### Design Philosophy

Century operates on two principles:

1. **Detection-First Approach:** All security checks default to detection-only mode to avoid over-hardening penalties. Automatic remediation is never performed without explicit user confirmation.

2. **Adversarial Awareness:** The framework assumes image setters are sophisticated adversaries who anticipate that teams will run automated scripts. Detection logic targets techniques designed to survive basic hardening.

## Table of Contents

1. [Installation](#installation)
2. [Quick Start](#quick-start)
3. [Module Categories](#module-categories)
4. [Adversarial Detection](#adversarial-detection)
5. [Scoring Engine Awareness](#scoring-engine-awareness)
6. [Detection Behaviors](#detection-behaviors)

---

## Installation

```bash
cd ~
git clone https://github.com/Batman-0102/Linux.git
cd Linux/century
chmod +x *.sh *.py
pip3 install colorama
sudo bash initialize.sh
```

---

## Quick Start

Launch the interactive menu:

```bash
cd ~/Linux/century
sudo python3 century.py
```

### Menu Options

| Option | Description |
|--------|-------------|
| 1-31 | Individual hardening modules |
| 77 | Run comprehensive security scan |
| 88 | Run all modules sequentially |
| 99 | Generate detailed report |
| 0 | Exit |

---

## Module Categories

### System Hardening
- APT configuration and package management
- Cron job security and restrictions
- File permission enforcement
- Automatic update policies
- Core dump prevention
- Kernel cleanup

### Network Security
- UFW firewall with 27+ blocked ports
- SSH daemon hardening with modern cryptography
- Kernel parameter tuning (80+ sysctl settings)
- Port scanning and analysis

### User Management
- User account auditing (9 security checks)
- Sudoers configuration analysis
- Password policy enforcement
- Group privilege management
- Display manager hardening

### Service Security
- Risk-based service categorization
- Automatic masking of critical threats
- Network listener enumeration
- Service dependency analysis

### Authentication
- PAM configuration hardening
- Password complexity enforcement
- Account lockout policies
- Authentication logging

### Security Auditing
- SUID/SGID file auditing
- Rootkit and backdoor detection
- Malware scanning (ClamAV)
- Steganography detection
- File discovery and analysis

### CIS Benchmark Compliance
- System auditing (CIS 4.1)
- Filesystem hardening (CIS 1.1)
- Bootloader security (CIS 1.4)
- AppArmor MAC enforcement (CIS 1.6)

---

## Adversarial Detection

Century includes multi-phase adversarial detection targeting techniques used by sophisticated image setters.

### Phase I: Core Adversarial Detection

**services.sh:**
- ExecStartPre/Post shell spawning
- Service drop-in overrides (.service.d)
- Socket-activated "disabled" services
- User-level systemd persistence
- Systemd generators
- tmpfiles.d persistence
- udev rules code execution

**sudoers.sh:**
- SETENV environment injection
- Polkit JavaScript rule backdoors
- update-alternatives hijacking
- Capability-based escalation

**pam_hardening.sh:**
- pam_exec.so command backdoors
- PAM control flow manipulation
- nsswitch.conf auth redirection
- PAM session hook persistence

**sshd_hardening.sh:**
- Match block scoped backdoors
- authorized_keys command= abuse
- SSHD Include file backdoors

**cron_hardening.sh:**
- Backup timer exfiltration
- Environment injection
- logrotate prerotate/postrotate hooks

**rootkits_backdoors.sh:**
- rescue.target/emergency.target backdoors
- PATH poisoning via /etc/environment
- XDG_DATA_DIRS autostart masking
- Fake compliance comments
- at.allow/cron.allow whitelist abuse
- Auditd rule overflow/suppression

### Phase II: Cross-Subsystem Detection

**common.sh helpers:**
- Systemd environment inheritance
- Conditional activation detection
- Boot ordering abuse
- binfmt_misc handlers
- D-Bus policy analysis
- Cron timing tricks
- Namespace isolation checks
- Script chain loading detection
- Boot parameter analysis

**services.sh:**
- Conditional time-bomb services
- Boot-order security bypass
- Disabled namespace isolation
- binfmt_misc custom handlers
- D-Bus policy backdoors
- Path unit hidden triggers

**sysctl_hardening.sh:**
- Deceptive "security" sysctl values
- Runtime/config mismatches
- Module auto-load abuse
- initramfs persistence

**rootkits_backdoors.sh:**
- Shell chain loading
- Non-interactive shell backdoors
- /etc/security/ config backdoors
- loginctl lingering session abuse
- Extended attribute hidden data
- Locale/timezone file abuse

**auditd_hardening.sh:**
- Log neutering (not deletion)
- Audit rule ordering tricks
- Journal forwarding to void
- Covert log channels

### Phase III: Linux Mint 21 Specific

**common.sh:**
- Mint version detection
- Cinnamon extension backdoors
- LightDM/Slick-greeter hooks
- Mint tools abuse detection
- Nemo file manager actions
- NetworkManager dispatcher scripts
- xed text editor plugins
- mintreport/crash handler abuse

**display_manager.sh:**
- LightDM display-setup-script
- Slick-greeter theme injection
- Cinnamon system/user extensions
- Session file tampering
- Fake Mint autostart detection

**services.sh:**
- Cinnamon screensaver service
- Mint system services (mint* units)
- LightDM/accounts-daemon drop-ins
- Settings daemon plugins
- mintupdate timers/cron

**rootkits_backdoors.sh:**
- Nemo file manager actions
- NetworkManager SSID-triggered backdoors
- Cinnamon spices (extensions/applets/desklets)
- xed plugin backdoors
- mintreport/apport hook abuse
- Mint polkit rules

**users.sh:**
- Cinnamon user session files
- Nemo scripts/bookmarks
- User desktop file tampering
- dconf keybinding commands
- mintinstall custom repositories

---

## Scoring Engine Awareness

Century includes detection for scoring-related configuration traps.

### Configuration Conflict Detection
- Correct setting in wrong file (won't score)
- Correct value but commented incorrectly
- Settings overridden by later entries
- Duplicate conflicting configurations
- Services enabled but masked
- GUI settings not matching system config

### Over-Hardening Prevention
- Required service protection warnings
- Required admin account detection
- Protected system user identification
- Locked admin account alerts
- Sudo access risk assessment
- Package management functionality checks

### Pre-Action Safety
- SSH configuration syntax validation
- Sudoers syntax validation before changes
- Drop-in override conflict detection
- Service dependency warnings
- Required access protection

---

## Detection Behaviors

### Detection-Only Mode

All security checks operate in detection-only mode by default. Findings are logged with severity levels:

| Severity | Description |
|----------|-------------|
| CRITICAL | Immediate security threat requiring attention |
| HIGH | Significant vulnerability or misconfiguration |
| MEDIUM | Potential security concern worth investigating |
| LOW | Informational finding or minor issue |
| INFO | Status information, may require scenario verification |

### Safe Enforcement

When remediation is available, Century:

1. Displays the detected issue
2. Explains the security impact
3. Requests explicit user confirmation via `YN_prompt`
4. Creates automatic backups before modifications
5. Logs all actions to the audit file

### Idempotency

All scripts are designed for safe re-execution:
- Checks are repeated without side effects
- Previously applied fixes are detected
- Status is tracked across executions

---

## Core Components

### century.py
Python orchestrator providing:
- Interactive menu with 31 modules
- Module execution management
- Status tracking and persistence
- Comprehensive security scanning
- Report generation
- Batch execution mode

### common.sh
Shared bash library providing:
- Color-coded output
- Error handling with trapping
- Backup functionality
- Service management helpers
- User confirmation prompts
- Logging infrastructure
- Adversarial detection helpers

### Configuration
- **config.json:** Runtime configuration
- **status.txt:** Module execution tracking
- **lists/:** Software and service lists
- **hardened/:** Secure configuration templates
- **baselining/:** System state snapshots

---

## Logging

All actions are logged to the `logging/` directory:

- **Text logs:** Human-readable execution logs
- **JSON logs:** Machine-readable structured logs  
- **Summary reports:** Execution statistics and findings

---

## Competition Workflow

### Recommended Execution Order

1. **Assessment (Option 77):** Run security scan
2. **Critical Security:** UFW, User Audit, SSH
3. **User Management:** Users, Sudoers, Passwords
4. **Service Hardening:** Services, Sysctl, PAM
5. **Final Sweep:** Hacking tools, bad files, report

### Time Management

- Quick modules first (permissions, passwords)
- Skip lengthy scans unless required
- Monitor time per module
- Use batch mode for unattended execution

---

*Century Framework - Adversarial-grade Linux hardening for CyberPatriot competitions*
