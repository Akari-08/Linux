import os
import subprocess
from colorama import Fore, Style
import sys

# ? These dont work don't know why and how to fix it
# from stdfunc import *
# import sanity

# * TODO add "SUCCESSFUL" "FAILED" AND "NOT TRIED"
# TODO make the script write the completed funcs instead of this script
# ? UFW.sh should change the status of the script to "DONE" in the completed_funcs file not this file
# 0 = Success
# 1 = Failure
# 2 = not tried
# TODO fix the options for the scripts available
# TODO fix the user path thingamajjiger

# TODO Error function for shell -

############################################################################################################


def c1_banner():
    """
    Prints a stylized banner for the Automated Hardening Script.

    This function prints a decorative banner in blue color using ASCII art. It includes the following text:
    - "Automated Hardening Script for Linux Servers"
    - "For Ubuntu Server 22.04 LTS"
    - "Developed By Ahmad Abrar"

    The banner is printed in blue, and the text color is reset to white after printing.
    """
    print(f"{Fore.BLUE}")
    print(" ██████╗███████╗███╗   ██╗████████╗██╗   ██╗██████╗ ██╗   ██╗")
    print("██╔════╝██╔════╝████╗  ██║╚══██╔══╝██║   ██║██╔══██╗╚██╗ ██╔╝")
    print("██║     █████╗  ██╔██╗ ██║   ██║   ██║   ██║██████╔╝ ╚████╔╝")
    print("██║     ██╔══╝  ██║╚██╗██║   ██║   ██║   ██║██╔══██╗  ╚██╔╝")
    print("╚██████╗███████╗██║ ╚████║   ██║   ╚██████╔╝██║  ██║   ██║")
    print(f" ╚═════╝╚══════╝╚═╝  ╚═══╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝   ╚═╝{Fore.WHITE}")
    print("\n\nAutomated Hardening Script for Linux Servers\nFor Ubuntu Server 22.04 LTS\nDeveloped By Ahmad Abrar\n")


############################################################################################################


def c2_banner():
    """
    Prints a decorative banner for selecting options.

    This function prints a decorative banner with empty lines before and after the banner content. 
    The banner includes horizontal lines in blue color and a prompt message in yellow color.
    The text color is reset after printing each line.
    """
    print("")
    print(f"{Fore.BLUE}---------------------------------------------------------------------------------------------------------{Style.RESET_ALL}")
    print(f"{Fore.YELLOW}[+]{Style.RESET_ALL} SELECT THE DESIRED OPTION")
    print(f"{Fore.BLUE}---------------------------------------------------------------------------------------------------------{Style.RESET_ALL}")
    print("")


############################################################################################################


def print_menu():
    """
    Prints a menu with options and their status.

    This function iterates through a list of options, each containing:
    - An identifier for the option.
    - A description of the option.
    - A status code indicating the result (as a string).

    Depending on the status code:
    - "0" is displayed in green as "Successful".
    - "1" is displayed in red as "Failed".
    - "2" is displayed in white as "Not Tried".
    - Any other status code is displayed in yellow as "Invalid Status".
    """
    for option in options:
        status = option[3].strip()
        if status == "0":
            print(f"{option[0]} : {option[1]} : {Fore.GREEN}Successful{Style.RESET_ALL}")
        elif status == "1":
            print(f"{option[0]} : {option[1]} : {Fore.RED}Failed{Style.RESET_ALL}")
        elif status == "2":
            print(f"{option[0]} : {option[1]} : {Fore.WHITE}Not Tried{Style.RESET_ALL}")
        else:
            print(f"{option[0]} : {option[1]} : {Fore.YELLOW}Invalid Status{Style.RESET_ALL}")


############################################################################################################


def write_status(num, status):
    """
    Updates the status of an option and writes the updated status to a file.

    This function updates the status of a specified option both in memory and in a file.
    
    Args:
    num (int): The index of the option to update.
    status (str): The new status to assign to the option.

    The function performs the following actions:
    - Updates the status of the specified option in the 'stat' list.
    - Updates the status of the specified option in the 'options' list.
    - Writes the updated 'stat' list to the 'status.txt' file.
    """
    stat[num] = f"{status}\n"
    options[num][3] = f"{status}\n"

    with open("status.txt", "w") as status_file:
        status_file.writelines(stat)


############################################################################################################


