#!/usr/bin/env python3
"""
Century Scripts - Intelligent Priority Engine
AI-assisted decision making for CyberPatriot competition optimization
Analyzes system state and recommends optimal hardening sequence
"""

import os
import json
import subprocess
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Tuple, Optional
from dataclasses import dataclass, asdict
from enum import Enum


class ThreatLevel(Enum):
    """Threat severity levels"""
    CRITICAL = 100
    HIGH = 75
    MEDIUM = 50
    LOW = 25
    INFO = 10


class ModuleCategory(Enum):
    """Century module categories"""
    USER_SECURITY = "user_security"
    NETWORK_SECURITY = "network_security"
    SERVICE_HARDENING = "service_hardening"
    FILE_SECURITY = "file_security"
    AUTH_HARDENING = "auth_hardening"
    MALWARE_DETECTION = "malware_detection"
    SYSTEM_HARDENING = "system_hardening"
    AUDIT_LOGGING = "audit_logging"


@dataclass
class SecurityFinding:
    """Represents a security issue found on the system"""
    finding_id: str
    threat_level: int
    category: str
    description: str
    affected_resource: str
    recommended_module: str
    estimated_fix_time: int  # minutes
    estimated_points: int
    dependencies: List[str]
    cvss_score: Optional[float] = None


@dataclass
class ExecutionPlan:
    """Represents an optimized execution plan"""
    plan_id: str
    total_estimated_time: int
    total_estimated_points: int
    modules_sequence: List[Dict]
    rationale: str
    warnings: List[str]


