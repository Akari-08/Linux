#!/bin/bash

echo "All groups with a UID above 1000:"
sudo awk -F: '$3 > 1000 && $1 != "nogroup" {print}' /etc/group

