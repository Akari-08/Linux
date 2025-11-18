#!/usr/bin/env python3
"""
Century Scripts - Comprehensive Logging Framework
Provides structured logging with timestamps, severity levels, and action tracking
Designed for CyberPatriot competition hardening operations
"""

import os
import sys
import json
from datetime import datetime
from pathlib import Path
from enum import Enum
from typing import Optional, Dict, Any, List


class LogLevel(Enum):
    """Enumeration of log severity levels"""
    DEBUG = "DEBUG"
    INFO = "INFO"
    WARNING = "WARNING"
    ERROR = "ERROR"
    CRITICAL = "CRITICAL"
    SUCCESS = "SUCCESS"


class ActionType(Enum):
    """Enumeration of action types for tracking"""
    FILE_MODIFIED = "FILE_MODIFIED"
    USER_REMOVED = "USER_REMOVED"
    USER_ADDED = "USER_ADDED"
    SERVICE_DISABLED = "SERVICE_DISABLED"
    SERVICE_ENABLED = "SERVICE_ENABLED"
    PACKAGE_INSTALLED = "PACKAGE_INSTALLED"
    PACKAGE_REMOVED = "PACKAGE_REMOVED"
    PERMISSION_CHANGED = "PERMISSION_CHANGED"
    CONFIG_CHANGED = "CONFIG_CHANGED"
    FIREWALL_RULE_ADDED = "FIREWALL_RULE_ADDED"
    VULNERABILITY_FOUND = "VULNERABILITY_FOUND"
    MALWARE_DETECTED = "MALWARE_DETECTED"
    BACKDOOR_DETECTED = "BACKDOOR_DETECTED"
    COMMAND_EXECUTED = "COMMAND_EXECUTED"
    ERROR_OCCURRED = "ERROR_OCCURRED"


