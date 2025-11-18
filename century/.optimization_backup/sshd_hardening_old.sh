#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

if [ ! -f "/home/$SUDO_USER/Linux/century/copies/sshd_config.bak" ]; then
    echo -e "${blue} Copying ssh...${reset}"
    logging_command "sudo cp /etc/ssh/sshd_config /home/$SUDO_USER/Linux/century/copies/sshd_config.bak" "Successfully copied sshd_config" "Error: Failed to copy sshd_config" "logging"
fi

echo -e "${blue} Hardening sshd_config...${reset}"
sudo cp "/home/$SUDO_USER/Linux/century/hardened/sshd_config" "/etc/ssh/sshd_config"

# Additional SSH hardening checks from bigBrainStrat
echo -e "${blue}Applying additional SSH hardening...${reset}"

# Ensure PermitRootLogin is disabled
if grep -q "^PermitRootLogin yes" /etc/ssh/sshd_config 2>/dev/null; then
    echo -e "${blue}Disabling root login via SSH...${reset}"
    sudo sed -i 's/^PermitRootLogin yes/PermitRootLogin no/g' /etc/ssh/sshd_config
    sudo sed -i 's/^PermitRootLogin without-password/PermitRootLogin no/g' /etc/ssh/sshd_config
fi

# Ensure Protocol 2 is used (disable old Protocol 1)
if grep -q "Protocol 1" /etc/ssh/sshd_config 2>/dev/null; then
    echo -e "${blue}Enforcing SSH Protocol 2 only...${reset}"
    sudo sed -i 's/Protocol 2,1/Protocol 2/g' /etc/ssh/sshd_config
    sudo sed -i 's/Protocol 1,2/Protocol 2/g' /etc/ssh/sshd_config
fi

# Ensure PermitEmptyPasswords is disabled
if grep -q "^PermitEmptyPasswords yes" /etc/ssh/sshd_config 2>/dev/null; then
    echo -e "${blue}Disabling empty passwords...${reset}"
    sudo sed -i 's/^PermitEmptyPasswords yes/PermitEmptyPasswords no/g' /etc/ssh/sshd_config
fi

# Check SSH host key permissions (from bigBrainStrat harbian-audit)
echo -e "${blue}Checking SSH private host key permissions...${reset}"
for key_file in /etc/ssh/ssh_host_*_key; do
    if [ -f "$key_file" ]; then
        current_perm=$(stat -c "%a" "$key_file")
        if [ "$current_perm" != "600" ]; then
            echo -e "${blue}Setting secure permissions for $key_file...${reset}"
            sudo chmod 600 "$key_file"
        fi
    fi
done

echo -e "${blue}Setting permissions...${reset}"
logging_command "sudo chmod 644 /etc/ssh/sshd_config /etc/ssh/ssh_config /etc/ssh/moduli /etc/ssh/ssh_import_id" "Successfully set permissions for ssh" "Error: Failed to set permissions for ssh" "logging"

# Restart SSH service to apply changes
echo -e "${blue}Restarting SSH service...${reset}"
logging_command "sudo systemctl restart sshd || sudo systemctl restart ssh" "Successfully restarted SSH service" "Error: Failed to restart SSH service" "logging"

status_success 13

exit 0
