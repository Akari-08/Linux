#!/bin/bash

# Update the package list
sudo apt update

# Install necessary packages: plocate
sudo apt install plocate

# Navigate to the home directory
cd $HOME

# Create a directory named "files" if it doesn't exist
sudo mkdir -p files

# Navigate into the "files" directory
cd files

# Update the locate database
sudo updatedb

# Find files and put them in the files that they belong

# Locate and save files with .txt extension
sudo locate --regex '\.txt$' | sudo tee txt.txt > /dev/null

# Locate and save files with .sh extension
sudo locate --regex '\.sh$' | sudo tee sh.txt > /dev/null

# Locate and save files with .py extension
sudo locate --regex '\.py$' | sudo tee py.txt > /dev/null

# Locate and save files with .obj extension
sudo locate --regex '\.obj$' | sudo tee obj.txt > /dev/null

# Locate and save files with .mp3 extension
sudo locate --regex '\.mp3$' | sudo tee mp3.txt > /dev/null

# Locate and save files with .mp4 extension
sudo locate --regex '\.mp4$' | sudo tee mp4.txt > /dev/null

# Locate and save files with .png extension
sudo locate --regex '\.png$' | sudo tee png.txt > /dev/null

# Locate and save files with .jpg extension
sudo locate --regex '\.jpg$' | sudo tee jpg.txt > /dev/null

# Locate and save files with .mov extension
sudo locate --regex '\.mov$' | sudo tee mov.txt > /dev/null

# Locate and save files with .gif extension
sudo locate --regex '\.gif$' | sudo tee gif.txt > /dev/null

# Locate and save files with .zip extension
sudo locate --regex '\.zip$' | sudo tee zip.txt > /dev/null

# Locate and save files with .mpeg extension
sudo locate --regex '\.mpeg$' | sudo tee mpeg.txt > /dev/null

# Locate and save files with .pdf extension
sudo locate --regex '\.pdf$' | sudo tee pdf.txt > /dev/null

# Locate and save files with .docx extension
sudo locate --regex '\.docx$' | sudo tee docx.txt > /dev/null

# Locate and save files with .xlsx extension
sudo locate --regex '\.xlsx$' | sudo tee xlsx.txt > /dev/null

# Locate and save files with .pptx extension
sudo locate --regex '\.pptx$' | sudo tee pptx.txt > /dev/null

# Locate and save files with .conf extension
sudo locate --regex '\.conf$' | sudo tee conf.txt > /dev/null

# Display the number of files in each category

echo 'Number of files in conf.txt:'
cat conf.txt | wc -l

echo 'Number of files in docx.txt:'
cat docx.txt | wc -l

echo 'Number of files in gif.txt:'
cat gif.txt | wc -l

echo 'Number of files in jpg.txt:'
cat jpg.txt | wc -l

echo 'Number of files in mp3.txt:'
cat mp3.txt | wc -l

echo 'Number of files in mp4.txt:'
cat mp4.txt | wc -l

echo 'Number of files in mov.txt:'
cat mov.txt | wc -l

echo 'Number of files in mpeg.txt:'
cat mpeg.txt | wc -l

echo 'Number of files in obj.txt:'
cat obj.txt | wc -l

echo 'Number of files in pdf.txt:'
cat pdf.txt | wc -l

echo 'Number of files in png.txt:'
cat png.txt | wc -l

echo 'Number of files in pptx.txt:'
cat pptx.txt | wc -l

echo 'Number of files in py.txt:'
cat py.txt | wc -l

echo 'Number of files in sh.txt:'
cat sh.txt | wc -l

echo 'Number of files in txt.txt:'
cat txt.txt | wc -l

echo 'Number of files in xlsx.txt:'
cat xlsx.txt | wc -l

echo 'Number of files in zip.txt:'
cat zip.txt | wc -l

# Display a summary of the total number of files

total_files=$(cat conf.txt docx.txt gif.txt jpg.txt mp3.txt mp4.txt mov.txt mpeg.txt obj.txt pdf.txt png.txt pptx.txt txt.txt xlsx.txt zip.txt sh.txt py.txt| wc -l)

echo "Total number of files: $total_files"

# Done