class CenturyLogger:
    """
    Comprehensive logging system for Century hardening scripts.
    
    Features:
    - Structured logging with timestamps
    - Multiple output formats (text, JSON)
    - Action tracking for reporting
    - Severity-based filtering
    - Automatic log rotation
    - Color-coded console output
    """
    
    # ANSI color codes for terminal output
    COLORS = {
        LogLevel.DEBUG: "\033[90m",      # Gray
        LogLevel.INFO: "\033[94m",       # Blue
        LogLevel.WARNING: "\033[93m",    # Yellow
        LogLevel.ERROR: "\033[91m",      # Red
        LogLevel.CRITICAL: "\033[95m",   # Magenta
        LogLevel.SUCCESS: "\033[92m",    # Green
    }
    RESET = "\033[0m"
    BOLD = "\033[1m"
    
    def __init__(self, 
                 log_dir: str = "logging",
                 module_name: str = "century",
                 console_output: bool = True,
                 json_output: bool = True,
                 min_level: LogLevel = LogLevel.INFO):
        """
        Initialize the logger.
        
        Args:
            log_dir: Directory for log files
            module_name: Name of the module using this logger
            console_output: Enable console output
            json_output: Enable JSON formatted output
            min_level: Minimum log level to record
        """
        self.log_dir = Path(log_dir)
        self.module_name = module_name
        self.console_output = console_output
        self.json_output = json_output
        self.min_level = min_level
        
        # Create log directory if it doesn't exist
        self.log_dir.mkdir(parents=True, exist_ok=True)
        
        # Generate log file names with timestamp
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        self.text_log_file = self.log_dir / f"{module_name}_{timestamp}.log"
        self.json_log_file = self.log_dir / f"{module_name}_{timestamp}.json"
        self.summary_file = self.log_dir / f"{module_name}_summary.txt"
        
        # Track actions for reporting
        self.actions: List[Dict[str, Any]] = []
        self.errors: List[Dict[str, Any]] = []
        self.warnings: List[Dict[str, Any]] = []
        self.findings: List[Dict[str, Any]] = []
        
        # Initialize log files
        self._initialize_logs()
    
    def _initialize_logs(self):
        """Initialize log files with headers"""
        header = f"Century Scripts Log - Module: {self.module_name}\n"
        header += f"Session Started: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n"
        header += "=" * 80 + "\n\n"
        
        with open(self.text_log_file, 'w') as f:
            f.write(header)
        
        if self.json_output:
            with open(self.json_log_file, 'w') as f:
                json.dump({
                    "module": self.module_name,
                    "session_start": datetime.now().isoformat(),
                    "entries": []
                }, f, indent=2)
    
    def _format_message(self, level: LogLevel, message: str, details: Optional[Dict] = None) -> str:
        """
        Format a log message with timestamp and metadata.
        
        Args:
            level: Log severity level
            message: Main log message
            details: Optional additional details
            
        Returns:
            Formatted log message
        """
        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        formatted = f"[{timestamp}] [{level.value:8s}] {message}"
        
        if details:
            formatted += f"\n  Details: {json.dumps(details, indent=2)}"
        
        return formatted
    
    def _write_to_file(self, message: str):
        """Append message to text log file"""
        with open(self.text_log_file, 'a') as f:
            f.write(message + "\n")
    
    def _write_to_json(self, entry: Dict[str, Any]):
        """Append entry to JSON log file"""
        if not self.json_output:
            return
        
        try:
            with open(self.json_log_file, 'r') as f:
                data = json.load(f)
            
            data["entries"].append(entry)
            
            with open(self.json_log_file, 'w') as f:
                json.dump(data, f, indent=2)
        except Exception as e:
            print(f"Error writing to JSON log: {e}", file=sys.stderr)
    
    def _print_to_console(self, level: LogLevel, message: str):
        """Print colored message to console"""
        if not self.console_output:
            return
        
        color = self.COLORS.get(level, "")
        reset = self.RESET
        timestamp = datetime.now().strftime("%H:%M:%S")
        
        print(f"{color}[{timestamp}] [{level.value}]{reset} {message}")
    
    def log(self, level: LogLevel, message: str, details: Optional[Dict] = None,
            action_type: Optional[ActionType] = None):
        """
        Log a message with specified level.
        
        Args:
            level: Log severity level
            message: Log message
            details: Optional additional details
            action_type: Optional action type for tracking
        """
        # Check if we should log this level
        level_priority = {
            LogLevel.DEBUG: 0,
            LogLevel.INFO: 1,
            LogLevel.SUCCESS: 1,
            LogLevel.WARNING: 2,
            LogLevel.ERROR: 3,
            LogLevel.CRITICAL: 4
        }
        
        if level_priority.get(level, 0) < level_priority.get(self.min_level, 0):
            return
        
        # Format and write message
        formatted_msg = self._format_message(level, message, details)
        self._write_to_file(formatted_msg)
        self._print_to_console(level, message)
        
        # Create JSON entry
        entry = {
            "timestamp": datetime.now().isoformat(),
            "level": level.value,
            "message": message,
            "details": details or {},
            "action_type": action_type.value if action_type else None
        }
        self._write_to_json(entry)
        
        # Track for reporting
        if action_type:
            self.actions.append(entry)
        
        if level == LogLevel.ERROR or level == LogLevel.CRITICAL:
            self.errors.append(entry)
        elif level == LogLevel.WARNING:
            self.warnings.append(entry)
    
    def debug(self, message: str, **kwargs):
        """Log debug message"""
        self.log(LogLevel.DEBUG, message, **kwargs)
    
    def info(self, message: str, **kwargs):
        """Log info message"""
        self.log(LogLevel.INFO, message, **kwargs)
    
    def success(self, message: str, **kwargs):
        """Log success message"""
        self.log(LogLevel.SUCCESS, message, **kwargs)
    
    def warning(self, message: str, **kwargs):
        """Log warning message"""
        self.log(LogLevel.WARNING, message, **kwargs)
    
    def error(self, message: str, **kwargs):
        """Log error message"""
        self.log(LogLevel.ERROR, message, **kwargs)
    
    def critical(self, message: str, **kwargs):
        """Log critical message"""
        self.log(LogLevel.CRITICAL, message, **kwargs)
    
    def log_action(self, action_type: ActionType, message: str, details: Optional[Dict] = None,
                   success: bool = True):
        """
        Log an action with tracking for reporting.
        
        Args:
            action_type: Type of action performed
            message: Description of the action
            details: Additional details about the action
            success: Whether the action was successful
        """
        level = LogLevel.SUCCESS if success else LogLevel.ERROR
        self.log(level, message, details=details, action_type=action_type)
    
    def log_finding(self, finding_type: str, severity: str, description: str, 
                    details: Optional[Dict] = None):
        """
        Log a security finding for reporting.
        
        Args:
            finding_type: Type of security finding
            severity: Severity level (low, medium, high, critical)
            description: Description of the finding
            details: Additional details
        """
        finding = {
            "timestamp": datetime.now().isoformat(),
            "type": finding_type,
            "severity": severity.upper(),
            "description": description,
            "details": details or {}
        }
        
        self.findings.append(finding)
        
        # Log with appropriate level based on severity
        severity_map = {
            "LOW": LogLevel.INFO,
            "MEDIUM": LogLevel.WARNING,
            "HIGH": LogLevel.ERROR,
            "CRITICAL": LogLevel.CRITICAL
        }
        
        level = severity_map.get(severity.upper(), LogLevel.WARNING)
        self.log(level, f"[{finding_type}] {description}", details=details)
    
    def generate_summary(self) -> str:
        """
        Generate a comprehensive summary report.
        
        Returns:
            Formatted summary report as string
        """
        summary_lines = []
        summary_lines.append("=" * 80)
        summary_lines.append(f"CENTURY SCRIPTS EXECUTION SUMMARY - {self.module_name}")
        summary_lines.append(f"Generated: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
        summary_lines.append("=" * 80)
        summary_lines.append("")
        
        # Actions Summary
        summary_lines.append(f"ACTIONS PERFORMED: {len(self.actions)}")
        if self.actions:
            action_counts = {}
            for action in self.actions:
                action_type = action.get('action_type', 'UNKNOWN')
                action_counts[action_type] = action_counts.get(action_type, 0) + 1
            
            for action_type, count in sorted(action_counts.items()):
                summary_lines.append(f"  - {action_type}: {count}")
        summary_lines.append("")
        
        # Findings Summary
        summary_lines.append(f"SECURITY FINDINGS: {len(self.findings)}")
        if self.findings:
            severity_counts = {}
            for finding in self.findings:
                severity = finding.get('severity', 'UNKNOWN')
                severity_counts[severity] = severity_counts.get(severity, 0) + 1
            
            for severity in ['CRITICAL', 'HIGH', 'MEDIUM', 'LOW']:
                count = severity_counts.get(severity, 0)
                if count > 0:
                    summary_lines.append(f"  - {severity}: {count}")
        summary_lines.append("")
        
        # Errors and Warnings
        summary_lines.append(f"ERRORS: {len(self.errors)}")
        if self.errors:
            for error in self.errors[:10]:  # Show first 10 errors
                summary_lines.append(f"  - {error['message']}")
            if len(self.errors) > 10:
                summary_lines.append(f"  ... and {len(self.errors) - 10} more")
        summary_lines.append("")
        
        summary_lines.append(f"WARNINGS: {len(self.warnings)}")
        if self.warnings:
            for warning in self.warnings[:10]:  # Show first 10 warnings
                summary_lines.append(f"  - {warning['message']}")
            if len(self.warnings) > 10:
                summary_lines.append(f"  ... and {len(self.warnings) - 10} more")
        summary_lines.append("")
        
        # Log file locations
        summary_lines.append("LOG FILES:")
        summary_lines.append(f"  - Text log: {self.text_log_file}")
        summary_lines.append(f"  - JSON log: {self.json_log_file}")
        summary_lines.append(f"  - Summary: {self.summary_file}")
        summary_lines.append("")
        
        summary_lines.append("=" * 80)
        
        summary_text = "\n".join(summary_lines)
        
        # Write summary to file
        with open(self.summary_file, 'w') as f:
            f.write(summary_text)
        
        return summary_text
    
    def close(self):
        """Close the logger and generate final summary"""
        summary = self.generate_summary()
        
        # Append summary to main log
        with open(self.text_log_file, 'a') as f:
            f.write("\n\n")
            f.write(summary)
        
        if self.console_output:
            print("\n" + summary)


# Convenience function for quick logger creation
def get_logger(module_name: str, **kwargs) -> CenturyLogger:
    """
    Create and return a logger instance.
    
    Args:
        module_name: Name of the module
        **kwargs: Additional arguments for CenturyLogger
        
    Returns:
        Configured CenturyLogger instance
    """
    return CenturyLogger(module_name=module_name, **kwargs)


if __name__ == "__main__":
    # Test the logger
    logger = get_logger("test_module")
    
    logger.info("Logger initialized")
    logger.success("Test action completed")
    logger.warning("This is a warning")
    logger.error("This is an error")
    
    logger.log_action(ActionType.FILE_MODIFIED, "Modified /etc/passwd",
                     details={"file": "/etc/passwd", "changes": "removed user"})
    
    logger.log_finding("UNAUTHORIZED_USER", "HIGH", "Found user with UID 0",
                      details={"username": "baduser", "uid": 0})
    
    logger.close()
