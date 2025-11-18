#!/usr/bin/env python3
"""
Century Scripts - Utility Functions
Provides common functions for user interaction, error handling, and system operations
Designed for CyberPatriot competition hardening
"""

import os
import sys
import subprocess
import shutil
from typing import Optional, List, Tuple, Callable, Any
from pathlib import Path
from datetime import datetime
from colorama import Fore, Style, init

# Initialize colorama for cross-platform color support
init(autoreset=True)


class BackupManager:
    """
    Manages file and configuration backups with automatic rollback capability.
    """
    
    def __init__(self, backup_dir: str = "backups"):
        """
        Initialize backup manager.
        
        Args:
            backup_dir: Directory to store backups
        """
        self.backup_dir = Path(backup_dir)
        self.backup_dir.mkdir(parents=True, exist_ok=True)
        self.timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        self.session_dir = self.backup_dir / f"session_{self.timestamp}"
        self.session_dir.mkdir(parents=True, exist_ok=True)
        self.backed_up_files: List[Tuple[str, str]] = []
    
    def backup_file(self, file_path: str, description: str = "") -> Optional[str]:
        """
        Create a backup of a file.
        
        Args:
            file_path: Path to file to backup
            description: Optional description of the backup
            
        Returns:
            Path to backup file or None if backup failed
        """
        try:
            source = Path(file_path)
            if not source.exists():
                print(f"{Fore.YELLOW}Warning: File {file_path} does not exist, skipping backup{Style.RESET_ALL}")
                return None
            
            # Create backup filename
            backup_name = source.name + f".backup_{self.timestamp}"
            backup_path = self.session_dir / backup_name
            
            # Copy file
            shutil.copy2(source, backup_path)
            
            # Record backup
            self.backed_up_files.append((str(source), str(backup_path)))
            
            # Write metadata
            metadata_path = backup_path.with_suffix(backup_path.suffix + ".meta")
            with open(metadata_path, 'w') as f:
                f.write(f"Original: {source}\n")
                f.write(f"Backup: {backup_path}\n")
                f.write(f"Timestamp: {self.timestamp}\n")
                f.write(f"Description: {description}\n")
            
            print(f"{Fore.GREEN}✓ Backed up {file_path} to {backup_path}{Style.RESET_ALL}")
            return str(backup_path)
            
        except Exception as e:
            print(f"{Fore.RED}Error backing up {file_path}: {e}{Style.RESET_ALL}")
            return None
    
    def restore_file(self, backup_path: str) -> bool:
        """
        Restore a file from backup.
        
        Args:
            backup_path: Path to backup file
            
        Returns:
            True if restore successful, False otherwise
        """
        try:
            backup = Path(backup_path)
            if not backup.exists():
                print(f"{Fore.RED}Backup file {backup_path} not found{Style.RESET_ALL}")
                return False
            
            # Read metadata to get original path
            metadata_path = backup.with_suffix(backup.suffix + ".meta")
            if metadata_path.exists():
                with open(metadata_path, 'r') as f:
                    for line in f:
                        if line.startswith("Original:"):
                            original_path = line.split(":", 1)[1].strip()
                            shutil.copy2(backup, original_path)
                            print(f"{Fore.GREEN}✓ Restored {original_path} from backup{Style.RESET_ALL}")
                            return True
            
            print(f"{Fore.YELLOW}Warning: Could not find original path for {backup_path}{Style.RESET_ALL}")
            return False
            
        except Exception as e:
            print(f"{Fore.RED}Error restoring {backup_path}: {e}{Style.RESET_ALL}")
            return False
    
    def list_backups(self) -> List[str]:
        """
        List all backups in current session.
        
        Returns:
            List of backup file paths
        """
        return [backup for _, backup in self.backed_up_files]