def execute_option(choice):
    """
    Executes a specified option and updates its status based on the result.

    This function executes a command associated with the chosen option using `subprocess.run`. 
    It then updates the status of the option based on the return code of the command:
    - "0" for success.
    - "1" for failure.
    - "2" if an exception occurs during execution.

    Args:
    choice (int): The index of the option to execute.
    """
    try:
        result = subprocess.run(options[choice][2], check=False)
        if result.returncode == 0:
            write_status(choice, 0)
        else:
            write_status(choice, 1)
    except Exception as e:
        print(f"An error occurred: {str(e)}")
        write_status(choice, 2)


############################################################################################################


def main():
    """
    Main function to display the menu, take user input, and execute the selected option.

    This function performs the following actions:
    - Clears the terminal screen (commented out for now).
    - Prints the primary and secondary banners.
    - Displays the menu with available options.
    - Prompts the user to enter an option number or 'q' to quit.

    Depending on the user input:
    - If 'q' or 'Q' is entered, the script exits.
    - If a valid option number is entered, the corresponding option is executed.
    - If an invalid option number or input is entered, an error message is displayed.
    """
#   os.system("clear") skipcq: PY-W0069
    c1_banner()
    c2_banner()
    print_menu()
    choice = input("Enter the option number to execute (or 'q' to quit): ")
    if choice.lower() == 'q':
        sys.exit()
    try:
        choice = int(choice)
        if choice < 1 or choice > len(options):
            print("Invalid option number. Please try again.")
            return
        execute_option(choice - 1)
    except ValueError:
        print("Invalid input. Please enter a valid option number.")


############################################################################################################


