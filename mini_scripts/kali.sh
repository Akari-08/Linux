#!/bin/bash

sudo apt update

sudo apt install ruby
gem install zsteg
sudo apt install git

# clone the repo
git clone https://github.com/sherlock-project/sherlock.git
# change the working directory to sherlock
cd sherlock
# install the requirements
python3 -m pip install -r requirements.txt

