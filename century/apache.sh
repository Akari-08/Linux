#!/bin/bash

source common.sh

green="\e[92m"
blue="\e[34m"
reset="\e[0m"

############################################################################################################

# Ensure the script is run as root
if [[ $EUID -ne 0 ]]; then
    echo "This script must be run as root." >&2
    exit 1
fi

# Functions for specific tasks
hide_info() {
    echo "Hiding server information..."
    sed -i '/ServerTokens/d' /etc/apache2/conf-enabled/security.conf
    sed -i '/ServerSignature/d' /etc/apache2/conf-enabled/security.conf
    echo "ServerTokens Prod" >> /etc/apache2/conf-enabled/security.conf
    echo "ServerSignature Off" >> /etc/apache2/conf-enabled/security.conf
    systemctl restart apache2
}

disable_directory_listing() {
    echo "Disabling directory listing..."
    sed -i '/<Directory \/var\/www\/>/,/<\/Directory>/ s/Options Indexes FollowSymLinks/Options FollowSymLinks/' /etc/apache2/apache2.conf
    systemctl restart apache2
}

enable_hsts() {
    echo "Enabling HTTP Strict Transport Security (HSTS)..."
    a2enmod headers
    systemctl restart apache2
    echo "Please specify the domain configuration file (e.g., /etc/apache2/sites-available/example.com.conf):"
    read domain_conf
    sed -i '/<VirtualHost \*:443>/a \\\tHeader always set Strict-Transport-Security "max-age=31536000; includeSubDomains"' "$domain_conf"
    systemctl restart apache2
}

hide_sensitive_directories() {
    echo "Hiding sensitive directories..."
    echo "Please specify the domain configuration file (e.g., /etc/apache2/sites-available/example.com.conf):"
    read domain_conf
    echo "Please specify the sensitive directory (e.g., /var/www/html/sensitive_directory):"
    read sensitive_dir
    sed -i "/<VirtualHost \*:80>/a \\\t<Directory $sensitive_dir>\n\t\tRequire all denied\n\t</Directory>" "$domain_conf"
    systemctl restart apache2
}

restrict_unwanted_services() {
    echo "Restricting unwanted services..."
    echo '<Directory "/var/www/html/mydomain1">
    Options -Includes -ExecCGI
    </Directory>' >> /etc/apache2/apache2.conf
    systemctl restart apache2
}

limit_upload_size() {
    echo "Limiting upload size..."
    echo '<Directory "/var/www/domain.com/wp-uploads">
    LimitRequestBody 4194304
    </Directory>' >> /etc/apache2/apache2.conf
    systemctl restart apache2
}

enable_logging() {
    echo "Enabling logging..."
    echo "Please specify the domain configuration file (e.g., /etc/apache2/sites-available/example.com.conf):"
    read domain_conf
    echo '<VirtualHost 172.16.25.125:443>
    ServerName example.com
    DocumentRoot /var/www/html/example/
    ErrorLog ${APACHE_LOG_DIR}/error.log
    CustomLog ${APACHE_LOG_DIR}/access.log combined
    </VirtualHost>' >> "$domain_conf"
    systemctl restart apache2
}

change_user_group() {
    echo "Changing Apache run user and group..."
    echo "Please specify the user:"
    read apache_user
    sed -i "/export APACHE_RUN_USER=/c\export APACHE_RUN_USER=$apache_user" /etc/apache2/envvars
    sed -i "/export APACHE_RUN_GROUP=/c\export APACHE_RUN_GROUP=$apache_user" /etc/apache2/envvars
    systemctl restart apache2
}

create_ufw_apache_secure() {
    echo "Creating Apache Secure UFW application..."
    cat <<EOF > /etc/ufw/applications.d/apache-secure
[Apache Secure]
title=Web Server (HTTP,HTTPS) with Apache
description=Apache is the most widely used web server software.
ports=80,443/tcp
EOF
    ufw allow 'Apache Secure'
}

# Execute all functions
hide_info
disable_directory_listing
enable_hsts
hide_sensitive_directories
restrict_unwanted_services
limit_upload_size
enable_logging
change_user_group
create_ufw_apache_secure

echo
echo -e "${blue}############################################################################################################${reset}"
echo

# Additional Apache hardening from bigBrainStrat
echo -e "${blue}Applying additional Apache hardening from bigBrainStrat...${reset}"

