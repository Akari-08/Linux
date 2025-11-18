#!/usr/bin/env python3
"""
Century Scripts - CyberPatriot Security Checks
Comprehensive security checks for CyberPatriot competition
Incorporates techniques from bigBrainStrat collection
"""

import os
import re
import subprocess
from typing import List, Dict, Tuple, Optional
from pathlib import Path
from .logger import CenturyLogger, ActionType
from .utils import run_command


class CyberPatriotChecker:
    """
    Comprehensive security checker for CyberPatriot competitions.
    Implements various detection techniques from bigBrainStrat repositories.
    """
    
    def __init__(self, logger: CenturyLogger):
        """
        Initialize the checker.
        
        Args:
            logger: CenturyLogger instance for logging findings
        """
        self.logger = logger
    
    def check_unauthorized_users(self) -> List[Dict]:
        """
        Check for unauthorized users with various techniques.
        
        Returns:
            List of findings with user details
        """
        findings = []
        
        # Check for users with UID 0 (root equivalent)
        self.logger.info("Checking for users with UID 0 (hidden root accounts)...")
        returncode, stdout, _ = run_command(
            "awk -F: '$3 == 0 && $1 != \"root\" {print $1,$3}' /etc/passwd",
            check=False
        )
        
        if returncode == 0 and stdout.strip():
            for line in stdout.strip().split('\n'):
                if line:
                    parts = line.split()
                    if len(parts) >= 2:
                        username = parts[0]
                        findings.append({
                            'type': 'HIDDEN_ROOT_USER',
                            'severity': 'CRITICAL',
                            'username': username,
                            'uid': parts[1],
                            'description': f"User '{username}' has UID 0 (root privileges)"
                        })
                        self.logger.log_finding(
                            "HIDDEN_ROOT_USER",
                            "CRITICAL",
                            f"User '{username}' has UID 0",
                            {'username': username, 'uid': 0}
                        )
        
        # Check for users with empty passwords
        self.logger.info("Checking for users with empty passwords...")
        returncode, stdout, _ = run_command(
            "awk -F: '($2 == \"\") {print $1}' /etc/shadow",
            check=False
        )
        
        if returncode == 0 and stdout.strip():
            for username in stdout.strip().split('\n'):
                if username:
                    findings.append({
                        'type': 'EMPTY_PASSWORD',
                        'severity': 'CRITICAL',
                        'username': username,
                        'description': f"User '{username}' has an empty password"
                    })
                    self.logger.log_finding(
                        "EMPTY_PASSWORD",
                        "CRITICAL",
                        f"User '{username}' has empty password",
                        {'username': username}
                    )
        
        # Check for duplicate UIDs
        self.logger.info("Checking for duplicate UIDs...")
        returncode, stdout, _ = run_command(
            "awk -F: '{print $3}' /etc/passwd | sort | uniq -d",
            check=False
        )
        
        if returncode == 0 and stdout.strip():
            for uid in stdout.strip().split('\n'):
                if uid:
                    # Get users with this UID
                    _, users_output, _ = run_command(
                        f"awk -F: '$3 == {uid} {{print $1}}' /etc/passwd",
                        check=False
                    )
                    users = users_output.strip().split('\n')
                    findings.append({
                        'type': 'DUPLICATE_UID',
                        'severity': 'HIGH',
                        'uid': uid,
                        'users': users,
                        'description': f"Multiple users share UID {uid}: {', '.join(users)}"
                    })
                    self.logger.log_finding(
                        "DUPLICATE_UID",
                        "HIGH",
                        f"Duplicate UID {uid}",
                        {'uid': uid, 'users': users}
                    )
        
        # Check for users with unusual shells
        self.logger.info("Checking for users with unusual shells...")
        returncode, stdout, _ = run_command(
            "awk -F: '$7 !~ /\\/(bash|sh|dash|zsh|fish|nologin|false)$/ && $7 != \"\" {print $1,$7}' /etc/passwd",
            check=False
        )
        
        if returncode == 0 and stdout.strip():
            for line in stdout.strip().split('\n'):
                if line:
                    parts = line.split(None, 1)
                    if len(parts) >= 2:
                        username, shell = parts[0], parts[1]
                        findings.append({
                            'type': 'UNUSUAL_SHELL',
                            'severity': 'MEDIUM',
                            'username': username,
                            'shell': shell,
                            'description': f"User '{username}' has unusual shell: {shell}"
                        })
                        self.logger.log_finding(
                            "UNUSUAL_SHELL",
                            "MEDIUM",
                            f"User '{username}' has unusual shell",
                            {'username': username, 'shell': shell}
                        )
        
        return findings
    
    def check_malware_indicators(self) -> List[Dict]:
        """
        Check for common malware indicators.
        
        Returns:
            List of findings with malware indicators
        """
        findings = []
        
        # Check for suspicious processes
        self.logger.info("Checking for suspicious processes...")
        suspicious_process_names = [
            'nc', 'netcat', 'ncat',  # Netcat variants
            'cryptominer', 'xmrig', 'minerd',  # Crypto miners
            'keylogger', 'backdoor',
            'rootkit',
        ]
        
        for proc_name in suspicious_process_names:
            returncode, stdout, _ = run_command(
                f"pgrep -fl '{proc_name}' 2>/dev/null",
                check=False
            )
            
            if returncode == 0 and stdout.strip():
                for line in stdout.strip().split('\n'):
                    if line:
                        findings.append({
                            'type': 'SUSPICIOUS_PROCESS',
                            'severity': 'HIGH',
                            'process': line,
                            'description': f"Suspicious process running: {line}"
                        })
                        self.logger.log_finding(
                            "SUSPICIOUS_PROCESS",
                            "HIGH",
                            f"Suspicious process: {proc_name}",
                            {'process': line}
                        )
        
        # Check for suspicious network connections
        self.logger.info("Checking for suspicious network connections...")
        returncode, stdout, _ = run_command(
            "netstat -tuanp 2>/dev/null | grep ESTABLISHED | grep -v '127.0.0.1' | grep -v '::1'",
            check=False
        )
        
        if returncode == 0 and stdout.strip():
            lines = stdout.strip().split('\n')
            if len(lines) > 10:  # Many connections could indicate compromise
                self.logger.log_finding(
                    "EXCESSIVE_CONNECTIONS",
                    "MEDIUM",
                    f"Large number of network connections: {len(lines)}",
                    {'count': len(lines)}
                )
        
        # Check for files in /tmp with suspicious permissions
        self.logger.info("Checking /tmp for suspicious files...")
        returncode, stdout, _ = run_command(
            "find /tmp -type f -perm -111 2>/dev/null | head -20",
            check=False
        )
        
        if returncode == 0 and stdout.strip():
            for filepath in stdout.strip().split('\n'):
                if filepath:
                    findings.append({
                        'type': 'SUSPICIOUS_TMP_FILE',
                        'severity': 'MEDIUM',
                        'file': filepath,
                        'description': f"Executable file in /tmp: {filepath}"
                    })
        
        return findings
    
    def check_suspicious_services(self) -> List[Dict]:
        """
        Check for suspicious or insecure services.
        
        Returns:
            List of findings with service details
        """
        findings = []
        
        # List of insecure services (from bigBrainStrat)
        insecure_services = [
            'telnet', 'rsh-server', 'rsh', 'nis', 'tftp', 'talk',
            'inetd', 'xinetd', 'chargen', 'daytime', 'discard',
            'echo', 'time', 'finger'
        ]
        
        self.logger.info("Checking for insecure services...")
        for service in insecure_services:
            returncode, stdout, _ = run_command(
                f"systemctl is-active {service} 2>/dev/null",
                check=False
            )
            
            if returncode == 0 and stdout.strip() == 'active':
                findings.append({
                    'type': 'INSECURE_SERVICE',
                    'severity': 'HIGH',
                    'service': service,
                    'description': f"Insecure service '{service}' is active"
                })
                self.logger.log_finding(
                    "INSECURE_SERVICE",
                    "HIGH",
                    f"Insecure service active: {service}",
                    {'service': service}
                )
        
        # Check for services with non-standard ports
        self.logger.info("Checking for services on unusual ports...")
        returncode, stdout, _ = run_command(
            "netstat -tuln 2>/dev/null | awk '{print $4}' | grep -o '[0-9]*$' | sort -u",
            check=False
        )
        
        if returncode == 0:
            suspicious_ports = []
            standard_ports = {'22', '80', '443', '53', '25', '110', '143', '3306', '5432'}
            
            for port in stdout.strip().split('\n'):
                if port and port.isdigit():
                    port_num = int(port)
                    # Check for ports commonly used by malware
                    if port_num in [1337, 31337, 4444, 5555, 6666, 7777, 8888, 9999, 12345]:
                        suspicious_ports.append(port)
                        findings.append({
                            'type': 'SUSPICIOUS_PORT',
                            'severity': 'HIGH',
                            'port': port,
                            'description': f"Service listening on suspicious port: {port}"
                        })
                        self.logger.log_finding(
                            "SUSPICIOUS_PORT",
                            "HIGH",
                            f"Suspicious port open: {port}",
                            {'port': port}
                        )
        
        return findings
    
    def check_suid_files(self) -> List[Dict]:
        """
        Check for unauthorized SUID files.
        
        Returns:
            List of findings with SUID file details
        """
        findings = []
        
        # Common legitimate SUID binaries
        suid_whitelist = [
            '/bin/su', '/bin/sudo', '/bin/mount', '/bin/umount',
            '/bin/ping', '/bin/ping6',
            '/usr/bin/passwd', '/usr/bin/chfn', '/usr/bin/chsh',
            '/usr/bin/gpasswd', '/usr/bin/newgrp',
            '/usr/bin/sudo', '/usr/bin/su',
            '/usr/lib/dbus-1.0/dbus-daemon-launch-helper',
            '/usr/lib/openssh/ssh-keysign',
        ]
        
        self.logger.info("Checking for SUID files...")
        returncode, stdout, _ = run_command(
            "find / -type f -perm -4000 2>/dev/null",
            check=False,
            timeout=60
        )
        
        if returncode == 0:
            for filepath in stdout.strip().split('\n'):
                if filepath and filepath not in suid_whitelist:
                    # Check if it's in a suspicious location
                    suspicious = False
                    if any(path in filepath for path in ['/tmp', '/var/tmp', '/dev/shm']):
                        suspicious = True
                        severity = 'CRITICAL'
                    else:
                        severity = 'MEDIUM'
                    
                    findings.append({
                        'type': 'UNAUTHORIZED_SUID',
                        'severity': severity,
                        'file': filepath,
                        'description': f"Unauthorized SUID file: {filepath}"
                    })
                    
                    if suspicious:
                        self.logger.log_finding(
                            "UNAUTHORIZED_SUID",
                            severity,
                            f"SUID file in suspicious location: {filepath}",
                            {'file': filepath}
                        )
        
        return findings
    
    def check_world_writable_files(self) -> List[Dict]:
        """
        Check for world-writable files in sensitive locations.
        
        Returns:
            List of findings with file details
        """
        findings = []
        
        # Check specific directories
        check_dirs = ['/etc', '/bin', '/sbin', '/usr/bin', '/usr/sbin', '/usr/local/bin']
        
        self.logger.info("Checking for world-writable files...")
        for directory in check_dirs:
            if os.path.exists(directory):
                returncode, stdout, _ = run_command(
                    f"find {directory} -type f -perm -002 2>/dev/null | head -10",
                    check=False
                )
                
                if returncode == 0 and stdout.strip():
                    for filepath in stdout.strip().split('\n'):
                        if filepath:
                            findings.append({
                                'type': 'WORLD_WRITABLE_FILE',
                                'severity': 'HIGH',
                                'file': filepath,
                                'description': f"World-writable file in sensitive location: {filepath}"
                            })
                            self.logger.log_finding(
                                "WORLD_WRITABLE_FILE",
                                "HIGH",
                                f"World-writable: {filepath}",
                                {'file': filepath, 'directory': directory}
                            )
        
        return findings
    
    def check_startup_scripts(self) -> List[Dict]:
        """
        Check startup scripts for suspicious content.
        
        Returns:
            List of findings with script details
        """
        findings = []
        
        # Check rc.local
        self.logger.info("Checking startup scripts...")
        rc_local_paths = ['/etc/rc.local', '/etc/rc.d/rc.local']
        
        for rc_path in rc_local_paths:
            if os.path.exists(rc_path):
                try:
                    with open(rc_path, 'r') as f:
                        content = f.read()
                    
                    # Check for suspicious patterns
                    suspicious_patterns = [
                        (r'nc\s+-l', 'netcat listener'),
                        (r'bash\s+-i', 'interactive shell'),
                        (r'/dev/tcp/', 'reverse shell attempt'),
                        (r'chmod\s+777', 'dangerous permissions'),
                        (r'wget.*&&.*bash', 'remote script execution'),
                        (r'curl.*\|\s*bash', 'remote script execution'),
                    ]
                    
                    for pattern, description in suspicious_patterns:
                        if re.search(pattern, content, re.IGNORECASE):
                            findings.append({
                                'type': 'SUSPICIOUS_STARTUP_SCRIPT',
                                'severity': 'CRITICAL',
                                'file': rc_path,
                                'pattern': description,
                                'description': f"Suspicious pattern in {rc_path}: {description}"
                            })
                            self.logger.log_finding(
                                "SUSPICIOUS_STARTUP_SCRIPT",
                                "CRITICAL",
                                f"Suspicious pattern in {rc_path}",
                                {'file': rc_path, 'pattern': description}
                            )
                except Exception as e:
                    self.logger.error(f"Error reading {rc_path}: {e}")
        
        # Check systemd services
        systemd_paths = ['/etc/systemd/system', '/lib/systemd/system']
        
        for systemd_dir in systemd_paths:
            if os.path.exists(systemd_dir):
                returncode, stdout, _ = run_command(
                    f"find {systemd_dir} -name '*.service' -type f 2>/dev/null",
                    check=False
                )
                
                if returncode == 0:
                    for service_file in stdout.strip().split('\n'):
                        if service_file and os.path.exists(service_file):
                            # Check for recently modified services
                            stat_info = os.stat(service_file)
                            import time
                            days_old = (time.time() - stat_info.st_mtime) / (24 * 3600)
                            
                            if days_old < 7:  # Modified in last week
                                findings.append({
                                    'type': 'RECENTLY_MODIFIED_SERVICE',
                                    'severity': 'MEDIUM',
                                    'file': service_file,
                                    'days_old': round(days_old, 1),
                                    'description': f"Recently modified service: {service_file}"
                                })
        
        return findings
    
    def check_prohibited_media(self) -> List[Dict]:
        """
        Check for prohibited media files (common in CyberPatriot).
        
        Returns:
            List of findings with file details
        """
        findings = []
        
        self.logger.info("Checking for prohibited media files...")
        
        # Media file extensions
        media_extensions = [
            '*.mp3', '*.mp4', '*.avi', '*.mkv', '*.mov', '*.wmv',
            '*.wav', '*.flac', '*.ogg', '*.m4a',
            '*.jpg', '*.jpeg', '*.png', '*.gif', '*.bmp'
        ]
        
        # Search in home directories
        home_dir = '/home'
        if os.path.exists(home_dir):
            for ext in media_extensions[:3]:  # Check a few types to avoid timeout
                returncode, stdout, _ = run_command(
                    f"find {home_dir} -type f -name '{ext}' 2>/dev/null | head -20",
                    check=False,
                    timeout=30
                )
                
                if returncode == 0 and stdout.strip():
                    for filepath in stdout.strip().split('\n'):
                        if filepath:
                            # Get file size
                            try:
                                size_mb = os.path.getsize(filepath) / (1024 * 1024)
                                findings.append({
                                    'type': 'MEDIA_FILE',
                                    'severity': 'LOW',
                                    'file': filepath,
                                    'size_mb': round(size_mb, 2),
                                    'description': f"Media file found: {filepath}"
                                })
                            except:
                                pass
        
        return findings
    
    def run_all_checks(self) -> Dict[str, List[Dict]]:
        """
        Run all security checks.
        
        Returns:
            Dictionary of check results
        """
        self.logger.info("Starting comprehensive security checks...")
        
        results = {}
        
        try:
            results['unauthorized_users'] = self.check_unauthorized_users()
        except Exception as e:
            self.logger.error(f"Error checking unauthorized users: {e}")
            results['unauthorized_users'] = []
        
        try:
            results['malware_indicators'] = self.check_malware_indicators()
        except Exception as e:
            self.logger.error(f"Error checking malware indicators: {e}")
            results['malware_indicators'] = []
        
        try:
            results['suspicious_services'] = self.check_suspicious_services()
        except Exception as e:
            self.logger.error(f"Error checking suspicious services: {e}")
            results['suspicious_services'] = []
        
        try:
            results['suid_files'] = self.check_suid_files()
        except Exception as e:
            self.logger.error(f"Error checking SUID files: {e}")
            results['suid_files'] = []
        
        try:
            results['world_writable'] = self.check_world_writable_files()
        except Exception as e:
            self.logger.error(f"Error checking world-writable files: {e}")
            results['world_writable'] = []
        
        try:
            results['startup_scripts'] = self.check_startup_scripts()
        except Exception as e:
            self.logger.error(f"Error checking startup scripts: {e}")
            results['startup_scripts'] = []
        
        try:
            results['prohibited_media'] = self.check_prohibited_media()
        except Exception as e:
            self.logger.error(f"Error checking prohibited media: {e}")
            results['prohibited_media'] = []
        
        self.logger.info("Security checks complete")
        return results


if __name__ == "__main__":
    from logger import get_logger
    
    logger = get_logger("cyberpatriot_checks")
    checker = CyberPatriotChecker(logger)
    
    print("Running CyberPatriot Security Checks...")
    print("=" * 80)
    
    results = checker.run_all_checks()
    
    print("\nResults Summary:")
    for check_name, findings in results.items():
        print(f"  {check_name}: {len(findings)} findings")
    
    logger.close()