def confirm_action(prompt: str, default: bool = False, require_explicit: bool = False) -> bool:
    """
    Prompt user for confirmation with safety checks.
    
    Args:
        prompt: Question to ask user
        default: Default response if user just presses enter
        require_explicit: If True, require explicit yes/no (no default)
        
    Returns:
        True if user confirms, False otherwise
    """
    if require_explicit:
        suffix = " [yes/no] "
    else:
        suffix = " [Y/n] " if default else " [y/N] "
    
    while True:
        response = input(f"{Fore.CYAN}{prompt}{suffix}{Style.RESET_ALL}").strip().lower()
        
        if not response:
            if require_explicit:
                print(f"{Fore.YELLOW}Please enter 'yes' or 'no'{Style.RESET_ALL}")
                continue
            return default
        
        if response in ['yes', 'y']:
            return True
        elif response in ['no', 'n']:
            return False
        else:
            print(f"{Fore.YELLOW}Please enter 'yes' or 'no'{Style.RESET_ALL}")


def print_banner(text: str, color: str = Fore.BLUE, char: str = "="):
    """
    Print a formatted banner.
    
    Args:
        text: Text to display
        color: Color to use (from colorama.Fore)
        char: Character to use for border
    """
    width = 80
    border = char * width
    
    print(f"\n{color}{border}")
    print(f"{text.center(width)}")
    print(f"{border}{Style.RESET_ALL}\n")


def print_section(title: str, color: str = Fore.CYAN):
    """
    Print a section header.
    
    Args:
        title: Section title
        color: Color to use
    """
    print(f"\n{color}{'─' * 80}")
    print(f"▶ {title}")
    print(f"{'─' * 80}{Style.RESET_ALL}\n")


def print_status(message: str, status: str = "info"):
    """
    Print a status message with appropriate formatting.
    
    Args:
        message: Status message
        status: Status type (success, error, warning, info)
    """
    symbols = {
        "success": ("✓", Fore.GREEN),
        "error": ("✗", Fore.RED),
        "warning": ("⚠", Fore.YELLOW),
        "info": ("ℹ", Fore.BLUE),
    }
    
    symbol, color = symbols.get(status, ("•", Fore.WHITE))
    print(f"{color}{symbol} {message}{Style.RESET_ALL}")


def run_command(command: str, check: bool = True, capture_output: bool = True,
                shell: bool = True, timeout: Optional[int] = None) -> Tuple[int, str, str]:
    """
    Run a shell command with error handling.
    
    Args:
        command: Command to execute
        check: Whether to raise exception on non-zero exit
        capture_output: Whether to capture stdout/stderr
        shell: Whether to run through shell
        timeout: Command timeout in seconds
        
    Returns:
        Tuple of (returncode, stdout, stderr)
    """
    try:
        result = subprocess.run(
            command,
            shell=shell,
            capture_output=capture_output,
            text=True,
            timeout=timeout,
            check=False  # We handle the check ourselves
        )
        
        if check and result.returncode != 0:
            print(f"{Fore.RED}Command failed with exit code {result.returncode}: {command}{Style.RESET_ALL}")
            if result.stderr:
                print(f"{Fore.RED}Error: {result.stderr}{Style.RESET_ALL}")
        
        return result.returncode, result.stdout, result.stderr
        
    except subprocess.TimeoutExpired:
        print(f"{Fore.RED}Command timed out after {timeout} seconds: {command}{Style.RESET_ALL}")
        return -1, "", "Command timed out"
    except Exception as e:
        print(f"{Fore.RED}Error executing command: {e}{Style.RESET_ALL}")
        return -1, "", str(e)


def is_root() -> bool:
    """
    Check if script is running as root.
    
    Returns:
        True if running as root, False otherwise
    """
    return os.geteuid() == 0


def require_root(exit_on_fail: bool = True) -> bool:
    """
    Require script to be run as root.
    
    Args:
        exit_on_fail: Whether to exit if not root
        
    Returns:
        True if root, False otherwise
    """
    if not is_root():
        print(f"{Fore.RED}Error: This script must be run as root or with sudo{Style.RESET_ALL}")
        if exit_on_fail:
            sys.exit(1)
        return False
    return True


