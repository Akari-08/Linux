# Century Elite Mode - Quick Reference Card

**🏆 Championship CyberPatriot Toolkit - Print This!**

---

## ⚡ Quick Start (2 Minutes to First Points)

```bash
cd ~/Linux/century
sudo python3 elite_mode.py
# Select Option 1: Quick Start
# → Auto-fixes 50+ issues + Critical scans = 40-60 points in 10-15 min
```

---

## 🎯 50-Minute Championship Strategy

| Phase | Time | Action | Goal | Est. Points |
|-------|------|--------|------|-------------|
| **1. ASSESS** | 0-5 | Elite Mode → Option 2 | Know threats | - |
| **2. QUICK WINS** | 5-15 | Elite Mode → Option 1 | Bank points fast | 40-60 |
| **3. DEEP HARDEN** | 15-35 | Option 7 → Execute plan | Comprehensive | 60-90 |
| **4. FINAL SWEEP** | 35-48 | Option 3 → Deep scan | Catch everything | 90-140 |
| **5. VERIFY** | 48-50 | Option 5 → Dashboard | Protect score | - |

---

## 📊 Elite Mode Options

| # | Option | Use When | Time |
|---|--------|----------|------|
| **1** | 🚀 Quick Start | Competition start | 10-15 min |
| **2** | 🎯 Assessment | Need priorities | 5 min |
| **3** | 🔍 Deep Scan | Final sweep | 15 min |
| **4** | 🤖 Auto-Remediation | Quick fixes | 5-10 min |
| **5** | 📊 Scoring | Check points | 2 min |
| **6** | 🔄 Rollback | Made mistake | 1-2 min |
| **7** | 📋 Execution Plan | Need strategy | 3 min |
| **8** | 🎓 Strategy Guide | Review tactics | Read it! |

---

## 💎 Point Priorities (Attack These First!)

### High Value Targets (60% of points in 30% of time)

```
User Security        30-40 pts    10 min    🔥 DO FIRST
  → Remove unauthorized users
  → Fix empty passwords  
  → Remove UID 0 users
  → Clean sudo NOPASSWD

Service Hardening    20-30 pts    8 min     🔥 DO SECOND
  → Disable telnet, ftp, rsh
  → Remove hacking tools
  → Lock down unnecessary services
```

### Medium Value Targets

```
Network Security     15-20 pts    10 min
  → Enable UFW firewall
  → Harden SSH config
  → Kernel parameters (sysctl)

File Permissions     10-15 pts    8 min
  → Fix world-writable files
  → Secure critical files
  → SUID file audit

Authentication       10-15 pts    6 min
  → PAM hardening
  → Password policies
  → Account lockout
```

### Lower Value (If Time Permits)

```
Malware/Forensics    10-20 pts    15 min
  → ClamAV scan
  → Rootkit detection
  → Forensics analysis
```

---

## 🚨 Common Mistakes to Avoid

❌ **DON'T** run all modules blindly (wastes time)
❌ **DON'T** disable required services (lose points!)
❌ **DON'T** remove authorized users (lose points!)
❌ **DON'T** forget to verify critical services still work
❌ **DON'T** skip the assessment phase

✅ **DO** use Elite Mode's Quick Start
✅ **DO** check scoring dashboard regularly
✅ **DO** use rollback if something breaks
✅ **DO** follow the AI-generated execution plan
✅ **DO** prioritize user security first

---

## 🎮 Elite Mode Commands (Memorize These!)

```bash
# Competition start
sudo python3 elite_mode.py

# Individual advanced scans
sudo bash advanced_vulnerability_scanner.sh
sudo bash privilege_escalation_detector.sh  
sudo bash forensics_breach_detector.sh

# Automated remediation (with dry-run)
sudo python3 lib/auto_remediation.py --dry-run
sudo python3 lib/auto_remediation.py

# Traditional orchestrator (for practice)
sudo python3 century.py
```

---

## 📈 Score Targets

```
🏆 Championship:  90-140 points  (You're a champion!)
🥇 Gold:          75-90 points   (Excellent work)
🥈 Silver:        60-75 points   (Solid performance)
🥉 Bronze:        40-60 points   (Good start)
```

---

## 🔧 Quick Fixes (Manual Commands)

```bash
# Emergency user removal
sudo userdel -r <username>

# Emergency service disable
sudo systemctl stop <service> && sudo systemctl disable <service>

# Emergency firewall enable
sudo ufw --force reset && ufw default deny incoming && \
ufw default allow outgoing && ufw allow ssh && ufw --force enable

# Emergency SSH hardening
sudo sed -i 's/PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
sudo systemctl restart sshd

# Remove NOPASSWD sudo
sudo sed -i 's/NOPASSWD/# NOPASSWD/' /etc/sudoers.d/*

# Fix file permissions
sudo chmod 644 /etc/passwd
sudo chmod 640 /etc/shadow
sudo chmod 600 /etc/ssh/sshd_config
sudo chmod 440 /etc/sudoers
```

---

## 🎯 Critical Checks (Don't Miss These!)

### Users (5 min)
- [ ] No unauthorized UID 0 users
- [ ] No empty passwords
- [ ] No unauthorized sudo access (NOPASSWD)
- [ ] All user accounts have proper passwords

### Services (5 min)
- [ ] telnet, ftp, rsh disabled
- [ ] No hacking tools installed
- [ ] SSH root login disabled
- [ ] Firewall enabled and configured

### Files (3 min)
- [ ] /etc/passwd is 644
- [ ] /etc/shadow is 640
- [ ] /etc/sudoers is 440
- [ ] No world-writable system files

### Network (3 min)
- [ ] UFW firewall active
- [ ] SSH hardened (no root login)
- [ ] Kernel parameters secured

---

## 🧠 Pro Tips

💡 **Use Quick Start first** - 40-60 points in 10-15 minutes
💡 **Check scoring dashboard** every 10 minutes to track progress
💡 **User security = highest points per minute** (3-4 pts/min)
💡 **Rollback is your friend** - don't fear mistakes
💡 **AI execution plan** knows optimal sequence - trust it
💡 **Deep scan in final sweep** catches hidden vulnerabilities
💡 **Verify critical services** before time expires
💡 **Practice with traditional mode** to learn modules

---

## 📞 Emergency Recovery

**If Something Breaks:**

1. **DON'T PANIC** - you have rollback
2. Open new terminal
3. `cd ~/Linux/century`
4. `sudo python3 elite_mode.py`
5. Select Option 6: Rollback Manager
6. Choose rollback option (by module or time)
7. Verify service restored
8. Continue competition

**Common Services to Verify:**
- SSH: `sudo systemctl status sshd`
- Network: `ping 8.8.8.8`
- Firewall: `sudo ufw status`
- Critical services per scenario README

---

## 🎓 Competition Mindset

**Speed + Accuracy = Victory**

- ⏱️ Time matters, but points matter more
- 🎯 Focus on high-value targets first
- 🔄 Use automation to save time
- 🧠 Let AI guide priorities
- 🛡️ Safety nets prevent disasters
- 📊 Track score continuously
- ✅ Verify everything works

**Remember:** You're not just hardening a system. You're optimizing for competition victory. Use every tool in the arsenal. Trust the AI. Execute with precision. Win championships.

---

**Century Elite v4.0 - Built for Champions**

*Print this card • Keep it visible • Reference during competition • Dominate the leaderboard*