if __name__ == "__main__":
    user = os.getenv('SUDO_USER') or os.getenv('USER')

    with open('status.txt', 'r') as completed_funcs:
        stat = completed_funcs.readlines()
    
    base_dir = os.path.expanduser("~/Linux/century/")
    
    options = [
    [1, "Remove Hacking Tools", lambda: subprocess.run(["bash", base_dir + "remove_hacking_tools.sh"], check=True), stat[0]],
    [2, "Setup Firewall", lambda: subprocess.run(["bash", base_dir + "ufw.sh"], check=True), stat[1]],
    [3, "Manage Users", lambda: subprocess.run(["bash", base_dir + "users.py"], check=True), stat[2]],
    [4, "Check Sudoers", lambda: subprocess.run(["bash", base_dir + "sudoers.sh"], check=True), stat[3]],
    [5, "Rohans Script", lambda: subprocess.run(["bash", base_dir + "rohans_script.sh"], check=True), stat[4]],
    [6, "Set Password Policy", lambda: subprocess.run(["bash", base_dir + "password_policy.sh"], check=True), stat[5]],
    [7, "Change Passwords", lambda: subprocess.run(["bash", base_dir + "passwords.sh"], check=True), stat[6]],
    [8, "Harden Cron", lambda: subprocess.run(["bash", base_dir + "cron_hardening.sh"], check=True), stat[7]],
    [9, "Configure Updates Policies", lambda: subprocess.run(["bash", base_dir + "update_policy.sh"], check=True), stat[8]],
    [10, "ClamAV", lambda: subprocess.run(["bash", base_dir + "clamav.sh"], check=True), stat[9]],
    [11, "Set proper permissions on system files", lambda: subprocess.run(["bash", base_dir + "sys_file_perms.sh"], check=True), stat[10]],
    [12, "Stegseek", lambda: subprocess.run(["bash", base_dir + "stegseek.sh"], check=True), stat[11]],
    [13, "Check Services", lambda: subprocess.run(["bash", base_dir + "check_services.sh"], check=True), stat[12]],
    [14, "Nmap Self Scan", lambda: subprocess.run(["bash", base_dir + "nmap.sh"], check=True), stat[13]],
    [15, "Find bad files", lambda: subprocess.run(["bash", base_dir + "locate_files.sh"], check=True), stat[14]],
    [16, "Harden PAM", lambda: subprocess.run(["bash", base_dir + "PAM_hardening.sh"], check=True), stat[15]],
    [17, "Harden SSHD", lambda: subprocess.run(["bash", base_dir + "sshd_hardening.sh"], check=True), stat[16]],
    [18, "Harden /etc/sysctl.conf", lambda: subprocess.run(["bash", base_dir + "sysctl_hardening.sh"], check=True), stat[17]]
    ]
    # options = [
    # [1, "Remove Hacking Tools", lambda: os.system("bash " + "$HOME/Linux/century/remove_hacking_tools.sh"), stat[0]],
    # [2, "Setup Firewall", lambda: os.system("bash " + "$HOME/Linux/century/ufw.sh"), stat[1]],
    # [3, "Manage Users", lambda: os.system("bash " + "$HOME/Linux/century/users.py"), stat[2]],
    # [4, "Check Sudoers", lambda: os.system("bash " + "$HOME/Linux/century/sudoers.sh"), stat[3]],
    # [5, "Rohans Script", lambda: os.system("bash " + "$HOME/Linux/century/rohans_script.sh"), stat[4]],
    # [6, "Set Password Policy", lambda: os.system("bash " + "$HOME/Linux/century/password_policy.sh"), stat[5]],
    # [7, "Change Passwords", lambda: os.system("bash " + "$HOME/Linux/century/passwords.sh"), stat[6]],
    # [8, "Harden Cron", lambda: os.system("bash " + "$HOME/Linux/century/cron_hardening.sh"), stat[7]],
    # [9, "Configure Updates Policies", lambda: os.system("bash " + "$HOME/Linux/century/update_policy.sh"), stat[8]],
    # [10, "ClamAV", lambda: os.system("bash " + "$HOME/Linux/century/clamav.sh"), stat[9]],
    # [11, "Set proper permissions on system files", lambda: os.system("bash " + "$HOME/Linux/century/sys_file_perms.sh"), stat[10]],
    # [12, "Stegseek", lambda: os.system("bash " + "$HOME/Linux/century/stegseek.sh"), stat[11]],
    # [13, "Check Services", lambda: os.system("bash " + "$HOME/Linux/century/check_services.sh"), stat[12]],
    # [14, "Nmap Self Scan", lambda: os.system("bash " + "$HOME/Linux/century/nmap.sh"), stat[13]],
    # [15, "Find bad files", lambda: os.system("bash " + "$HOME/Linux/century/locate_files.sh"), stat[14]],
    # [16, "Harden PAM", lambda: os.system("bash " + "$HOME/Linux/century/PAM_hardening.sh"), stat[15]],
    # [17, "Harden SSHD", lambda: os.system("bash " + "$HOME/Linux/century/sshd_hardening.sh"), stat[16]],
    # [18, "Harden /etc/sysctl.conf", lambda: os.system("bash " + "$HOME/Linux/century/sysctl_hardening.sh"), stat[17]]
    # ]
    # options = [ skipcq: PY-W0069
    # [1, "Remove Hacking Tools", lambda: os.system(f"bash /home/{user}/Linux/century/remove_hacking_tools.sh"), stat[0]],
    # [2, "Setup Firewall", lambda: os.system(f"bash /home/{user}/Linux/century/ufw.sh"), stat[1]],
    # [3, "Manage Users", lambda: os.system(f"bash /home/{user}/Linux/century/users.py"), stat[2]],
    # [4, "Check Sudoers", lambda: os.system(f"bash /home/{user}/Linux/century/sudoers.sh"), stat[3]],
    # [5, "Rohans Script", lambda: os.system(f"bash /home/{user}/Linux/century/rohans_script.sh"), stat[4]],
    # [6, "Set Password Policy", lambda: os.system(f"bash /home/{user}/Linux/century/password_policy.sh"), stat[5]],
    # [7, "Change Passwords", lambda: os.system(f"bash /home/{user}/Linux/century/passwords.sh"), stat[6]],
    # [8, "Harden Cron", lambda: os.system(f"bash /home/{user}/Linux/century/cron_hardening.sh"), stat[7]],
    # [9, "Configure Updates Policies", lambda: os.system(f"bash /home/{user}/Linux/century/update_policy.sh"), stat[8]],
    # [10, "ClamAV", lambda: os.system(f"bash /home/{user}/Linux/century/clamav.sh"), stat[9]],
    # [11, "Set proper permissions on system files", lambda: os.system(f"bash /home/{user}/Linux/century/sys_file_perms.sh"), stat[10]],
    # [12, "Stegseek", lambda: os.system(f"bash /home/{user}/Linux/century/stegseek.sh"), stat[11]],
    # [13, "Check Services", lambda: os.system(f"bash /home/{user}/Linux/century/check_services.sh"), stat[12]],
    # [14, "Nmap Self Scan", lambda: os.system(f"bash /home/{user}/Linux/century/nmap.sh"), stat[13]],
    # [15, "Find bad files", lambda: os.system(f"bash /home/{user}/Linux/century/locate_files.sh"), stat[14]],
    # [16, "Harden PAM", lambda: os.system(f"bash /home/{user}/Linux/century/PAM_hardening.sh"), stat[15]],
    # [17, "Harden SSHD", lambda: os.system(f"bash /home/{user}/Linux/century/sshd_hardening.sh"), stat[16]],
    # [18, "Harden /etc/sysctl.conf", lambda: os.system(f"bash /home/{user}/Linux/century/sysctl_hardening.sh"), stat[17]]
    # ]

    while True:
        main()