def get_current_user() -> str:
    """
    Get the current user (real user if sudo is used).
    
    Returns:
        Username
    """
    return os.environ.get('SUDO_USER') or os.environ.get('USER') or 'root'


def safe_file_write(file_path: str, content: str, backup: bool = True,
                   backup_manager: Optional[BackupManager] = None) -> bool:
    """
    Safely write content to a file with backup.
    
    Args:
        file_path: Path to file
        content: Content to write
        backup: Whether to create backup
        backup_manager: Optional BackupManager instance
        
    Returns:
        True if successful, False otherwise
    """
    try:
        path = Path(file_path)
        
        # Create backup if file exists
        if backup and path.exists():
            if backup_manager:
                backup_manager.backup_file(str(path), f"Before write to {file_path}")
            else:
                backup_path = str(path) + ".bak"
                shutil.copy2(path, backup_path)
                print(f"{Fore.GREEN}✓ Created backup: {backup_path}{Style.RESET_ALL}")
        
        # Write content
        with open(path, 'w') as f:
            f.write(content)
        
        print(f"{Fore.GREEN}✓ Successfully wrote to {file_path}{Style.RESET_ALL}")
        return True
        
    except Exception as e:
        print(f"{Fore.RED}Error writing to {file_path}: {e}{Style.RESET_ALL}")
        return False


def append_to_file(file_path: str, content: str, create_if_missing: bool = True) -> bool:
    """
    Append content to a file.
    
    Args:
        file_path: Path to file
        content: Content to append
        create_if_missing: Create file if it doesn't exist
        
    Returns:
        True if successful, False otherwise
    """
    try:
        path = Path(file_path)
        
        if not path.exists() and not create_if_missing:
            print(f"{Fore.YELLOW}File {file_path} does not exist{Style.RESET_ALL}")
            return False
        
        with open(path, 'a') as f:
            f.write(content)
        
        print(f"{Fore.GREEN}✓ Appended to {file_path}{Style.RESET_ALL}")
        return True
        
    except Exception as e:
        print(f"{Fore.RED}Error appending to {file_path}: {e}{Style.RESET_ALL}")
        return False


def read_file_lines(file_path: str, strip: bool = True) -> Optional[List[str]]:
    """
    Read lines from a file.
    
    Args:
        file_path: Path to file
        strip: Whether to strip whitespace from lines
        
    Returns:
        List of lines or None if error
    """
    try:
        with open(file_path, 'r') as f:
            lines = f.readlines()
        
        if strip:
            lines = [line.strip() for line in lines]
        
        return lines
        
    except Exception as e:
        print(f"{Fore.RED}Error reading {file_path}: {e}{Style.RESET_ALL}")
        return None


def create_menu(title: str, options: List[Tuple[str, str]], 
               allow_multiple: bool = False) -> List[int]:
    """
    Create an interactive menu for user selection.
    
    Args:
        title: Menu title
        options: List of (key, description) tuples
        allow_multiple: Allow multiple selections
        
    Returns:
        List of selected option indices
    """
    print_section(title, Fore.CYAN)
    
    for i, (key, desc) in enumerate(options, 1):
        print(f"  {Fore.YELLOW}{i}.{Style.RESET_ALL} {desc}")
    
    print(f"\n  {Fore.YELLOW}0.{Style.RESET_ALL} Cancel/Go back")
    
    if allow_multiple:
        print(f"\n{Fore.CYAN}Enter selections (comma-separated, e.g., 1,3,5):{Style.RESET_ALL} ", end="")
    else:
        print(f"\n{Fore.CYAN}Enter selection:{Style.RESET_ALL} ", end="")
    
    while True:
        try:
            response = input().strip()
            
            if not response or response == "0":
                return []
            
            if allow_multiple:
                selections = [int(x.strip()) for x in response.split(",")]
            else:
                selections = [int(response)]
            
            # Validate selections
            valid = all(1 <= s <= len(options) for s in selections)
            if valid:
                return [s - 1 for s in selections]  # Convert to 0-indexed
            else:
                print(f"{Fore.RED}Invalid selection. Please try again:{Style.RESET_ALL} ", end="")
                
        except ValueError:
            print(f"{Fore.RED}Invalid input. Please enter numbers:{Style.RESET_ALL} ", end="")


