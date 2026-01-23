#!/usr/bin/env python3
"""
Century Scripts - Enhanced Orchestrator
Main entry point for CyberPatriot competition hardening
Version 2.0 - Complete rewrite with modular architecture
"""

import os
import sys
from pathlib import Path

# Add lib directory to Python path
lib_dir = Path(__file__).parent / 'lib'
sys.path.insert(0, str(lib_dir))

from logger import get_logger, ActionType, LogLevel
from utils import (
    print_banner, print_section, print_status, confirm_action,
    create_menu, require_root, get_current_user, BackupManager
)
from config import get_config, CenturyConfig
from cyberpatriot_checks import CyberPatriotChecker
from colorama import Fore, Style, init

# Initialize colorama
init(autoreset=True)


class CenturyOrchestrator:
    """
    Main orchestrator for Century hardening scripts.
    Manages execution of all hardening modules with comprehensive logging and error handling.
    """
    
    def __init__(self):
        """Initialize the orchestrator"""
        self.config = get_config()
        self.logger = get_logger("century_orchestrator", log_dir=self.config.paths.log_dir)
        self.backup_manager = BackupManager(self.config.paths.backup_dir)
        self.user = get_current_user()
        self.century_root = Path(self.config.paths.century_root)
        self.status_file = self.century_root / "status.txt"
        
        # Load module definitions
        self.modules = self._define_modules()
        self.status = self._load_status()
        
        self.logger.info("Century Orchestrator initialized")
        self.logger.info(f"User: {self.user}")
        self.logger.info(f"Century Root: {self.century_root}")
    
    def _define_modules(self):
        """
        Define all hardening modules with metadata.
        
        Returns:
            List of module dictionaries
        """
        return [
            {
                'id': 1,
                'name': 'Configure APT',
                'script': 'fixing_apt.sh',
                'description': 'Configure package manager for security updates',
                'category': 'system',
                'requires_root': True
            },
            {
                'id': 2,
                'name': 'Harden Cron',
                'script': 'cron_hardening.sh',
                'description': 'Secure cron jobs and scheduled tasks',
                'category': 'system',
                'requires_root': True
            },
            {
                'id': 3,
                'name': 'Set File Permissions',
                'script': 'permissions.sh',
                'description': 'Set proper permissions on system files',
                'category': 'filesystem',
                'requires_root': True
            },
            {
                'id': 4,
                'name': 'Setup Firewall',
                'script': 'ufw.sh',
                'description': 'Configure UFW firewall rules',
                'category': 'network',
                'requires_root': True
            },
            {
                'id': 5,
                'name': 'Manage Users',
                'script': 'users.sh',
                'description': 'Audit and manage user accounts',
                'category': 'users',
                'requires_root': True
            },
            {
                'id': 6,
                'name': 'Check Sudoers',
                'script': 'sudoers.sh',
                'description': 'Audit sudoers configuration',
                'category': 'users',
                'requires_root': True
            },
            {
                'id': 7,
                'name': 'Change Passwords',
                'script': 'passwords.sh',
                'description': 'Force password changes for users',
                'category': 'users',
                'requires_root': True
            },
            {
                'id': 8,
                'name': 'Set Password Policy',
                'script': 'password_policy.sh',
                'description': 'Configure password complexity and aging',
                'category': 'users',
                'requires_root': True
            },
            {
                'id': 9,
                'name': 'Remove Hacking Tools',
                'script': 'remove_hacking_tools.sh',
                'description': 'Remove prohibited software and games',
                'category': 'software',
                'requires_root': True
            },
            {
                'id': 10,
                'name': 'Disable Services',
                'script': 'services.sh',
                'description': 'Disable non-critical and insecure services',
                'category': 'services',
                'requires_root': True
            },
            {
                'id': 11,
                'name': 'Updates Policy',
                'script': 'update_policy.sh',
                'description': 'Configure automatic security updates',
                'category': 'system',
                'requires_root': True
            },
            {
                'id': 12,
                'name': 'Harden PAM',
                'script': 'pam_hardening.sh',
                'description': 'Configure PAM authentication policies',
                'category': 'security',
                'requires_root': True
            },
            {
                'id': 13,
                'name': 'Harden SSH',
                'script': 'sshd_hardening.sh',
                'description': 'Secure SSH daemon configuration',
                'category': 'network',
                'requires_root': True
            },
            {
                'id': 14,
                'name': 'Harden Sysctl',
                'script': 'sysctl_hardening.sh',
                'description': 'Configure kernel security parameters',
                'category': 'kernel',
                'requires_root': True
            },
            {
                'id': 15,
                'name': 'Harden Display Manager',
                'script': 'display_manager.sh',
                'description': 'Secure gdm3 or lightdm configuration and prompt to restart',
                'category': 'users',
                'requires_root': True
            },
            {
                'id': 16,
                'name': 'Harden Apache',
                'script': 'apache.sh',
                'description': 'Secure Apache web server',
                'category': 'services',
                'requires_root': True
            },
            {
                'id': 17,
                'name': 'Disable Core Dumps',
                'script': 'disable_core_dumps.sh',
                'description': 'Disable core dump generation',
                'category': 'system',
                'requires_root': True
            },
            {
                'id': 18,
                'name': 'Remove Double Kernels',
                'script': 'clean_kernels.sh',
                'description': 'Remove old kernels safely and update GRUB',
                'category': 'system',
                'requires_root': True
            },
            {
                'id': 19,
                'name': 'Nmap Self Scan',
                'script': 'nmap.sh',
                'description': 'Scan system for open ports',
                'category': 'audit',
                'requires_root': False
            },
            {
                'id': 20,
                'name': 'Find Bad Files',
                'script': 'locate_files.sh',
                'description': 'Search for suspicious files',
                'category': 'audit',
                'requires_root': True
            },
            {
                'id': 21,
                'name': 'ClamAV Scan',
                'script': 'clamav.sh',
                'description': 'Run antivirus scan',
                'category': 'audit',
                'requires_root': True
            },
            {
                'id': 22,
                'name': 'Stegseek Scan',
                'script': 'stegseek.sh',
                'description': 'Check for steganography',
                'category': 'audit',
                'requires_root': False
            },
            {
                'id': 23,
                'name': 'Audit User Security',
                'script': 'hidden_users.sh',
                'description': 'Comprehensive user security auditing - 9 checks (optimized)',
                'category': 'users',
                'requires_root': True
            },
            {
                'id': 24,
                'name': 'Manage Groups',
                'script': 'groups.sh',
                'description': 'Display and manage system groups',
                'category': 'users',
                'requires_root': True
            },
            {
                'id': 25,
                'name': 'Audit SUID Files',
                'script': 'suid.sh',
                'description': 'Find and audit SUID/SGID files',
                'category': 'audit',
                'requires_root': True
            },
            {
                'id': 26,
                'name': 'Rootkit Detection',
                'script': 'rootkits_backdoors.sh',
                'description': 'Scan for rootkits and backdoors',
                'category': 'audit',
                'requires_root': True
            },
            {
                'id': 27,
                'name': 'Browser Security',
                'script': 'browser.sh',
                'description': 'Configure browser security settings',
                'category': 'security',
                'requires_root': False
            },
            {
                'id': 28,
                'name': 'CIS: Auditd Hardening',
                'script': 'auditd_hardening.sh',
                'description': 'Configure system auditing (CIS 4.1)',
                'category': 'cis-benchmark',
                'requires_root': True
            },
            {
                'id': 29,
                'name': 'CIS: Filesystem Hardening',
                'script': 'filesystem_hardening.sh',
                'description': 'Harden filesystem mount options (CIS 1.1)',
                'category': 'cis-benchmark',
                'requires_root': True
            },
            {
                'id': 30,
                'name': 'CIS: Bootloader Hardening',
                'script': 'bootloader_hardening.sh',
                'description': 'Secure GRUB bootloader (CIS 1.4)',
                'category': 'cis-benchmark',
                'requires_root': True
            },
            {
                'id': 31,
                'name': 'CIS: Access Control',
                'script': 'access_control_hardening.sh',
                'description': 'Configure AppArmor MAC (CIS 1.6)',
                'category': 'cis-benchmark',
                'requires_root': True
            },
            {
                'id': 32,
                'name': 'Linux Mint Hardening',
                'script': 'mint_hardening.sh',
                'description': 'Comprehensive Linux Mint 21 specific hardening',
                'category': 'mint',
                'requires_root': True
            },
            {
                'id': 33,
                'name': 'AIDE Integrity Detection',
                'script': 'aide_hardening.sh',
                'description': 'Advanced Intrusion Detection Environment setup',
                'category': 'audit',
                'requires_root': True
            },
        ]
    
    def _load_status(self):
        """
        Load status from status.txt file.
        
        Returns:
            List of status codes
        """
        try:
            with open(self.status_file, 'r') as f:
                return [line.strip() for line in f.readlines()]
        except FileNotFoundError:
            self.logger.warning(f"Status file not found: {self.status_file}")
            # Create default status (all "2" = not tried)
            status = ['2'] * len(self.modules)
            self._save_status(status)
            return status
        except Exception as e:
            self.logger.error(f"Error loading status: {e}")
            return ['2'] * len(self.modules)
    
    def _save_status(self, status):
        """
        Save status to status.txt file.
        
        Args:
            status: List of status codes
        """
        try:
            with open(self.status_file, 'w') as f:
                f.write('\n'.join(status) + '\n')
        except Exception as e:
            self.logger.error(f"Error saving status: {e}")
    
    def _update_status(self, module_index, status_code):
        """
        Update status for a specific module.
        
        Args:
            module_index: Index of module in list (0-based)
            status_code: Status code (0=success, 1=failed, 2=not tried)
        """
        self.status[module_index] = str(status_code)
        self._save_status(self.status)
        self.logger.info(f"Updated status for module {module_index + 1} to {status_code}")
    
    def print_main_banner(self):
        """Print the main Century banner"""
        print(f"{Fore.BLUE}")
        print(" ██████╗███████╗███╗   ██╗████████╗██╗   ██╗██████╗ ██╗   ██╗")
        print("██╔════╝██╔════╝████╗  ██║╚══██╔══╝██║   ██║██╔══██╗╚██╗ ██╔╝")
        print("██║     █████╗  ██╔██╗ ██║   ██║   ██║   ██║██████╔╝ ╚████╔╝")
        print("██║     ██╔══╝  ██║╚██╗██║   ██║   ██║   ██║██╔══██╗  ╚██╔╝")
        print("╚██████╗███████╗██║ ╚████║   ██║   ╚██████╔╝██║  ██║   ██║")
        print(f" ╚═════╝╚══════╝╚═╝  ╚═══╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝   ╚═╝{Style.RESET_ALL}")
        print(f"\n{Fore.CYAN}Enhanced CyberPatriot Hardening Suite v2.0{Style.RESET_ALL}")
        print(f"{Fore.CYAN}For Ubuntu Server - Competition Ready{Style.RESET_ALL}\n")
    
    def print_menu(self):
        """Print the interactive menu"""
        print_section("HARDENING MODULES", Fore.CYAN)
        
        # Group modules by category
        categories = {}
        for module in self.modules:
            category = module['category']
            if category not in categories:
                categories[category] = []
            categories[category].append(module)
        
        # Display modules by category
        for category, mods in sorted(categories.items()):
            print(f"\n{Fore.YELLOW}▸ {category.upper()}{Style.RESET_ALL}")
            for module in mods:
                idx = module['id'] - 1
                status = self.status[idx]
                
                # Format status
                if status == '0':
                    status_str = f"{Fore.GREEN}✓ Success{Style.RESET_ALL}"
                elif status == '1':
                    status_str = f"{Fore.RED}✗ Failed{Style.RESET_ALL}"
                else:
                    status_str = f"{Fore.WHITE}○ Not Run{Style.RESET_ALL}"
                
                print(f"  {Fore.CYAN}{module['id']:2d}.{Style.RESET_ALL} {module['name']:30s} {status_str}")
        
        print(f"\n{Fore.YELLOW}Special Options:{Style.RESET_ALL}")
        print(f"  {Fore.CYAN}77.{Style.RESET_ALL} Run Security Scan (CyberPatriot checks)")
        print(f"  {Fore.CYAN}88.{Style.RESET_ALL} Run All Modules")
        print(f"  {Fore.CYAN}99.{Style.RESET_ALL} Generate Report")
        print(f"  {Fore.CYAN} 0.{Style.RESET_ALL} Exit")
    
    def execute_module(self, module):
        """
        Execute a hardening module.
        
        Args:
            module: Module dictionary
            
        Returns:
            Exit code (0=success, non-zero=failure)
        """
        module_id = module['id']
        module_name = module['name']
        script_name = module['script']
        
        self.logger.info(f"Executing module: {module_name}")
        print_section(f"Executing: {module_name}", Fore.BLUE)
        print(f"{Fore.WHITE}Description: {module['description']}{Style.RESET_ALL}\n")
        
        # Build script path
        script_path = self.century_root / script_name
        
        if not script_path.exists():
            self.logger.error(f"Script not found: {script_path}")
            print_status(f"Script not found: {script_path}", "error")
            return 1
        
        # Confirm execution
        if self.config.safety.require_confirmation:
            if not confirm_action(f"Execute '{module_name}'?", default=True):
                self.logger.info(f"User cancelled execution of {module_name}")
                print_status("Execution cancelled", "warning")
                return 2
        
        # Check root requirement
        if module['requires_root'] and not os.geteuid() == 0:
            self.logger.error(f"Module {module_name} requires root access")
            print_status("This module requires root access", "error")
            return 1
        
        # Execute script
        self.logger.info(f"Running script: {script_path}")
        try:
            import subprocess
            result = subprocess.run(
                ['bash', str(script_path)],
                cwd=str(self.century_root),
                capture_output=False
            )
            
            exit_code = result.returncode
            
            if exit_code == 0:
                self.logger.success(f"Module {module_name} completed successfully")
                print_status(f"Module completed successfully", "success")
                self._update_status(module_id - 1, 0)
            else:
                self.logger.error(f"Module {module_name} failed with exit code {exit_code}")
                print_status(f"Module failed with exit code {exit_code}", "error")
                self._update_status(module_id - 1, 1)
            
            return exit_code
            
        except Exception as e:
            self.logger.error(f"Error executing module {module_name}: {e}")
            print_status(f"Error: {e}", "error")
            self._update_status(module_id - 1, 1)
            return 1
    
    def run_security_scan(self):
        """Run comprehensive security checks"""
        print_section("CyberPatriot Security Scan", Fore.MAGENTA)
        
        self.logger.info("Starting comprehensive security scan...")
        checker = CyberPatriotChecker(self.logger)
        
        results = checker.run_all_checks()
        
        # Display results summary
        print_section("Security Scan Results", Fore.YELLOW)
        
        total_findings = sum(len(findings) for findings in results.values())
        print(f"\n{Fore.CYAN}Total Findings: {total_findings}{Style.RESET_ALL}\n")
        
        for check_name, findings in results.items():
            if findings:
                print(f"{Fore.YELLOW}▸ {check_name.replace('_', ' ').title()}: {len(findings)} findings{Style.RESET_ALL}")
                
                # Show high/critical findings
                critical_findings = [f for f in findings if f.get('severity') in ['CRITICAL', 'HIGH', 'MEDIUM', 'LOW']]
                if critical_findings:
                    for finding in critical_findings[:5]:  # Show first 5
                        severity = finding.get('severity', 'UNKNOWN')
                        desc = finding.get('description', 'No description')
                        color = Fore.RED if severity == 'CRITICAL' else Fore.YELLOW
                        print(f"  {color}[{severity}]{Style.RESET_ALL} {desc}")
        
        print(f"\n{Fore.CYAN}Full results saved to log file{Style.RESET_ALL}")
        self.logger.info("Security scan complete")
    
    def run_all_modules(self):
        """Run all hardening modules in sequence"""
        print_section("Running All Modules", Fore.MAGENTA)
        
        if not confirm_action("Run all hardening modules? This will take some time.", default=False):
            self.logger.info("User cancelled run all")
            return
        
        self.logger.info("Starting batch execution of all modules")
        
        success_count = 0
        failed_count = 0
        skipped_count = 0
        
        for module in self.modules:
            print(f"\n{Fore.CYAN}{'=' * 80}{Style.RESET_ALL}")
            exit_code = self.execute_module(module)
            
            if exit_code == 0:
                success_count += 1
            elif exit_code == 2:
                skipped_count += 1
            else:
                failed_count += 1
        
        # Display summary
        print_section("Execution Summary", Fore.GREEN)
        print(f"  {Fore.GREEN}Successful: {success_count}{Style.RESET_ALL}")
        print(f"  {Fore.RED}Failed: {failed_count}{Style.RESET_ALL}")
        print(f"  {Fore.YELLOW}Skipped: {skipped_count}{Style.RESET_ALL}")
        
        self.logger.info(f"Batch execution complete: {success_count} success, {failed_count} failed, {skipped_count} skipped")
    
    def generate_report(self):
        """Generate comprehensive hardening report"""
        print_section("Generating Report", Fore.CYAN)
        
        self.logger.info("Generating comprehensive report...")
        
        # Generate summary
        summary = self.logger.generate_summary()
        print(summary)
        
        self.logger.info("Report generation complete")
    
    def main_loop(self):
        """Main interactive loop"""
        while True:
            self.print_main_banner()
            self.print_menu()
            
            try:
                choice = input(f"\n{Fore.CYAN}Enter your choice: {Style.RESET_ALL}").strip()
                
                if not choice:
                    continue
                
                choice_num = int(choice)
                
                if choice_num == 0:
                    print(f"\n{Fore.GREEN}Thank you for using Century Scripts!{Style.RESET_ALL}")
                    self.logger.info("User exited application")
                    break
                
                elif choice_num == 77:
                    self.run_security_scan()
                    input(f"\n{Fore.CYAN}Press Enter to continue...{Style.RESET_ALL}")
                
                elif choice_num == 88:
                    self.run_all_modules()
                    input(f"\n{Fore.CYAN}Press Enter to continue...{Style.RESET_ALL}")
                
                elif choice_num == 99:
                    self.generate_report()
                    input(f"\n{Fore.CYAN}Press Enter to continue...{Style.RESET_ALL}")
                
                elif 1 <= choice_num <= len(self.modules):
                    module = self.modules[choice_num - 1]
                    self.execute_module(module)
                    input(f"\n{Fore.CYAN}Press Enter to continue...{Style.RESET_ALL}")
                
                else:
                    print(f"{Fore.RED}Invalid choice. Please try again.{Style.RESET_ALL}")
                    
            except ValueError:
                print(f"{Fore.RED}Invalid input. Please enter a number.{Style.RESET_ALL}")
            except KeyboardInterrupt:
                print(f"\n\n{Fore.YELLOW}Interrupted by user{Style.RESET_ALL}")
                if confirm_action("Are you sure you want to exit?", default=False):
                    break
            except Exception as e:
                self.logger.error(f"Unexpected error: {e}")
                print(f"{Fore.RED}Error: {e}{Style.RESET_ALL}")
    
    def cleanup(self):
        """Cleanup and close resources"""
        self.logger.info("Shutting down Century Orchestrator")
        self.logger.close()


def main():
    """Main entry point"""
    # Check if running as root
    if os.geteuid() != 0:
        print(f"{Fore.YELLOW}Warning: Not running as root. Some modules will fail.{Style.RESET_ALL}")
        print(f"{Fore.YELLOW}Please run with: sudo python3 century.py{Style.RESET_ALL}\n")
        
        if not confirm_action("Continue anyway?", default=False):
            sys.exit(1)
    
    # Create orchestrator
    orchestrator = CenturyOrchestrator()
    
    try:
        orchestrator.main_loop()
    finally:
        orchestrator.cleanup()


if __name__ == "__main__":
    main()
