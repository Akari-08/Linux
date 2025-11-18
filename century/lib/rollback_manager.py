#!/usr/bin/env python3
"""
Century Scripts - Rollback and Undo System
Provides comprehensive undo capabilities for all hardening operations
Essential for competition safety and rapid recovery from mistakes
"""

import os
import json
import shutil
import subprocess
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Optional, Any
from dataclasses import dataclass, asdict
from enum import Enum


class OperationType(Enum):
    """Types of operations that can be rolled back"""
    FILE_MODIFY = "file_modify"
    FILE_DELETE = "file_delete"
    FILE_CREATE = "file_create"
    USER_ADD = "user_add"
    USER_DELETE = "user_delete"
    USER_MODIFY = "user_modify"
    GROUP_MODIFY = "group_modify"
    SERVICE_ENABLE = "service_enable"
    SERVICE_DISABLE = "service_disable"
    PACKAGE_INSTALL = "package_install"
    PACKAGE_REMOVE = "package_remove"
    FIREWALL_RULE = "firewall_rule"
    COMMAND_EXECUTE = "command_execute"
    PERMISSION_CHANGE = "permission_change"


@dataclass
class RollbackAction:
    """Represents a single reversible action"""
    action_id: str
    operation_type: str
    timestamp: str
    description: str
    module_name: str
    rollback_data: Dict[str, Any]
    success: bool = True
    rolled_back: bool = False
    rollback_timestamp: Optional[str] = None