class IntelligentPriorityEngine:
    """
    AI-assisted priority engine for CyberPatriot competition optimization.
    
    Analyzes system state, identifies threats, and recommends optimal
    hardening sequence based on:
    - Threat severity
    - Point value
    - Time constraints
    - Module dependencies
    - Competition patterns
    """
    
    # Module execution time estimates (minutes)
    MODULE_TIME_EST = {
        "fixing_apt": 3,
        "ufw": 5,
        "sshd_hardening": 6,
        "users": 8,
        "hidden_users": 5,
        "sudoers": 4,
        "passwords": 10,
        "password_policy": 4,
        "services": 7,
        "remove_hacking_tools": 5,
        "sysctl_hardening": 5,
        "pam_hardening": 6,
        "permissions": 8,
        "cron_hardening": 4,
        "clamav": 15,
        "rootkits_backdoors": 10,
        "auditd_hardening": 5,
        "filesystem_hardening": 6,
        "bootloader_hardening": 4,
        "access_control_hardening": 5,
    }
    
    # Module dependencies
    MODULE_DEPS = {
        "sshd_hardening": ["fixing_apt"],  # SSH hardening after APT fixed
        "services": ["fixing_apt"],
        "clamav": ["fixing_apt"],
        "auditd_hardening": ["fixing_apt"],
        "pam_hardening": ["password_policy"],
    }
    
    # Competition phase recommendations
    PHASE_STRATEGIES = {
        "assessment": {
            "time_range": (0, 5),
            "focus": ["quick_scan", "user_audit", "service_enum"],
            "goal": "Rapid threat identification"
        },
        "critical_fixes": {
            "time_range": (5, 20),
            "focus": ["user_security", "network_security", "service_hardening"],
            "goal": "Maximum points, minimum time"
        },
        "deep_hardening": {
            "time_range": (20, 40),
            "focus": ["auth_hardening", "file_security", "system_hardening"],
            "goal": "Comprehensive security"
        },
        "final_sweep": {
            "time_range": (40, 50),
            "focus": ["malware_detection", "audit_logging", "forensics"],
            "goal": "Catch remaining points"
        }
    }
    
    def __init__(self, data_dir: str = None):
        """Initialize priority engine"""
        if data_dir is None:
            century_root = Path(__file__).parent.parent
            self.data_dir = century_root / "intelligence"
        else:
            self.data_dir = Path(data_dir)
        
        self.data_dir.mkdir(parents=True, exist_ok=True)
        self.findings: List[SecurityFinding] = []
        self.system_profile = self._profile_system()
    
    def _profile_system(self) -> Dict:
        """Profile the current system state"""
        profile = {
            "timestamp": datetime.now().isoformat(),
            "os_info": self._get_os_info(),
            "user_count": self._count_users(),
            "service_count": self._count_services(),
            "network_status": self._check_network(),
            "package_status": self._check_packages(),
        }
        return profile
    
    def _get_os_info(self) -> str:
        """Get OS information"""
        try:
            with open("/etc/os-release", "r") as f:
                for line in f:
                    if line.startswith("PRETTY_NAME"):
                        return line.split("=")[1].strip().strip('"')
        except Exception:
            pass
        return "Unknown"
    
    def _count_users(self) -> int:
        """Count regular user accounts"""
        try:
            result = subprocess.run(
                ["awk", "-F:", "$3 >= 1000 {print $1}", "/etc/passwd"],
                capture_output=True,
                text=True
            )
            return len(result.stdout.strip().split('\n')) if result.stdout.strip() else 0
        except Exception:
            return 0
    
    def _count_services(self) -> int:
        """Count active services"""
        try:
            result = subprocess.run(
                ["systemctl", "list-units", "--type=service", "--state=running", "--no-pager"],
                capture_output=True,
                text=True
            )
            return len([l for l in result.stdout.split('\n') if '.service' in l])
        except Exception:
            return 0
    
    def _check_network(self) -> Dict:
        """Check network configuration"""
        status = {
            "firewall_active": False,
            "ssh_running": False,
            "listening_ports": 0
        }
        
        try:
            # Check UFW
            result = subprocess.run(
                ["ufw", "status"],
                capture_output=True,
                text=True
            )
            status["firewall_active"] = "Status: active" in result.stdout
        except Exception:
            pass
        
        try:
            # Check SSH
            result = subprocess.run(
                ["systemctl", "is-active", "ssh"],
                capture_output=True,
                text=True
            )
            status["ssh_running"] = result.stdout.strip() == "active"
        except Exception:
            pass
        
        try:
            # Count listening ports
            result = subprocess.run(
                ["ss", "-tuln"],
                capture_output=True,
                text=True
            )
            status["listening_ports"] = len([l for l in result.stdout.split('\n') if 'LISTEN' in l])
        except Exception:
            pass
        
        return status
    
    def _check_packages(self) -> Dict:
        """Check package update status"""
        status = {
            "upgradable": 0,
            "security_updates": 0
        }
        
        try:
            result = subprocess.run(
                ["apt", "list", "--upgradable"],
                capture_output=True,
                text=True
            )
            upgradable = [l for l in result.stdout.split('\n') if 'upgradable' in l]
            status["upgradable"] = len(upgradable)
            status["security_updates"] = len([l for l in upgradable if 'security' in l.lower()])
        except Exception:
            pass
        
        return status
    
    def analyze_system(self) -> List[SecurityFinding]:
        """
        Analyze system and identify security findings.
        
        Returns:
            List of SecurityFinding objects
        """
        findings = []
        finding_count = 0
        
        # User security analysis
        user_findings = self._analyze_users()
        findings.extend(user_findings)
        
        # Network security analysis
        network_findings = self._analyze_network()
        findings.extend(network_findings)
        
        # Service analysis
        service_findings = self._analyze_services()
        findings.extend(service_findings)
        
        # Package analysis
        package_findings = self._analyze_packages()
        findings.extend(package_findings)
        
        self.findings = findings
        return findings
    
    def _analyze_users(self) -> List[SecurityFinding]:
        """Analyze user security"""
        findings = []
        
        # Check for users with UID 0
        try:
            result = subprocess.run(
                ["awk", "-F:", "$3 == 0 && $1 != \"root\" {print $1}", "/etc/passwd"],
                capture_output=True,
                text=True
            )
            if result.stdout.strip():
                users = result.stdout.strip().split('\n')
                for user in users:
                    findings.append(SecurityFinding(
                        finding_id=f"user_uid0_{user}",
                        threat_level=ThreatLevel.CRITICAL.value,
                        category=ModuleCategory.USER_SECURITY.value,
                        description=f"Unauthorized UID 0 user: {user}",
                        affected_resource=user,
                        recommended_module="hidden_users",
                        estimated_fix_time=2,
                        estimated_points=10,
                        dependencies=[]
                    ))
        except Exception:
            pass
        
        # Check for users without passwords
        try:
            result = subprocess.run(
                ["awk", "-F:", "$2 == \"\" {print $1}", "/etc/shadow"],
                capture_output=True,
                text=True
            )
            if result.stdout.strip():
                users = result.stdout.strip().split('\n')
                for user in users:
                    findings.append(SecurityFinding(
                        finding_id=f"user_nopass_{user}",
                        threat_level=ThreatLevel.HIGH.value,
                        category=ModuleCategory.USER_SECURITY.value,
                        description=f"User without password: {user}",
                        affected_resource=user,
                        recommended_module="passwords",
                        estimated_fix_time=1,
                        estimated_points=5,
                        dependencies=[]
                    ))
        except Exception:
            pass
        
        return findings
    
    def _analyze_network(self) -> List[SecurityFinding]:
        """Analyze network security"""
        findings = []
        
        # Check if firewall is active
        if not self.system_profile["network_status"]["firewall_active"]:
            findings.append(SecurityFinding(
                finding_id="network_no_firewall",
                threat_level=ThreatLevel.CRITICAL.value,
                category=ModuleCategory.NETWORK_SECURITY.value,
                description="Firewall not active",
                affected_resource="ufw",
                recommended_module="ufw",
                estimated_fix_time=5,
                estimated_points=10,
                dependencies=[]
            ))
        
        # Check SSH security
        if self.system_profile["network_status"]["ssh_running"]:
            # Check PermitRootLogin
            try:
                with open("/etc/ssh/sshd_config", "r") as f:
                    if any("PermitRootLogin yes" in line for line in f):
                        findings.append(SecurityFinding(
                            finding_id="ssh_root_login",
                            threat_level=ThreatLevel.HIGH.value,
                            category=ModuleCategory.NETWORK_SECURITY.value,
                            description="SSH root login enabled",
                            affected_resource="/etc/ssh/sshd_config",
                            recommended_module="sshd_hardening",
                            estimated_fix_time=6,
                            estimated_points=8,
                            dependencies=[]
                        ))
            except Exception:
                pass
        
        return findings
    
    def _analyze_services(self) -> List[SecurityFinding]:
        """Analyze service security"""
        findings = []
        
        # Check for insecure services
        insecure_services = ["telnet", "rsh", "rlogin", "ftp", "tftp"]
        
        for service in insecure_services:
            try:
                result = subprocess.run(
                    ["systemctl", "is-active", service],
                    capture_output=True,
                    text=True
                )
                if result.stdout.strip() == "active":
                    findings.append(SecurityFinding(
                        finding_id=f"service_insecure_{service}",
                        threat_level=ThreatLevel.CRITICAL.value,
                        category=ModuleCategory.SERVICE_HARDENING.value,
                        description=f"Insecure service running: {service}",
                        affected_resource=service,
                        recommended_module="services",
                        estimated_fix_time=1,
                        estimated_points=5,
                        dependencies=[]
                    ))
            except Exception:
                pass
        
        return findings
    
    def _analyze_packages(self) -> List[SecurityFinding]:
        """Analyze package security"""
        findings = []
        
        package_status = self.system_profile["package_status"]
        
        if package_status["security_updates"] > 10:
            findings.append(SecurityFinding(
                finding_id="packages_security_updates",
                threat_level=ThreatLevel.HIGH.value,
                category=ModuleCategory.SYSTEM_HARDENING.value,
                description=f"{package_status['security_updates']} security updates available",
                affected_resource="apt",
                recommended_module="fixing_apt",
                estimated_fix_time=3,
                estimated_points=5,
                dependencies=[]
            ))
        
        return findings
    
    def generate_execution_plan(self, time_available: int = 50,
                               focus_categories: List[str] = None) -> ExecutionPlan:
        """
        Generate optimal execution plan based on findings and constraints.
        
        Args:
            time_available: Minutes available for hardening
            focus_categories: Optional list of categories to focus on
            
        Returns:
            ExecutionPlan object
        """
        if not self.findings:
            self.analyze_system()
        
        # Sort findings by priority score
        def priority_score(finding):
            # Score = (threat_level * 0.6) + (estimated_points * 0.4) - (estimated_fix_time * 0.1)
            return (finding.threat_level * 0.6) + (finding.estimated_points * 0.4) - (finding.estimated_fix_time * 0.1)
        
        sorted_findings = sorted(self.findings, key=priority_score, reverse=True)
        
        # Filter by focus categories if specified
        if focus_categories:
            sorted_findings = [f for f in sorted_findings if f.category in focus_categories]
        
        # Build module sequence
        modules_to_run = []
        modules_seen = set()
        time_used = 0
        points_estimated = 0
        
        for finding in sorted_findings:
            module = finding.recommended_module
            
            if module in modules_seen:
                continue
            
            # Check if we have time
            module_time = self.MODULE_TIME_EST.get(module, 5)
            if time_used + module_time > time_available:
                break
            
            # Check dependencies
            deps = self.MODULE_DEPS.get(module, [])
            deps_met = all(dep in modules_seen for dep in deps)
            
            if not deps_met:
                # Add dependencies first
                for dep in deps:
                    if dep not in modules_seen:
                        dep_time = self.MODULE_TIME_EST.get(dep, 5)
                        if time_used + dep_time <= time_available:
                            modules_to_run.append({
                                "module": dep,
                                "reason": f"Dependency for {module}",
                                "estimated_time": dep_time,
                                "estimated_points": 0
                            })
                            modules_seen.add(dep)
                            time_used += dep_time
            
            # Add the module
            modules_to_run.append({
                "module": module,
                "reason": finding.description,
                "threat_level": finding.threat_level,
                "estimated_time": module_time,
                "estimated_points": finding.estimated_points
            })
            modules_seen.add(module)
            time_used += module_time
            points_estimated += finding.estimated_points
        
        # Generate rationale
        rationale = f"Plan optimized for {time_available} minutes. " \
                   f"Addresses {len(sorted_findings)} findings with focus on high-value targets."
        
        # Generate warnings
        warnings = []
        if time_used > time_available * 0.9:
            warnings.append("⚠️  Time is very tight - prioritize ruthlessly")
        if len(modules_to_run) > 10:
            warnings.append("⚠️  Many modules to run - consider running critical items only")
        
        plan = ExecutionPlan(
            plan_id=f"plan_{datetime.now().strftime('%Y%m%d_%H%M%S')}",
            total_estimated_time=time_used,
            total_estimated_points=points_estimated,
            modules_sequence=modules_to_run,
            rationale=rationale,
            warnings=warnings
        )
        
        return plan
    
    def generate_report(self) -> str:
        """Generate intelligent priority report"""
        report = [
            "=" * 70,
            "CENTURY INTELLIGENT PRIORITY ANALYSIS",
            "=" * 70,
            "",
            "System Profile:",
            f"  OS: {self.system_profile['os_info']}",
            f"  Users: {self.system_profile['user_count']}",
            f"  Services: {self.system_profile['service_count']}",
            f"  Firewall: {'Active' if self.system_profile['network_status']['firewall_active'] else 'INACTIVE'}",
            f"  Updates Pending: {self.system_profile['package_status']['upgradable']}",
            "",
            f"Security Findings: {len(self.findings)}",
            "-" * 70
        ]
        
        # Group by threat level
        by_threat = {}
        for finding in self.findings:
            level = finding.threat_level
            if level not in by_threat:
                by_threat[level] = []
            by_threat[level].append(finding)
        
        for level in sorted(by_threat.keys(), reverse=True):
            findings = by_threat[level]
            level_name = "CRITICAL" if level >= 100 else "HIGH" if level >= 75 else "MEDIUM" if level >= 50 else "LOW"
            report.append(f"\n{level_name} ({len(findings)} findings):")
            for finding in findings[:5]:  # Top 5 per level
                report.append(f"  • {finding.description}")
                report.append(f"    → Run: {finding.recommended_module} (~{finding.estimated_fix_time}min, ~{finding.estimated_points}pts)")
        
        report.extend([
            "",
            "=" * 70
        ])
        
        return "\n".join(report)


def get_priority_engine(data_dir: str = None) -> IntelligentPriorityEngine:
    """Get singleton priority engine instance"""
    return IntelligentPriorityEngine(data_dir)


if __name__ == "__main__":
    # Demo usage
    engine = IntelligentPriorityEngine()
    
    print("Analyzing system...")
    findings = engine.analyze_system()
    
    print(f"\nFound {len(findings)} security issues")
    print(engine.generate_report())
    
    print("\n\nGenerating execution plan for 30 minutes...")
    plan = engine.generate_execution_plan(time_available=30)
    
    print(f"\nEstimated Time: {plan.total_estimated_time} minutes")
    print(f"Estimated Points: {plan.total_estimated_points}")
    print(f"\nRecommended Sequence:")
    for i, module_info in enumerate(plan.modules_sequence, 1):
        print(f"{i}. {module_info['module']} - {module_info['reason']} "
              f"({module_info['estimated_time']}min, {module_info.get('estimated_points', 0)}pts)")
    
    if plan.warnings:
        print("\nWarnings:")
        for warning in plan.warnings:
            print(f"  {warning}")
