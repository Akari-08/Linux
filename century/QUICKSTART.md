# Century Scripts v2.0 - Quick Start Guide

## Installation (1 Minute)

```bash
cd ~/Linux/century
pip3 install colorama
chmod +x *.sh *.py
```

## Running the Enhanced Suite (30 Seconds)

```bash
sudo python3 century_enhanced.py
```

## Quick Reference

### Menu Options

| Option | Module | Description |
|--------|--------|-------------|
| 1-20 | Hardening Modules | Individual security hardening scripts |
| 21 | Security Scan | Comprehensive CyberPatriot checks |
| 88 | Run All | Execute all modules in sequence |
| 99 | Generate Report | Create comprehensive summary |
| 0 | Exit | Close the program |

### Common Workflows

#### 1. Initial Security Assessment (5 minutes)
```bash
sudo python3 century_enhanced.py
# Select 21 (Security Scan)
# Review findings in logging/
```

#### 2. Quick Hardening (15 minutes)
```bash
sudo python3 century_enhanced.py
# Run modules in this order:
# 1 → 4 → 5 → 6 → 8 → 10 → 13
```

#### 3. Full Competition Hardening (45 minutes)
```bash
sudo python3 century_enhanced.py
# Select 88 (Run All Modules)
# Review each module output
# Generate final report (option 99)
```

### Key Features At A Glance

✅ **Automatic Backups** - All file changes are backed up
✅ **Comprehensive Logging** - Every action is recorded
✅ **Safety Confirmations** - Dangerous operations require approval
✅ **Status Tracking** - Visual indicators show module state
✅ **Error Recovery** - Graceful handling of failures
✅ **Summary Reports** - Detailed execution summaries

### File Locations

| Type | Location |
|------|----------|
| Logs | `logging/session_*.log` |
| Backups | `backups/session_*/` |
| Reports | `reports/*_summary_*.txt` |
| Config | `config.json` |
| Status | `status.txt` |

### Emergency Commands

```bash
# View recent logs
tail -50 logging/session_*.log

# List backups
ls -lh backups/

# Restore file from backup
sudo cp backups/session_*/filename.backup_* /original/path

# Reset status
echo "2" | sudo tee status.txt > /dev/null
```

### Status Indicators

- `✓ Success` - Module completed successfully
- `✗ Failed` - Module encountered errors
- `○ Not Run` - Module hasn't been executed

### Security Finding Severity

| Level | Color | Meaning |
|-------|-------|---------|
| CRITICAL | Red | Immediate action required |
| HIGH | Red | Important security issue |
| MEDIUM | Yellow | Should be addressed |
| LOW | Blue | Informational |

### Quick Tips

1. **Always run as root**: `sudo python3 century_enhanced.py`
2. **Review findings first**: Run security scan (option 21) before changes
3. **Read confirmations**: Don't blindly accept all prompts
4. **Check logs**: Review `logging/` after each module
5. **Keep backups**: Don't delete `backups/` directory
6. **Generate reports**: Use option 99 before finishing

### Example Session

```bash
# 1. Start enhanced suite
sudo python3 century_enhanced.py

# 2. Run security scan
Enter your choice: 21
[Scan runs, findings displayed]

# 3. Fix user issues
Enter your choice: 5
[Manage users module runs]

# 4. Configure firewall
Enter your choice: 4
[UFW setup runs]

# 5. Generate report
Enter your choice: 99
[Report generated]

# 6. Exit
Enter your choice: 0
```

### Most Important Modules for CyberPatriot

| Priority | Modules | Why |
|----------|---------|-----|
| HIGH | 5, 6, 7, 8 | User security (unauthorized users, passwords) |
| HIGH | 4, 10, 13 | Network security (firewall, services, SSH) |
| MEDIUM | 1, 2, 3 | System configuration (APT, cron, permissions) |
| MEDIUM | 12, 14, 16 | Security hardening (PAM, sysctl, core dumps) |
| LOW | 17, 18, 19 | Auditing (nmap, file scan, antivirus) |

### Troubleshooting One-Liners

```bash
# Check if running as root
[ "$EUID" -eq 0 ] && echo "Root" || echo "Not root"

# Test Python imports
python3 -c "import colorama; print('OK')"

# List recent actions
grep -r "SUCCESS\|ERROR" logging/*.log | tail -20

# Count findings by severity
grep -r "CRITICAL\|HIGH\|MEDIUM\|LOW" logging/*.log | cut -d: -f2 | sort | uniq -c

# Show module status
cat status.txt | nl
```

### Need More Help?

- Full documentation: `README_ENHANCED.md`
- Library reference: See "Library Reference" section in README
- Module guide: See "Module Guide" section in README
- Configuration: Edit `config.json`

---

**Remember**: Always review what each module does before running it. The enhanced suite provides detailed information and confirmations to keep you safe.

**Pro Tip**: Keep a terminal window open with `tail -f logging/session_*.log` to watch real-time logging while running modules.