def progress_bar(current: int, total: int, prefix: str = "", width: int = 50):
    """
    Display a progress bar.
    
    Args:
        current: Current progress value
        total: Total value
        prefix: Text to display before bar
        width: Width of progress bar
    """
    if total == 0:
        percent = 100
    else:
        percent = int(100 * current / total)
    
    filled = int(width * current / total) if total > 0 else width
    bar = "█" * filled + "░" * (width - filled)
    
    print(f"\r{prefix} |{Fore.GREEN}{bar}{Style.RESET_ALL}| {percent}% ({current}/{total})", end="")
    
    if current >= total:
        print()  # New line when complete


def handle_error(error: Exception, context: str = "", exit_on_error: bool = False) -> None:
    """
    Handle an error with consistent formatting.
    
    Args:
        error: Exception that occurred
        context: Context where error occurred
        exit_on_error: Whether to exit program
    """
    if context:
        print(f"{Fore.RED}Error in {context}: {error}{Style.RESET_ALL}")
    else:
        print(f"{Fore.RED}Error: {error}{Style.RESET_ALL}")
    
    if exit_on_error:
        sys.exit(1)


def try_execute(func: Callable, *args, error_msg: str = "", 
               return_on_error: Any = None, **kwargs) -> Any:
    """
    Try to execute a function with error handling.
    
    Args:
        func: Function to execute
        *args: Positional arguments for function
        error_msg: Error message to display
        return_on_error: Value to return on error
        **kwargs: Keyword arguments for function
        
    Returns:
        Function result or return_on_error if exception occurs
    """
    try:
        return func(*args, **kwargs)
    except Exception as e:
        if error_msg:
            print(f"{Fore.RED}{error_msg}: {e}{Style.RESET_ALL}")
        else:
            print(f"{Fore.RED}Error executing {func.__name__}: {e}{Style.RESET_ALL}")
        return return_on_error


def check_command_exists(command: str) -> bool:
    """
    Check if a command exists in PATH.
    
    Args:
        command: Command name to check
        
    Returns:
        True if command exists, False otherwise
    """
    return shutil.which(command) is not None


def install_package(package_name: str, auto_confirm: bool = False) -> bool:
    """
    Install a package using apt.
    
    Args:
        package_name: Name of package to install
        auto_confirm: Skip confirmation prompt
        
    Returns:
        True if successful, False otherwise
    """
    if not auto_confirm:
        if not confirm_action(f"Install package '{package_name}'?", default=True):
            return False
    
    print(f"{Fore.BLUE}Installing {package_name}...{Style.RESET_ALL}")
    returncode, _, stderr = run_command(f"apt-get install -y {package_name}", check=False)
    
    if returncode == 0:
        print_status(f"Successfully installed {package_name}", "success")
        return True
    else:
        print_status(f"Failed to install {package_name}", "error")
        return False


if __name__ == "__main__":
    # Test utilities
    print_banner("Century Scripts Utilities Test", Fore.BLUE)
    
    print_section("Testing Status Messages")
    print_status("This is a success message", "success")
    print_status("This is an error message", "error")
    print_status("This is a warning message", "warning")
    print_status("This is an info message", "info")
    
    print_section("Testing Progress Bar")
    import time
    for i in range(101):
        progress_bar(i, 100, "Progress")
        time.sleep(0.02)
    
    print_section("Testing Command Execution")
    returncode, stdout, stderr = run_command("echo 'Test command'")
    print(f"Return code: {returncode}, Output: {stdout.strip()}")
    
    print(f"\n{Fore.GREEN}All tests complete!{Style.RESET_ALL}")
