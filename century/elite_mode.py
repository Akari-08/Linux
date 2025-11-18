#!/usr/bin/env python3
"""
Century Scripts - Elite Competition Mode
Ultra-fast, AI-guided hardening for championship-level competition
Integrates all advanced modules for maximum point acquisition
"""

import os
import sys
from pathlib import Path
from datetime import datetime

# Add lib directory to path
lib_dir = Path(__file__).parent / 'lib'
sys.path.insert(0, str(lib_dir))

from scoring_engine import get_scoring_engine, ActionCategory
from priority_engine import get_priority_engine
from rollback_manager import get_rollback_manager
from auto_remediation import AutoRemediationEngine
from colorama import Fore, Style, init

init(autoreset=True)


class EliteCompetitionMode:
    """
    Elite competition mode for Century framework.
    
    Provides AI-guided, time-optimized hardening for maximum points
    in CyberPatriot competition environments.
    """
    
    def __init__(self, century_root: str = None):
        """Initialize elite mode"""
        if century_root is None:
            self.century_root = Path(__file__).parent
        else:
            self.century_root = Path(century_root)
        
        # Initialize engines
        self.scoring_engine = get_scoring_engine()
        self.priority_engine = get_priority_engine()
        self.rollback_manager = get_rollback_manager()
        self.remediation_engine = AutoRemediationEngine(str(self.century_root))
        
        self.start_time = datetime.now()
    
    def print_banner(self):
        """Print elite mode banner"""
        print()
        print(Fore.CYAN + Style.BRIGHT + "╔════════════════════════════════════════════════════════════════════╗")
        print(Fore.CYAN + Style.BRIGHT + "║                                                                    ║")
        print(Fore.CYAN + Style.BRIGHT + "║" + Fore.MAGENTA + Style.BRIGHT + "              🏆  CENTURY ELITE COMPETITION MODE  🏆               " + Fore.CYAN + Style.BRIGHT + "║")
        print(Fore.CYAN + Style.BRIGHT + "║                                                                    ║")
        print(Fore.CYAN + Style.BRIGHT + "║" + Fore.YELLOW + "              AI-Guided • Time-Optimized • Championship              " + Fore.CYAN + Style.BRIGHT + "║")
        print(Fore.CYAN + Style.BRIGHT + "║                                                                    ║")
        print(Fore.CYAN + Style.BRIGHT + "╚════════════════════════════════════════════════════════════════════╝")
        print()
    
    def display_menu(self):
        """Display elite mode menu"""
        print(Fore.CYAN + Style.BRIGHT + "═" * 70)
        print(Fore.GREEN + Style.BRIGHT + "ELITE MODE OPTIONS")
        print(Fore.CYAN + "═" * 70)
        print()
        
        print(Fore.YELLOW + "[1]" + Fore.WHITE + " 🚀 Quick Start (Auto-Remediation + Critical Scans)")
        print(Fore.YELLOW + "[2]" + Fore.WHITE + " 🎯 Intelligent Assessment (AI-Guided Priority Analysis)")
        print(Fore.YELLOW + "[3]" + Fore.WHITE + " 🔍 Deep Scan (Vulnerability + PrivEsc + Forensics)")
        print(Fore.YELLOW + "[4]" + Fore.WHITE + " 🤖 Automated Remediation (Fix Common Issues)")
        print(Fore.YELLOW + "[5]" + Fore.WHITE + " 📊 Scoring Dashboard (Point Estimation)")
        print(Fore.YELLOW + "[6]" + Fore.WHITE + " 🔄 Rollback Manager (Undo Changes)")
        print(Fore.YELLOW + "[7]" + Fore.WHITE + " 📋 Generate Execution Plan (Time-Optimized)")
        print(Fore.YELLOW + "[8]" + Fore.WHITE + " 🎓 Competition Strategy Guide")
        print()
        print(Fore.CYAN + "─" * 70)
        print(Fore.YELLOW + "[0]" + Fore.WHITE + " Exit Elite Mode")
        print(Fore.CYAN + "═" * 70)
        print()
    
    def quick_start(self):
        """Quick start mode - automated remediation + critical scans"""
        print()
        print(Fore.CYAN + Style.BRIGHT + "╔════════════════════════════════════════════════════════════════════╗")
        print(Fore.CYAN + Style.BRIGHT + "║" + Fore.GREEN + Style.BRIGHT + "                         QUICK START MODE                          " + Fore.CYAN + Style.BRIGHT + "║")
        print(Fore.CYAN + Style.BRIGHT + "╚════════════════════════════════════════════════════════════════════╝")
        print()
        
        print(Fore.YELLOW + "This will execute:")
        print(Fore.WHITE + "  1. Automated remediation of common issues")
        print(Fore.WHITE + "  2. Advanced vulnerability scanner")
        print(Fore.WHITE + "  3. Privilege escalation detector")
        print()
        
        response = input(Fore.CYAN + "Proceed with quick start? [Y/n]: " + Fore.WHITE)
        if response.lower() in ['', 'y', 'yes']:
            # Run automated remediation
            print(Fore.GREEN + "\n[Phase 1/3] Running automated remediation...")
            results = self.remediation_engine.run_automated_remediation(enable_all=True)
            
            print(Fore.GREEN + f"\n✓ Applied {results['total_fixes']} automated fixes")
            
            # Run vulnerability scanner
            print(Fore.GREEN + "\n[Phase 2/3] Running vulnerability scanner...")
            os.system("sudo bash advanced_vulnerability_scanner.sh")
            
            # Run privilege escalation detector
            print(Fore.GREEN + "\n[Phase 3/3] Running privilege escalation detector...")
            os.system("sudo bash privilege_escalation_detector.sh")
            
            print()
            print(Fore.GREEN + Style.BRIGHT + "✓ QUICK START COMPLETE")
            input(Fore.CYAN + "\nPress Enter to continue...")
    
    def intelligent_assessment(self):
        """AI-guided priority analysis"""
        print()
        print(Fore.CYAN + Style.BRIGHT + "╔════════════════════════════════════════════════════════════════════╗")
        print(Fore.CYAN + Style.BRIGHT + "║" + Fore.MAGENTA + Style.BRIGHT + "                    INTELLIGENT ASSESSMENT                         " + Fore.CYAN + Style.BRIGHT + "║")
        print(Fore.CYAN + Style.BRIGHT + "╚════════════════════════════════════════════════════════════════════╝")
        print()
        
        print(Fore.YELLOW + "Analyzing system state...")
        findings = self.priority_engine.analyze_system()
        
        print(Fore.GREEN + f"\n✓ Found {len(findings)} security issues")
        print()
        print(self.priority_engine.generate_report())
        
        # Get time-based recommendations
        print()
        time_remaining = int(input(Fore.CYAN + "Minutes remaining in competition [50]: " + Fore.WHITE) or "50")
        
        print()
        print(Fore.YELLOW + f"Recommendations for {time_remaining} minutes remaining:")
        print(Fore.CYAN + "─" * 70)
        
        recommendations = self.priority_engine.get_recommendations(time_remaining)
        for i, (priority, desc, pts) in enumerate(recommendations[:15], 1):
            color = Fore.RED if priority == "CRITICAL" else Fore.YELLOW if priority == "HIGH" else Fore.CYAN
            print(f"{color}[{priority:8}]{Fore.WHITE} {i:2}. {desc[:50]:<50} {Fore.GREEN}({pts} pts)")
        
        print()
        input(Fore.CYAN + "Press Enter to continue...")
    
    def deep_scan(self):
        """Deep security scanning"""
        print()
        print(Fore.CYAN + Style.BRIGHT + "╔════════════════════════════════════════════════════════════════════╗")
        print(Fore.CYAN + Style.BRIGHT + "║" + Fore.RED + Style.BRIGHT + "                       DEEP SECURITY SCAN                          " + Fore.CYAN + Style.BRIGHT + "║")
        print(Fore.CYAN + Style.BRIGHT + "╚════════════════════════════════════════════════════════════════════╝")
        print()
        
        print(Fore.YELLOW + "Running comprehensive security scans...")
        print()
        
        # Vulnerability scanner
        print(Fore.GREEN + "[1/3] Advanced Vulnerability Scanner...")
        os.system("sudo bash advanced_vulnerability_scanner.sh")
        
        # Privilege escalation detector
        print(Fore.GREEN + "\n[2/3] Privilege Escalation Detector...")
        os.system("sudo bash privilege_escalation_detector.sh")
        
        # Forensics & breach detection
        print(Fore.GREEN + "\n[3/3] Forensics & Breach Detection...")
        os.system("sudo bash forensics_breach_detector.sh")
        
        print()
        print(Fore.GREEN + Style.BRIGHT + "✓ DEEP SCAN COMPLETE")
        input(Fore.CYAN + "\nPress Enter to continue...")
    
    def automated_remediation(self):
        """Run automated remediation"""
        print()
        print(Fore.CYAN + Style.BRIGHT + "╔════════════════════════════════════════════════════════════════════╗")
        print(Fore.CYAN + Style.BRIGHT + "║" + Fore.GREEN + Style.BRIGHT + "                    AUTOMATED REMEDIATION                          " + Fore.CYAN + Style.BRIGHT + "║")
        print(Fore.CYAN + Style.BRIGHT + "╚════════════════════════════════════════════════════════════════════╝")
        print()
        
        print(Fore.YELLOW + "Automated fixes include:")
        print(Fore.WHITE + "  • World-writable files")
        print(Fore.WHITE + "  • Critical file permissions")
        print(Fore.WHITE + "  • Insecure services")
        print(Fore.WHITE + "  • Hacking tools removal")
        print(Fore.WHITE + "  • Empty passwords")
        print(Fore.WHITE + "  • Sudo NOPASSWD entries")
        print(Fore.WHITE + "  • Unauthorized UID 0 users")
        print(Fore.WHITE + "  • Firewall configuration")
        print(Fore.WHITE + "  • SSH hardening")
        print()
        
        results = self.remediation_engine.run_automated_remediation(enable_all=True)
        
        print()
        print(Fore.CYAN + "═" * 70)
        print(Fore.GREEN + Style.BRIGHT + f"✓ Applied {results['total_fixes']} automated fixes")
        print(Fore.CYAN + "═" * 70)
        print()
        
        input(Fore.CYAN + "Press Enter to continue...")
    
    def scoring_dashboard(self):
        """Display scoring dashboard"""
        print()
        print(Fore.CYAN + Style.BRIGHT + "╔════════════════════════════════════════════════════════════════════╗")
        print(Fore.CYAN + Style.BRIGHT + "║" + Fore.YELLOW + Style.BRIGHT + "                      SCORING DASHBOARD                            " + Fore.CYAN + Style.BRIGHT + "║")
        print(Fore.CYAN + Style.BRIGHT + "╚════════════════════════════════════════════════════════════════════╝")
        print()
        
        print(self.scoring_engine.generate_report())
        
        # Show recommendations
        print()
        print(Fore.YELLOW + "Top Recommendations for More Points:")
        print(Fore.CYAN + "─" * 70)
        
        recommendations = self.scoring_engine.get_recommendations(30)
        for i, (priority, desc, pts) in enumerate(recommendations[:10], 1):
            color = Fore.RED if priority == "CRITICAL" else Fore.YELLOW if priority == "HIGH" else Fore.CYAN
            print(f"{color}[{priority:8}]{Fore.WHITE} {i:2}. {desc[:50]:<50} {Fore.GREEN}({pts} pts)")
        
        print()
        input(Fore.CYAN + "Press Enter to continue...")
    
    def rollback_manager_menu(self):
        """Rollback manager interface"""
        print()
        print(Fore.CYAN + Style.BRIGHT + "╔════════════════════════════════════════════════════════════════════╗")
        print(Fore.CYAN + Style.BRIGHT + "║" + Fore.MAGENTA + Style.BRIGHT + "                      ROLLBACK MANAGER                             " + Fore.CYAN + Style.BRIGHT + "║")
        print(Fore.CYAN + Style.BRIGHT + "╚════════════════════════════════════════════════════════════════════╝")
        print()
        
        print(self.rollback_manager.generate_report())
        
        print()
        print(Fore.YELLOW + "Rollback Options:")
        print(Fore.WHITE + "  [1] List all actions")
        print(Fore.WHITE + "  [2] Rollback specific module")
        print(Fore.WHITE + "  [3] Rollback last N minutes")
        print(Fore.WHITE + "  [0] Back to main menu")
        print()
        
        choice = input(Fore.CYAN + "Select option: " + Fore.WHITE)
        
        if choice == "1":
            actions = self.rollback_manager.list_actions(rolled_back=False)
            print()
            print(Fore.YELLOW + f"Active Actions ({len(actions)}):")
            for action in actions[-20:]:
                print(f"  [{action.module_name:20}] {action.description}")
        
        elif choice == "2":
            module_name = input(Fore.CYAN + "Module name to rollback: " + Fore.WHITE)
            count = self.rollback_manager.rollback_module(module_name)
            print(Fore.GREEN + f"\n✓ Rolled back {count} actions")
        
        elif choice == "3":
            minutes = int(input(Fore.CYAN + "Rollback last N minutes: " + Fore.WHITE) or "5")
            count = self.rollback_manager.rollback_since(minutes)
            print(Fore.GREEN + f"\n✓ Rolled back {count} actions")
        
        print()
        input(Fore.CYAN + "Press Enter to continue...")
    
    def generate_execution_plan(self):
        """Generate time-optimized execution plan"""
        print()
        print(Fore.CYAN + Style.BRIGHT + "╔════════════════════════════════════════════════════════════════════╗")
        print(Fore.CYAN + Style.BRIGHT + "║" + Fore.GREEN + Style.BRIGHT + "                    EXECUTION PLAN GENERATOR                       " + Fore.CYAN + Style.BRIGHT + "║")
        print(Fore.CYAN + Style.BRIGHT + "╚════════════════════════════════════════════════════════════════════╝")
        print()
        
        # Analyze system first
        print(Fore.YELLOW + "Analyzing system...")
        self.priority_engine.analyze_system()
        
        # Get time constraint
        time_available = int(input(Fore.CYAN + "Minutes available [50]: " + Fore.WHITE) or "50")
        
        # Generate plan
        plan = self.priority_engine.generate_execution_plan(time_available)
        
        print()
        print(Fore.GREEN + Style.BRIGHT + "═" * 70)
        print(Fore.GREEN + Style.BRIGHT + f"OPTIMIZED EXECUTION PLAN ({plan.total_estimated_time} minutes)")
        print(Fore.GREEN + Style.BRIGHT + "═" * 70)
        print()
        print(Fore.CYAN + f"Estimated Time: {plan.total_estimated_time} minutes")
        print(Fore.GREEN + f"Estimated Points: {plan.total_estimated_points}")
        print(Fore.YELLOW + f"Rationale: {plan.rationale}")
        print()
        
        if plan.warnings:
            print(Fore.RED + "Warnings:")
            for warning in plan.warnings:
                print(Fore.YELLOW + f"  {warning}")
            print()
        
        print(Fore.CYAN + "Recommended Module Sequence:")
        print(Fore.CYAN + "─" * 70)
        
        cumulative_time = 0
        for i, module_info in enumerate(plan.modules_sequence, 1):
            cumulative_time += module_info['estimated_time']
            threat = module_info.get('threat_level', 0)
            color = Fore.RED if threat >= 90 else Fore.YELLOW if threat >= 70 else Fore.CYAN
            
            print(f"{color}{i:2}. [{cumulative_time:3}min]{Fore.WHITE} {module_info['module']:25} "
                  f"{Fore.CYAN}{module_info['reason'][:30]:<30} "
                  f"{Fore.GREEN}({module_info['estimated_time']}min, {module_info.get('estimated_points', 0)}pts)")
        
        print()
        
        # Save plan
        plan_file = self.century_root / "execution_plan.txt"
        with open(plan_file, 'w') as f:
            f.write(f"Century Elite Mode Execution Plan\n")
            f.write(f"Generated: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n")
            f.write(f"Time Available: {time_available} minutes\n")
            f.write(f"Estimated Time: {plan.total_estimated_time} minutes\n")
            f.write(f"Estimated Points: {plan.total_estimated_points}\n\n")
            f.write("Module Sequence:\n")
            for i, module_info in enumerate(plan.modules_sequence, 1):
                f.write(f"{i}. {module_info['module']} - {module_info['reason']}\n")
        
        print(Fore.GREEN + f"✓ Plan saved to: {plan_file}")
        print()
        input(Fore.CYAN + "Press Enter to continue...")
    
    def strategy_guide(self):
        """Display competition strategy guide"""
        print()
        print(Fore.CYAN + Style.BRIGHT + "╔════════════════════════════════════════════════════════════════════╗")
        print(Fore.CYAN + Style.BRIGHT + "║" + Fore.YELLOW + Style.BRIGHT + "                  COMPETITION STRATEGY GUIDE                       " + Fore.CYAN + Style.BRIGHT + "║")
        print(Fore.CYAN + Style.BRIGHT + "╚════════════════════════════════════════════════════════════════════╝")
        print()
        
        guide = """
╔══════════════════════════════════════════════════════════════════════╗
║                    50-MINUTE CHAMPIONSHIP STRATEGY                   ║
╚══════════════════════════════════════════════════════════════════════╝

Phase 1: ASSESSMENT (0-5 minutes) 🔍
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  → Run: Intelligent Assessment (Option 2)
  → Identify: Top threats and quick wins
  → Prioritize: High-point, low-time actions
  ✓ GOAL: Know exactly what to attack

Phase 2: QUICK WINS (5-15 minutes) ⚡
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  → Run: Automated Remediation (Option 4)
  → Execute: Top 5 critical items from assessment
  → Target: 40-60 points minimum
  ✓ GOAL: Bank guaranteed points fast

Phase 3: DEEP HARDENING (15-35 minutes) 🛡️
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  → Focus: User security, network hardening, services
  → Modules: users, sshd, ufw, services, password_policy
  → Check: Scoring dashboard every 10 minutes
  ✓ GOAL: Comprehensive hardening

Phase 4: FINAL SWEEP (35-48 minutes) 🔬
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  → Run: Deep Scan (Option 3)
  → Hunt: Remaining vulnerabilities
  → Execute: Any remaining high-value actions
  ✓ GOAL: Catch every possible point

Phase 5: VERIFICATION (48-50 minutes) ✅
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  → Verify: Critical services still running
  → Check: No accidental breakage
  → Review: Scoring dashboard
  ✓ GOAL: Protect your score

╔══════════════════════════════════════════════════════════════════════╗
║                         PRO TIPS FOR VICTORY                         ║
╚══════════════════════════════════════════════════════════════════════╝

💡 Use Quick Start (Option 1) if under time pressure
💡 Check rollback manager if something breaks
💡 Scoring dashboard shows point estimation - aim for 80+
💡 Deep scan before Phase 4 catches hidden vulnerabilities
💡 Generate execution plan for optimal sequencing
💡 Automated remediation is your safety net

╔══════════════════════════════════════════════════════════════════════╗
║                    POINT OPTIMIZATION TACTICS                        ║
╚══════════════════════════════════════════════════════════════════════╝

🎯 User Security:        30-40 points available
🎯 Service Hardening:    20-30 points available
🎯 Network Security:     15-20 points available
🎯 File Permissions:     10-15 points available
🎯 Authentication:       10-15 points available
🎯 Malware/Forensics:    10-20 points available

TOTAL POTENTIAL:         95-140 points

Championship Score:      90+ points
Gold Tier:              75-90 points
Silver Tier:            60-75 points

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Remember: Speed matters, but accuracy wins championships!
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        """
        
        print(guide)
        print()
        input(Fore.CYAN + "Press Enter to continue...")
    
    def run(self):
        """Main elite mode loop"""
        self.print_banner()
        
        while True:
            self.display_menu()
            
            choice = input(Fore.CYAN + "Select option: " + Fore.WHITE)
            
            if choice == "1":
                self.quick_start()
            elif choice == "2":
                self.intelligent_assessment()
            elif choice == "3":
                self.deep_scan()
            elif choice == "4":
                self.automated_remediation()
            elif choice == "5":
                self.scoring_dashboard()
            elif choice == "6":
                self.rollback_manager_menu()
            elif choice == "7":
                self.generate_execution_plan()
            elif choice == "8":
                self.strategy_guide()
            elif choice == "0":
                print()
                print(Fore.GREEN + "Exiting Elite Mode. Good luck in competition! 🏆")
                print()
                break
            else:
                print(Fore.RED + "\nInvalid option. Please try again.")


if __name__ == "__main__":
    # Check for root
    if os.geteuid() != 0:
        print(Fore.RED + "Error: Elite mode requires root privileges")
        print(Fore.YELLOW + "Run with: sudo python3 elite_mode.py")
        sys.exit(1)
    
    elite = EliteCompetitionMode()
    elite.run()
