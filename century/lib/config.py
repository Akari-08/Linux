#!/usr/bin/env python3
"""
Century Scripts - Configuration Management
Centralized configuration for all century hardening modules
"""

import os
import json
from pathlib import Path
from typing import Dict, Any, Optional
from dataclasses import dataclass, asdict, field


@dataclass
class PathConfig:
    """Configuration for directory paths"""
    century_root: str = field(default_factory=lambda: os.path.join(os.path.expanduser("~"), "Linux", "century"))
    log_dir: str = field(default_factory=lambda: "logging")
    backup_dir: str = field(default_factory=lambda: "backups")
    report_dir: str = field(default_factory=lambda: "reports")
    lib_dir: str = field(default_factory=lambda: "lib")
    lists_dir: str = field(default_factory=lambda: "lists")
    
    def __post_init__(self):
        """Resolve relative paths to absolute"""
        for attr in ['log_dir', 'backup_dir', 'report_dir', 'lib_dir', 'lists_dir']:
            path = getattr(self, attr)
            if not os.path.isabs(path):
                setattr(self, attr, os.path.join(self.century_root, path))


@dataclass
class LoggingConfig:
    """Configuration for logging behavior"""
    console_output: bool = True
    json_output: bool = True
    min_level: str = "INFO"  # DEBUG, INFO, WARNING, ERROR, CRITICAL
    log_rotation: bool = True
    max_log_files: int = 50


@dataclass
class BackupConfig:
    """Configuration for backup behavior"""
    auto_backup: bool = True
    backup_before_modify: bool = True
    max_backups_per_file: int = 10
    compression: bool = False


@dataclass
class SafetyConfig:
    """Configuration for safety checks"""
    require_confirmation: bool = True
    require_explicit_yes: bool = False  # Require typing "yes" instead of "y"
    allow_root_operations: bool = True
    check_permissions_before_modify: bool = True
    dry_run_mode: bool = False  # Don't actually make changes


@dataclass
class SecurityChecksConfig:
    """Configuration for security scanning"""
    check_malware: bool = True
    check_unauthorized_users: bool = True
    check_suspicious_services: bool = True
    check_startup_scripts: bool = True
    check_suid_files: bool = True
    check_world_writable: bool = True
    check_empty_passwords: bool = True
    check_duplicate_uids: bool = True


@dataclass
class ServiceConfig:
    """Configuration for service management"""
    auto_disable_insecure: bool = False  # Don't auto-disable without confirmation
    services_whitelist: list = field(default_factory=list)
    services_blacklist: list = field(default_factory=lambda: [
        "telnet", "rsh-server", "rsh", "nis", "tftp", "talk", "inetd", "xinetd"
    ])


@dataclass
class CenturyConfig:
    """Main configuration class"""
    paths: PathConfig = field(default_factory=PathConfig)
    logging: LoggingConfig = field(default_factory=LoggingConfig)
    backup: BackupConfig = field(default_factory=BackupConfig)
    safety: SafetyConfig = field(default_factory=SafetyConfig)
    security_checks: SecurityChecksConfig = field(default_factory=SecurityChecksConfig)
    service: ServiceConfig = field(default_factory=ServiceConfig)
    
    # Metadata
    version: str = "2.0.0"
    name: str = "Century CyberPatriot Hardening Suite"
    
    @classmethod
    def load_from_file(cls, config_file: str) -> 'CenturyConfig':
        """
        Load configuration from JSON file.
        
        Args:
            config_file: Path to configuration file
            
        Returns:
            CenturyConfig instance
        """
        try:
            with open(config_file, 'r') as f:
                data = json.load(f)
            
            return cls(
                paths=PathConfig(**data.get('paths', {})),
                logging=LoggingConfig(**data.get('logging', {})),
                backup=BackupConfig(**data.get('backup', {})),
                safety=SafetyConfig(**data.get('safety', {})),
                security_checks=SecurityChecksConfig(**data.get('security_checks', {})),
                service=ServiceConfig(**data.get('service', {})),
                version=data.get('version', '2.0.0'),
                name=data.get('name', 'Century CyberPatriot Hardening Suite')
            )
        except FileNotFoundError:
            print(f"Config file not found: {config_file}, using defaults")
            return cls()
        except Exception as e:
            print(f"Error loading config: {e}, using defaults")
            return cls()
    
    def save_to_file(self, config_file: str):
        """
        Save configuration to JSON file.
        
        Args:
            config_file: Path to configuration file
        """
        try:
            data = {
                'paths': asdict(self.paths),
                'logging': asdict(self.logging),
                'backup': asdict(self.backup),
                'safety': asdict(self.safety),
                'security_checks': asdict(self.security_checks),
                'service': asdict(self.service),
                'version': self.version,
                'name': self.name
            }
            
            with open(config_file, 'w') as f:
                json.dump(data, f, indent=2)
            
            print(f"Configuration saved to {config_file}")
        except Exception as e:
            print(f"Error saving config: {e}")
    
    def ensure_directories(self):
        """Create all configured directories if they don't exist"""
        for attr in ['log_dir', 'backup_dir', 'report_dir', 'lib_dir', 'lists_dir']:
            path = getattr(self.paths, attr)
            Path(path).mkdir(parents=True, exist_ok=True)


# Global configuration instance
_global_config: Optional[CenturyConfig] = None


def get_config() -> CenturyConfig:
    """
    Get the global configuration instance.
    
    Returns:
        CenturyConfig instance
    """
    global _global_config
    
    if _global_config is None:
        # Try to load from config file
        config_file = os.path.join(
            os.path.expanduser("~"),
            "Linux",
            "century",
            "config.json"
        )
        
        if os.path.exists(config_file):
            _global_config = CenturyConfig.load_from_file(config_file)
        else:
            _global_config = CenturyConfig()
        
        # Ensure directories exist
        _global_config.ensure_directories()
    
    return _global_config


def set_config(config: CenturyConfig):
    """
    Set the global configuration instance.
    
    Args:
        config: CenturyConfig instance to use globally
    """
    global _global_config
    _global_config = config


def create_default_config(output_file: str = "config.json"):
    """
    Create a default configuration file.
    
    Args:
        output_file: Path to output configuration file
    """
    config = CenturyConfig()
    config.save_to_file(output_file)
    print(f"Default configuration created: {output_file}")


if __name__ == "__main__":
    # Create and display default configuration
    config = CenturyConfig()
    
    print("Century Scripts Configuration")
    print("=" * 80)
    print(f"Version: {config.version}")
    print(f"Name: {config.name}")
    print()
    
    print("Paths:")
    print(f"  Century Root: {config.paths.century_root}")
    print(f"  Log Directory: {config.paths.log_dir}")
    print(f"  Backup Directory: {config.paths.backup_dir}")
    print(f"  Report Directory: {config.paths.report_dir}")
    print()
    
    print("Logging:")
    print(f"  Console Output: {config.logging.console_output}")
    print(f"  JSON Output: {config.logging.json_output}")
    print(f"  Min Level: {config.logging.min_level}")
    print()
    
    print("Safety:")
    print(f"  Require Confirmation: {config.safety.require_confirmation}")
    print(f"  Dry Run Mode: {config.safety.dry_run_mode}")
    print()
    
    # Save default config
    create_default_config("config.json")
