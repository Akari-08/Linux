#!/bin/bash

mkdir -p ~/scripts && echo '#!/bin/bash

# Navigate to your home directory
cd $HOME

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

echo "Stegseek has been installed successfully."' | sudo tee ~/scripts/stegseek.sh
bash ~/scripts/stegseek.sh

# Done

