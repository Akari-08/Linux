#!/bin/bash
source common.sh

# Navigate to your home directory
# TODO test this part
cd /home/$SUDO_USER

# Install necessary dependencies
sudo apt-get update
sudo apt-get install -y libmhash-dev libmcrypt-dev libjpeg-dev zlib1g-dev git build-essential cmake

# Clone the stegseek repository
git clone https://github.com/RickdeJager/stegseek.git

# Navigate into the stegseek directory
cd $HOME/stegseek

# Create a build directory
mkdir -p build

# Navigate into the build directory
cd build

# Run cmake to configure the build
cmake -DCMAKE_BUILD_TYPE=Release ..

# Build the stegseek executable
make

# Install stegseek
sudo make install

echo "Stegseek has been installed successfully."
echo "Successfully installed Stegseek" >> /home/"$SUDO_USER"/Linux/century/logging/apps.txt

separator

read -rp "Would you like to open an online steganography tool? (y/n): " open_online
if [ "$open_online" == "y" ]; then
    echo "Opening online decoder..."
    xdg-open "https://stylesuxx.github.io/steganography/"
fi

# Done

