#!/bin/bash

sudo awk -F: '$1 == "adm" {print}' /etc/passwd
sudo awk -F: '$1 == "sudo" {print}' /etc/passwd

read -rp "Would you like to add any users? (y/n): " add_users
while [ "$add_users" == "y" ]; do
    read -rp "Which users would you like to remove? (ctrl+d to quit): " add_users_list
    sudo deluser $add_users_list
    # read -rp "Would you like to remove more users? (y/n): " remove_users
done

read -rp "Would you like to remove any users? (y/n): " remove_users
while [ "$remove_users" == "y" ]; do
    read -rp "Which users would you like to remove? (ctrl+d to quit): " remove_users_list
    sudo deluser $remove_users_list
    # read -rp "Would you like to remove more users? (y/n): " remove_users
done


