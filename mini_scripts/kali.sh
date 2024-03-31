#!/bin/bash

sudo apt update

sudo apt install ruby
gem install zsteg
sudo apt install wordlist
sudo apt install git
sudo apt install hashcat
sudo apt install libimage-exiftool-perl
sudo apt install steghide

#unzip the Rockyou.txt file
sudo gzip -d /usr/share/wordlists/rockyou.txt.gz

# clone the repo
git clone https://github.com/sherlock-project/sherlock.git
# change the working directory to Sherlock
cd sherlock
# install the requirements
python3 -m pip install -r requirements.txt

