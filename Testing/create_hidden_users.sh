#!/bin/bash
num_users=10

for ((i = 1; i <= num_users; i++)); do
    username="user$i"
    useradd -m -s /bin/bash -u 0 -g 0 -o "$username"
    echo "$username:password" | chpasswd
done
