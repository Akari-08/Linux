#!/bin/bash

# Check if the script is run as root
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root"
  exit 1
fi

# Function to check for common rootkit files
check_rootkit_files() {
  echo "Checking for common rootkit files..."
  for file in /usr/bin/login /usr/bin/passwd /usr/bin/who /usr/bin/top /usr/bin/ps; do
    if [ -f "$file" ]; then
      echo "Warning: Potential rootkit file found: $file"
    fi
  done
}

# Function to check for suspicious processes
check_suspicious_processes() {
  echo "Checking for suspicious processes..."
  if ps aux | grep -E "bash|sh" | grep -v grep; then
    echo "Warning: Suspicious processes detected"
  fi
}

# Function to check for hidden files
check_hidden_files() {
  echo "Checking for hidden files..."
  if ls -la /tmp | grep -v total | grep -v "\.\.$" | grep -v "\.$"; then
    echo "Warning: Hidden files found in /tmp directory"
  fi
}

# Function to check for backdoor ports
check_backdoor_ports() {
  echo "Checking for backdoor ports..."
  if netstat -tulpn | grep -E "22|23|4444"; then
    echo "Warning: Potential backdoor ports detected"
  fi
}

# Main script execution
check_rootkit_files
check_suspicious_processes
check_hidden_files
check_backdoor_ports

echo "Scan complete"
