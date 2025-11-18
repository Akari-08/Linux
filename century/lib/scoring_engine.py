#!/usr/bin/env python3
"""
Century Scripts - Competitive Scoring Engine
Tracks potential CyberPatriot points for each security action
Maps hardening actions to estimated scoring impact
"""

import json
import os
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Optional, Tuple
from dataclasses import dataclass, asdict
from enum import Enum


class ActionCategory(Enum):
    """Categories of security actions for scoring"""
    USER_SECURITY = "user_security"
    SERVICE_HARDENING = "service_hardening"
    NETWORK_SECURITY = "network_security"
    FILE_PERMISSIONS = "file_permissions"
    AUTH_HARDENING = "auth_hardening"
    MALWARE_REMOVAL = "malware_removal"
    FORENSICS = "forensics"
    POLICY_ENFORCEMENT = "policy_enforcement"
    VULNERABILITY_FIX = "vulnerability_fix"


@dataclass
class ScoringAction:
    """Represents a single scoring action"""
    action_id: str
    category: str
    description: str
    estimated_points: int
    priority: str  # CRITICAL, HIGH, MEDIUM, LOW
    completed: bool = False
    timestamp: Optional[str] = None
    details: Optional[Dict] = None


class CompetitiveScoringEngine:
    """
    Tracks potential CyberPatriot competition points.
    
    Provides intelligent scoring estimates based on typical CyberPatriot
    rubrics and competitive patterns. Helps teams prioritize actions
    for maximum point gain in limited time.
    """
    
    # Scoring rubric based on CyberPatriot patterns
    SCORING_RUBRIC = {
        # User Security (typically 30-40 points total)
        "remove_unauthorized_user": (5, "CRITICAL"),
        "remove_unauthorized_admin": (8, "CRITICAL"),
        "remove_hidden_root": (10, "CRITICAL"),
        "fix_weak_password": (3, "HIGH"),
        "enable_password_policy": (5, "HIGH"),
        "remove_guest_account": (4, "MEDIUM"),
        "secure_sudo_nopasswd": (6, "HIGH"),
        
        # Service Hardening (typically 20-30 points)
        "disable_telnet": (5, "CRITICAL"),
        "disable_ftp": (5, "CRITICAL"),
        "disable_rsh": (5, "CRITICAL"),
        "harden_ssh": (8, "CRITICAL"),
        "disable_unnecessary_service": (3, "HIGH"),
        "remove_hacking_tool": (4, "HIGH"),
        
        # Network Security (typically 15-20 points)
        "enable_firewall": (10, "CRITICAL"),
        "block_insecure_port": (2, "HIGH"),
        "kernel_hardening": (5, "HIGH"),
        "disable_ipv6_if_unused": (3, "MEDIUM"),
        
        # File Security (typically 10-15 points)
        "fix_world_writable": (3, "HIGH"),
        "fix_suid_vulnerability": (5, "HIGH"),
        "secure_critical_file": (2, "MEDIUM"),
        "remove_unauthorized_media": (2, "MEDIUM"),
        
        # Authentication (typically 10-15 points)
        "pam_hardening": (8, "HIGH"),
        "password_aging": (4, "MEDIUM"),
        "account_lockout": (3, "MEDIUM"),
        
        # Malware/Forensics (typically 10-20 points)
        "remove_malware": (8, "CRITICAL"),
        "remove_backdoor": (10, "CRITICAL"),
        "remove_rootkit": (10, "CRITICAL"),
        "find_suspicious_process": (5, "HIGH"),
        
        # Policy Enforcement (typically 10-15 points)
        "update_policy": (5, "MEDIUM"),
        "audit_logging": (6, "MEDIUM"),
        "cron_hardening": (4, "MEDIUM"),
        
        # Penalties (negative points)
        "required_service_disabled": (-10, "CRITICAL"),
        "legitimate_user_removed": (-8, "CRITICAL"),
        "system_broken": (-20, "CRITICAL"),
    }
    
    def __init__(self, score_file: str = None):
        """Initialize scoring engine"""
        if score_file is None:
            century_root = Path(__file__).parent.parent
            self.score_file = century_root / "scoring" / "score_tracking.json"
        else:
            self.score_file = Path(score_file)
        
        self.score_file.parent.mkdir(parents=True, exist_ok=True)
        self.actions: List[ScoringAction] = []
        self.load_state()
    
    def load_state(self):
        """Load previous scoring state"""
        if self.score_file.exists():
            try:
                with open(self.score_file, 'r') as f:
                    data = json.load(f)
                    self.actions = [ScoringAction(**action) for action in data.get('actions', [])]
            except Exception as e:
                print(f"Warning: Could not load scoring state: {e}")
                self.actions = []
    
    def save_state(self):
        """Save current scoring state"""
        try:
            data = {
                'actions': [asdict(action) for action in self.actions],
                'last_updated': datetime.now().isoformat()
            }
            with open(self.score_file, 'w') as f:
                json.dump(data, f, indent=2)
        except Exception as e:
            print(f"Warning: Could not save scoring state: {e}")
    
    def register_action(self, action_type: str, description: str, 
                       category: ActionCategory, details: Dict = None) -> ScoringAction:
        """
        Register a security action that was performed.
        
        Args:
            action_type: Type of action from SCORING_RUBRIC
            description: Human-readable description
            category: ActionCategory enum
            details: Optional additional details
            
        Returns:
            ScoringAction object
        """
        points, priority = self.SCORING_RUBRIC.get(action_type, (0, "LOW"))
        
        action = ScoringAction(
            action_id=f"{category.value}_{len(self.actions)}_{datetime.now().strftime('%H%M%S')}",
            category=category.value,
            description=description,
            estimated_points=points,
            priority=priority,
            completed=True,
            timestamp=datetime.now().isoformat(),
            details=details or {}
        )
        
        self.actions.append(action)
        self.save_state()
        return action
    
    def get_potential_score(self) -> int:
        """Calculate total potential score from completed actions"""
        return sum(action.estimated_points for action in self.actions if action.completed)
    
    def get_score_by_category(self) -> Dict[str, int]:
        """Get score breakdown by category"""
        scores = {}
        for action in self.actions:
            if action.completed:
                scores[action.category] = scores.get(action.category, 0) + action.estimated_points
        return scores
    
    def get_priority_actions(self, min_priority: str = "MEDIUM") -> List[ScoringAction]:
        """Get high-priority uncompleted actions"""
        priority_order = {"CRITICAL": 3, "HIGH": 2, "MEDIUM": 1, "LOW": 0}
        min_value = priority_order.get(min_priority, 0)
        
        return [
            action for action in self.actions
            if not action.completed and priority_order.get(action.priority, 0) >= min_value
        ]
    
    def generate_report(self) -> str:
        """Generate human-readable scoring report"""
        total = self.get_potential_score()
        by_category = self.get_score_by_category()
        
        report = [
            "=" * 70,
            "CENTURY COMPETITIVE SCORING REPORT",
            "=" * 70,
            "",
            f"Total Estimated Points: {total}",
            "",
            "Score Breakdown by Category:",
            "-" * 70
        ]
        
        for category, points in sorted(by_category.items(), key=lambda x: -x[1]):
            report.append(f"  {category.replace('_', ' ').title():.<40} {points:>3} pts")
        
        report.extend([
            "",
            "Recent Actions (Last 10):",
            "-" * 70
        ])
        
        for action in self.actions[-10:]:
            status = "✓" if action.completed else "⏳"
            report.append(
                f"  {status} [{action.priority:>8}] {action.description[:50]:.<50} "
                f"{action.estimated_points:>3} pts"
            )
        
        report.extend([
            "",
            "=" * 70
        ])
        
        return "\n".join(report)
    
    def get_recommendations(self, time_remaining: int = 30) -> List[Tuple[str, str, int]]:
        """
        Get prioritized recommendations based on time remaining.
        
        Args:
            time_remaining: Minutes remaining in competition
            
        Returns:
            List of (priority, description, points) tuples
        """
        recommendations = []
        
        if time_remaining > 40:
            # Full hardening workflow
            focus = ["CRITICAL", "HIGH", "MEDIUM"]
        elif time_remaining > 20:
            # Focus on high-value items
            focus = ["CRITICAL", "HIGH"]
        else:
            # Last-minute critical items only
            focus = ["CRITICAL"]
        
        for action in self.actions:
            if not action.completed and action.priority in focus:
                recommendations.append((
                    action.priority,
                    action.description,
                    action.estimated_points
                ))
        
        # Sort by priority then points
        priority_order = {"CRITICAL": 3, "HIGH": 2, "MEDIUM": 1, "LOW": 0}
        recommendations.sort(key=lambda x: (-priority_order[x[0]], -x[2]))
        
        return recommendations[:20]  # Top 20 recommendations


def get_scoring_engine(score_file: str = None) -> CompetitiveScoringEngine:
    """Get singleton scoring engine instance"""
    return CompetitiveScoringEngine(score_file)


if __name__ == "__main__":
    # Demo usage
    engine = CompetitiveScoringEngine()
    
    # Simulate some actions
    engine.register_action(
        "remove_unauthorized_admin",
        "Removed user 'hacker' from sudo group",
        ActionCategory.USER_SECURITY,
        {"username": "hacker", "uid": 1001}
    )
    
    engine.register_action(
        "disable_telnet",
        "Disabled telnet service",
        ActionCategory.SERVICE_HARDENING,
        {"service": "telnet"}
    )
    
    engine.register_action(
        "enable_firewall",
        "Enabled and configured UFW firewall",
        ActionCategory.NETWORK_SECURITY,
        {"rules": 15}
    )
    
    print(engine.generate_report())
    print("\n\nRecommendations for 20 minutes remaining:")
    for priority, desc, pts in engine.get_recommendations(20):
        print(f"  [{priority}] {desc} ({pts} pts)")
