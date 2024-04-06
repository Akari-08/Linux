#!/bin/bash
source common.sh

# function list_sudoers { # separator
#     echo " "
#     echo "##############################################"
#     echo " "

#     sudo awk -F: '$1 == "adm" {print}' /etc/group
#     echo ""
#     sudo awk -F: '$1 == "sudo" {print}' /etc/group

#     # separator
#     echo " "
#     echo "##############################################"
#     echo " "
# }

list_sudoers

read -rp "Would you like to add any users? (y/n): " add_users
while [ "$add_users" == "y" ]; do
    read -rp "Which users would you like to add to the sudoers list? (ctrl+d to quit): " add_users_list
    sudo adduser "$add_users_list" adm
    sudo adduser "$add_users_list" sudo
    echo "$add_users_list added" | tee -a /home/"$SUDO_USER"/Linux/century/logging/sudoers.txt
done

read -rp "Would you like to remove any users? (y/n): " remove_users
while [ "$remove_users" == "y" ]; do
    read -rp "Which users would you like to remove? (ctrl+d to quit): " remove_users_list
    sudo deluser "$remove_users_list" adm
    sudo deluser "$remove_users_list" sudo
    echo ""$remove_users_list" removed" | tee -a /home/"$SUDO_USER"/Linux/century/logging/sudoers.txt
done

list_sudoers

echo ""
echo "Sudoers update completed"