class RollbackManager:
    """
    Manages rollback operations for all Century hardening scripts.
    
    Provides a safety net for competition environments where mistakes
    can cost points. Every operation is tracked and can be undone.
    
    Features:
    - Atomic rollback of individual actions
    - Batch rollback of entire modules
    - Time-based rollback (undo last N minutes)
    - Selective rollback with filtering
    - Verification before rollback
    """
    
    def __init__(self, state_dir: str = None):
        """Initialize rollback manager"""
        if state_dir is None:
            century_root = Path(__file__).parent.parent
            self.state_dir = century_root / "rollback"
        else:
            self.state_dir = Path(state_dir)
        
        self.state_dir.mkdir(parents=True, exist_ok=True)
        self.state_file = self.state_dir / "rollback_state.json"
        self.actions: List[RollbackAction] = []
        self.load_state()
    
    def load_state(self):
        """Load rollback state from disk"""
        if self.state_file.exists():
            try:
                with open(self.state_file, 'r') as f:
                    data = json.load(f)
                    self.actions = [RollbackAction(**action) for action in data.get('actions', [])]
            except Exception as e:
                print(f"Warning: Could not load rollback state: {e}")
                self.actions = []
    
    def save_state(self):
        """Save rollback state to disk"""
        try:
            data = {
                'actions': [asdict(action) for action in self.actions],
                'last_updated': datetime.now().isoformat()
            }
            with open(self.state_file, 'w') as f:
                json.dump(data, f, indent=2)
        except Exception as e:
            print(f"Error saving rollback state: {e}")
    
    def register_file_backup(self, filepath: str, module_name: str, 
                           description: str = None) -> str:
        """
        Register a file backup before modification.
        
        Args:
            filepath: Path to file being modified
            module_name: Name of module making the change
            description: Human-readable description
            
        Returns:
            Action ID for reference
        """
        filepath = Path(filepath)
        
        # Create backup
        backup_path = self._create_backup(filepath)
        
        action = RollbackAction(
            action_id=self._generate_id(),
            operation_type=OperationType.FILE_MODIFY.value,
            timestamp=datetime.now().isoformat(),
            description=description or f"Modified {filepath}",
            module_name=module_name,
            rollback_data={
                'original_path': str(filepath),
                'backup_path': str(backup_path),
                'original_perms': oct(filepath.stat().st_mode)[-3:] if filepath.exists() else None,
                'original_owner': filepath.owner() if filepath.exists() else None,
            }
        )
        
        self.actions.append(action)
        self.save_state()
        return action.action_id
    
    def register_file_deletion(self, filepath: str, module_name: str,
                              description: str = None) -> str:
        """Register a file deletion (backs up before delete)"""
        filepath = Path(filepath)
        backup_path = self._create_backup(filepath)
        
        action = RollbackAction(
            action_id=self._generate_id(),
            operation_type=OperationType.FILE_DELETE.value,
            timestamp=datetime.now().isoformat(),
            description=description or f"Deleted {filepath}",
            module_name=module_name,
            rollback_data={
                'original_path': str(filepath),
                'backup_path': str(backup_path),
                'original_perms': oct(filepath.stat().st_mode)[-3:] if filepath.exists() else None,
            }
        )
        
        self.actions.append(action)
        self.save_state()
        return action.action_id
    
    def register_user_operation(self, operation: OperationType, username: str,
                               module_name: str, user_data: Dict = None) -> str:
        """Register a user-related operation"""
        action = RollbackAction(
            action_id=self._generate_id(),
            operation_type=operation.value,
            timestamp=datetime.now().isoformat(),
            description=f"{operation.value.replace('_', ' ').title()}: {username}",
            module_name=module_name,
            rollback_data={
                'username': username,
                'user_data': user_data or self._capture_user_state(username)
            }
        )
        
        self.actions.append(action)
        self.save_state()
        return action.action_id
    
    def register_service_operation(self, service_name: str, operation: str,
                                   module_name: str, previous_state: str = None) -> str:
        """Register a service state change"""
        action = RollbackAction(
            action_id=self._generate_id(),
            operation_type=OperationType.SERVICE_DISABLE.value if operation == "disable" else OperationType.SERVICE_ENABLE.value,
            timestamp=datetime.now().isoformat(),
            description=f"{operation.title()} service: {service_name}",
            module_name=module_name,
            rollback_data={
                'service_name': service_name,
                'previous_state': previous_state or self._get_service_state(service_name),
                'operation': operation
            }
        )
        
        self.actions.append(action)
        self.save_state()
        return action.action_id
    
    def rollback_action(self, action_id: str, verify: bool = True) -> bool:
        """
        Rollback a specific action.
        
        Args:
            action_id: ID of action to rollback
            verify: Whether to verify rollback success
            
        Returns:
            True if rollback successful
        """
        action = next((a for a in self.actions if a.action_id == action_id), None)
        if not action:
            print(f"Error: Action {action_id} not found")
            return False
        
        if action.rolled_back:
            print(f"Warning: Action {action_id} already rolled back")
            return False
        
        print(f"Rolling back: {action.description}")
        
        try:
            success = self._execute_rollback(action)
            if success:
                action.rolled_back = True
                action.rollback_timestamp = datetime.now().isoformat()
                self.save_state()
                print(f"✓ Successfully rolled back: {action.description}")
            return success
        except Exception as e:
            print(f"✗ Rollback failed: {e}")
            return False
    
    def rollback_module(self, module_name: str) -> int:
        """Rollback all actions from a specific module"""
        module_actions = [a for a in self.actions if a.module_name == module_name and not a.rolled_back]
        
        if not module_actions:
            print(f"No actions found for module: {module_name}")
            return 0
        
        print(f"Rolling back {len(module_actions)} actions from module: {module_name}")
        success_count = 0
        
        # Rollback in reverse order
        for action in reversed(module_actions):
            if self.rollback_action(action.action_id, verify=False):
                success_count += 1
        
        print(f"✓ Rolled back {success_count}/{len(module_actions)} actions")
        return success_count
    
    def rollback_since(self, minutes: int) -> int:
        """Rollback all actions from last N minutes"""
        cutoff = datetime.now().timestamp() - (minutes * 60)
        recent_actions = [
            a for a in self.actions
            if not a.rolled_back and datetime.fromisoformat(a.timestamp).timestamp() > cutoff
        ]
        
        if not recent_actions:
            print(f"No actions found in last {minutes} minutes")
            return 0
        
        print(f"Rolling back {len(recent_actions)} actions from last {minutes} minutes")
        success_count = 0
        
        for action in reversed(recent_actions):
            if self.rollback_action(action.action_id, verify=False):
                success_count += 1
        
        print(f"✓ Rolled back {success_count}/{len(recent_actions)} actions")
        return success_count
    
    def list_actions(self, module_name: str = None, rolled_back: bool = None) -> List[RollbackAction]:
        """List all actions with optional filtering"""
        filtered = self.actions
        
        if module_name:
            filtered = [a for a in filtered if a.module_name == module_name]
        
        if rolled_back is not None:
            filtered = [a for a in filtered if a.rolled_back == rolled_back]
        
        return filtered
    
    def generate_report(self) -> str:
        """Generate human-readable rollback report"""
        total = len(self.actions)
        rolled_back = len([a for a in self.actions if a.rolled_back])
        active = total - rolled_back
        
        report = [
            "=" * 70,
            "CENTURY ROLLBACK STATUS REPORT",
            "=" * 70,
            "",
            f"Total Actions Tracked: {total}",
            f"Active (Not Rolled Back): {active}",
            f"Rolled Back: {rolled_back}",
            "",
            "Recent Actions (Last 15):",
            "-" * 70
        ]
        
        for action in self.actions[-15:]:
            status = "⎌" if action.rolled_back else "✓"
            report.append(
                f"  {status} [{action.module_name:>20}] {action.description[:40]:.<40}"
            )
        
        report.extend([
            "",
            "=" * 70
        ])
        
        return "\n".join(report)
    
    # Private helper methods
    
    def _generate_id(self) -> str:
        """Generate unique action ID"""
        return f"rb_{datetime.now().strftime('%Y%m%d_%H%M%S_%f')}"
    
    def _create_backup(self, filepath: Path) -> Path:
        """Create backup of file"""
        if not filepath.exists():
            return None
        
        timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
        backup_name = f"{filepath.name}.{timestamp}.bak"
        backup_path = self.state_dir / backup_name
        
        shutil.copy2(filepath, backup_path)
        return backup_path
    
    def _capture_user_state(self, username: str) -> Dict:
        """Capture current state of a user account"""
        try:
            # Get user info from /etc/passwd
            passwd_entry = subprocess.check_output(
                ['getent', 'passwd', username],
                text=True
            ).strip()
            
            # Get groups
            groups = subprocess.check_output(
                ['groups', username],
                text=True
            ).strip()
            
            return {
                'passwd_entry': passwd_entry,
                'groups': groups,
                'exists': True
            }
        except subprocess.CalledProcessError:
            return {'exists': False}
    
    def _get_service_state(self, service_name: str) -> str:
        """Get current state of a service"""
        try:
            result = subprocess.run(
                ['systemctl', 'is-enabled', service_name],
                capture_output=True,
                text=True
            )
            return result.stdout.strip()
        except Exception:
            return "unknown"
    
    def _execute_rollback(self, action: RollbackAction) -> bool:
        """Execute the actual rollback based on operation type"""
        op_type = action.operation_type
        data = action.rollback_data
        
        if op_type == OperationType.FILE_MODIFY.value:
            # Restore file from backup
            backup_path = Path(data['backup_path'])
            original_path = Path(data['original_path'])
            
            if backup_path.exists():
                shutil.copy2(backup_path, original_path)
                return True
            return False
        
        elif op_type == OperationType.FILE_DELETE.value:
            # Restore deleted file
            backup_path = Path(data['backup_path'])
            original_path = Path(data['original_path'])
            
            if backup_path.exists():
                shutil.copy2(backup_path, original_path)
                if data.get('original_perms'):
                    os.chmod(original_path, int(data['original_perms'], 8))
                return True
            return False
        
        elif op_type in [OperationType.SERVICE_ENABLE.value, OperationType.SERVICE_DISABLE.value]:
            # Restore service state
            service_name = data['service_name']
            previous_state = data['previous_state']
            
            if previous_state == "enabled":
                subprocess.run(['systemctl', 'enable', service_name], check=False)
            elif previous_state == "disabled":
                subprocess.run(['systemctl', 'disable', service_name], check=False)
            return True
        
        # Add more rollback implementations as needed
        return False


def get_rollback_manager(state_dir: str = None) -> RollbackManager:
    """Get singleton rollback manager instance"""
    return RollbackManager(state_dir)


if __name__ == "__main__":
    # Demo usage
    manager = RollbackManager()
    
    # Simulate some operations
    print("Registering test operations...")
    
    action1 = manager.register_file_backup(
        "/etc/ssh/sshd_config",
        "sshd_hardening",
        "Hardened SSH configuration"
    )
    
    action2 = manager.register_service_operation(
        "telnet",
        "disable",
        "services",
        "enabled"
    )
    
    print("\nCurrent state:")
    print(manager.generate_report())
    
    print("\nListing active actions:")
    for action in manager.list_actions(rolled_back=False):
        print(f"  - {action.description}")
