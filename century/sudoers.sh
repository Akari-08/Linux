#!/bin/bash
source common.sh

primary_user="$SUDO_USER"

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
    read -rp "Which users would you like to add to the sudoers list? (enter username or 'done' to finish): " add_users_list
    if [ "$add_users_list" == "done" ]; then
        break
    fi
    sudo adduser "$add_users_list" adm
    sudo adduser "$add_users_list" sudo
    echo -e "\033[92m${add_users_list} added\033[0m" | tee -a "/home/$SUDO_USER/Linux/century/logging/sudoers.txt"
    read -rp "Would you like to add another user? (y/n): " add_users
done

read -rp "Would you like to remove any users? (y/n): " remove_users
while [ "$remove_users" == "y" ]; do
    read -rp "Which users would you like to remove? (enter username or 'done' to finish): " remove_users_list
    if [ "$remove_users_list" == "done" ]; then
        break
    fi
    sudo deluser "$remove_users_list" adm
    sudo deluser "$remove_users_list" sudo
    echo -e "\033[92m${remove_users_list} removed\033[0m" | tee -a "/home/$SUDO_USER/Linux/century/logging/sudoers.txt"
    read -rp "Would you like to remove another user? (y/n): " remove_users
done

list_sudoers

echo ""
echo "Sudoers update completed"