# Disable unnecessary Apache modules (from bigBrainStrat scripts)
echo -e "${blue}Disabling unnecessary Apache modules...${reset}"
unnecessary_modules=("autoindex" "status" "userdir")

for module in "${unnecessary_modules[@]}"; do
    if a2query -m "$module" &>/dev/null; then
        read -p "Module $module is enabled. Disable it for security? [y/n]: " disable_mod
        if [[ "$disable_mod" =~ ^[Yy]$ ]]; then
            echo -e "${blue}Disabling $module...${reset}"
            a2dismod "$module"
            echo -e "${green}Disabled $module${reset}"
        fi
    fi
done

# Enable security modules
echo -e "${blue}Enabling security modules...${reset}"
security_modules=("headers" "rewrite" "ssl")

for module in "${security_modules[@]}"; do
    if ! a2query -m "$module" &>/dev/null; then
        echo -e "${blue}Enabling $module...${reset}"
        a2enmod "$module"
        echo -e "${green}Enabled $module${reset}"
    else
        echo -e "${green}Module $module already enabled${reset}"
    fi
done

# Add additional security headers
echo -e "${blue}Adding additional security headers...${reset}"

if [ -f "/etc/apache2/conf-enabled/security.conf" ]; then
    # Backup security.conf
    cp /etc/apache2/conf-enabled/security.conf /etc/apache2/conf-enabled/security.conf.bak
    
    # Add X-Frame-Options
    if ! grep -q "X-Frame-Options" /etc/apache2/conf-enabled/security.conf; then
        echo 'Header always set X-Frame-Options "SAMEORIGIN"' >> /etc/apache2/conf-enabled/security.conf
        echo -e "${green}Added X-Frame-Options header${reset}"
    fi
    
    # Add X-Content-Type-Options
    if ! grep -q "X-Content-Type-Options" /etc/apache2/conf-enabled/security.conf; then
        echo 'Header always set X-Content-Type-Options "nosniff"' >> /etc/apache2/conf-enabled/security.conf
        echo -e "${green}Added X-Content-Type-Options header${reset}"
    fi
    
    # Add X-XSS-Protection
    if ! grep -q "X-XSS-Protection" /etc/apache2/conf-enabled/security.conf; then
        echo 'Header always set X-XSS-Protection "1; mode=block"' >> /etc/apache2/conf-enabled/security.conf
        echo -e "${green}Added X-XSS-Protection header${reset}"
    fi
    
    # Add Referrer-Policy
    if ! grep -q "Referrer-Policy" /etc/apache2/conf-enabled/security.conf; then
        echo 'Header always set Referrer-Policy "no-referrer-when-downgrade"' >> /etc/apache2/conf-enabled/security.conf
        echo -e "${green}Added Referrer-Policy header${reset}"
    fi
fi

# Disable .htaccess if not needed
read -p "Do you want to disable .htaccess for better performance? [y/n]: " disable_htaccess
if [[ "$disable_htaccess" =~ ^[Yy]$ ]]; then
    echo -e "${blue}Disabling .htaccess...${reset}"
    sed -i 's/AllowOverride All/AllowOverride None/g' /etc/apache2/apache2.conf
    echo -e "${green}Disabled .htaccess${reset}"
fi

# Set timeout values
echo -e "${blue}Setting timeout values for better security...${reset}"
if [ -f "/etc/apache2/apache2.conf" ]; then
    # Set Timeout to 60 seconds (default is 300)
    if grep -q "^Timeout" /etc/apache2/apache2.conf; then
        sed -i 's/^Timeout.*/Timeout 60/' /etc/apache2/apache2.conf
    else
        echo "Timeout 60" >> /etc/apache2/apache2.conf
    fi
    echo -e "${green}Set Timeout to 60 seconds${reset}"
fi

# Restart Apache to apply all changes
echo -e "${blue}Restarting Apache to apply all changes...${reset}"
systemctl restart apache2

if systemctl is-active --quiet apache2; then
    echo -e "${green}Apache restarted successfully${reset}"
else
    echo -e "${red}Apache failed to restart. Check configuration with: apachectl configtest${reset}"
fi

echo -e "${green}Apache security hardening complete with bigBrainStrat enhancements.${reset}"

status_success 14