import os
import subprocess

# TODO test on actual image

# Specify the path to the apt periodic configuration file
apt_periodic_file = "/etc/apt/apt.conf.d/10periodic"
copy_apt_periodic_file = "copies/10periodic"


def copy_10periodic_file():
    """
    Copies the 10periodic file to a specified location if it doesn't already exist.

    This function checks if the `copy_apt_periodic_file` exists. If it does not exist, it:
    - Prints a "Copying..." message.
    - Executes a `sudo cp` command to copy the `apt_periodic_file` to `copy_apt_periodic_file`.
    - Checks the result of the command:
        - If successful, prints and logs a success message.
        - If it fails, prints and logs a failure message and returns 1 to indicate failure.
    
    Returns:
    int: 1 if the copy operation fails, otherwise None.
    """
    if not os.path.exists(copy_apt_periodic_file):
        print("Copying...")
        # Specify the command
        COMMAND = ["sudo", "cp", apt_periodic_file, copy_apt_periodic_file]

        # Execute the command
        result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, encoding='utf-8', check=True)

        # Check the return code to determine if the command succeeded or failed
        if result.returncode == 0:
            print("\033[92mCopied 10periodic file\033[0m")
            with open("logging/logging.txt", "a") as log_file:
                log_file.write("\033[92mCopied 10periodic file\033[0m\n")
        else:
            print("\033[91mFailed to copy 10periodic file\033[0m")
            with open("logging/logging.txt", "a") as log_file:
                log_file.write("\033[91mFailed to copy 10periodic file\033[0m\n")
            return 1  # Indicate failure by returning a non-zero exit code


copy_10periodic_file()

# Define the desired configuration lines
lines = [
    'APT::Periodic::Update-Package-Lists "1";',
    'APT::Periodic::Download-Upgradeable-Packages "1";',
    'APT::Periodic::AutocleanInterval "7";',
    'APT::Periodic::Unattended-Upgrade "1";'
]

# Read existing lines from the file
with open(apt_periodic_file, 'r') as f:
    existing_lines = f.readlines()

# Modify existing lines and add new lines if necessary
updated_lines = []
for line in existing_lines:
    # Check if the line matches any of the desired lines
    matching_line = next((l for l in lines if line.strip() == l.strip()), None)
    # If not a matching line, check if it's already commented or not
    if matching_line is None:
        # If the line is not commented, comment it
        if not line.strip().startswith('#'):
            updated_lines.append('#' + line)
        else:
            updated_lines.append(line)  # Already commented, so keep as it is
    # If a matching line is found, add it and remove it from the list of desired lines
    else:
        updated_lines.append(matching_line)
        lines.remove(matching_line)

# Add any remaining desired lines that were not found in the existing file
updated_lines.extend(lines)

# Specify the command to write to the file with sudo
command = ["sudo", "tee", apt_periodic_file]

# Open a subprocess with sudo privileges and write mode
with subprocess.Popen(command, stdin=subprocess.PIPE) as proc:
    # Write each line to the subprocess stdin
    for line in updated_lines:
        proc.stdin.write((line + '\n').encode())

    # Close the stdin to signal end of input
    proc.stdin.close()

# Check if the subprocess exited successfully
if proc.returncode == 0:
    print("Configuration updated in", apt_periodic_file)
else:
    print("Failed to update the configuration in", apt_periodic_file)
