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

echo "Apache security hardening complete."

status_success 14