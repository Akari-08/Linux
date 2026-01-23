#!/bin/bash
source common.sh

green="\e[92m"
red="\e[91m"
blue="\e[34m"
white="\e[37m"
reset="\e[0m"

if [ ! -f "/home/$SUDO_USER/Linux/century/copies/login.defs.bak" ]; then
    echo -e "${blue} Copying login.defs...${reset}"
    logging_command "sudo cp /etc/login.defs /home/$SUDO_USER/Linux/century/copies/login.defs.bak" "Successfully copied login.defs" "Error: Failed to copy login.defs" "logging"
fi

if [ ! -f "/home/$SUDO_USER/Linux/century/copies/pwquality.conf.bak" ]; then
    echo -e "${blue} Copying pwquality...${reset}"
    logging_command "sudo cp /etc/security/pwquality.conf /home/$SUDO_USER/Linux/century/copies/pwquality.conf.bak" "Successfully copied pwquality.conf" "Error: Failed to copy pwquality.conf" "logging"
fi

if cat /etc/pam.d/common-password | grep "password requisite pam_cracklib.so retry=3 minlen=8 difok=3 ucredit=-1 lcredit=-1 dcredit=-1 ocredit=-1" > /dev/null; then
    echo -e "${blue} Password policy already set...${reset}"
else
    logging_command "sudo apt install libpam-pwquality -y" "Successfully installed libpam-pwquality" "Error: Failed to install libpam-pwquality" "apps"
fi

echo -e "${blue} Setting password policy...${reset}"
echo -e "${blue} Hardening logins.defs...${reset}"
sudo cp "/home/$SUDO_USER/Linux/century/hardened/login.defs" "/etc/login.defs"

echo -e "${blue} Hardening logins.defs...${reset}"
sudo cp "/home/$SUDO_USER/Linux/century/hardened/pwquality.conf" "/etc/security/pwquality.conf"

# Validation: Compare the files
logging_command "diff -q /home/$SUDO_USER/Linux/century/hardened/login.defs /etc/login.defs" "Hardened logins.defs succesfully" "Error: Validation failed. The applied login.defs does not match the expected content" "logging"
logging_command "diff -q /home/$SUDO_USER/Linux/century/hardened/pwquality.conf /etc/security/pwquality.conf" "Hardened pwquality.conf successfully" "Error: Validation failed. The applied pwquality.conf does not match the expected content" "logging"

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional password policy hardening from bigBrainStrat
echo -e "${blue}Applying additional password policy hardening from bigBrainStrat...${reset}"

# Set password aging policies in /etc/login.defs (from CyberPatriot scripts)
echo -e "${blue}Configuring password aging policies...${reset}"

# Set PASS_MAX_DAYS to 30 (maximum password age)
if grep -q "^PASS_MAX_DAYS" /etc/login.defs; then
    sudo sed -i 's/^PASS_MAX_DAYS.*/PASS_MAX_DAYS\t30/' /etc/login.defs
    echo -e "${green}Set PASS_MAX_DAYS to 30${reset}"
fi

# Set PASS_MIN_DAYS to 3 (minimum password age)
if grep -q "^PASS_MIN_DAYS" /etc/login.defs; then
    sudo sed -i 's/^PASS_MIN_DAYS.*/PASS_MIN_DAYS\t3/' /etc/login.defs
    echo -e "${green}Set PASS_MIN_DAYS to 3${reset}"
fi

# Set PASS_WARN_AGE to 7 (password expiration warning)
if grep -q "^PASS_WARN_AGE" /etc/login.defs; then
    sudo sed -i 's/^PASS_WARN_AGE.*/PASS_WARN_AGE\t7/' /etc/login.defs
    echo -e "${green}Set PASS_WARN_AGE to 7${reset}"
fi

echo -e "${green}Password aging policies configured successfully${reset}"

# Apply password policies to existing users
# Apply password policies to existing users
read -p "Would you like to apply password aging to existing users? [y/n]: " apply_existing
if [ "$apply_existing" == "y" ]; then
    echo -e "${blue}Applying password aging to existing users...${reset}"
    
    # Get all regular users (UID >= 1000) excluding 'nobody' and the primary user
    for user in $(awk -F: -v primary="$SUDO_USER" '$3 >= 1000 && $1 != "nobody" && $1 != primary {print $1}' /etc/passwd); do
        echo -e "${blue}Setting password aging for user: $user${reset}"
        sudo passwd -x 30 "$user" 2>/dev/null  # Maximum age: 30 days
        sudo passwd -n 3 "$user" 2>/dev/null   # Minimum age: 3 days
        sudo passwd -w 7 "$user" 2>/dev/null   # Warning: 7 days
    done
    
    echo -e "${green}Password aging applied to all existing users except $SUDO_USER${reset}"
else
    echo "Skipping password aging for existing users."
fi


status_success 8

exit 0
