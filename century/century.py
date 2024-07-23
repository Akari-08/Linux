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
    print("")
    print("")
    print(f"{Fore.BLUE}---------------------------------------------------------------------------------------------------------{Style.RESET_ALL}")
    print(f"{Fore.YELLOW}[+]{Style.RESET_ALL} SELECT THE DESIRED OPTION")
    print(f"{Fore.BLUE}---------------------------------------------------------------------------------------------------------{Style.RESET_ALL}")
    print("")


############################################################################################################


def print_menu():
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


# Function to write the status to the complete file
def write_status(num, status):
    stat[num] = f"{status}\n"
    options[num][3] = f"{status}\n"

    with open("status.txt", "w") as completed_funcs:
        completed_funcs.writelines(stat)


############################################################################################################


# Function to execute the selected option
def execute_option(choice):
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

    options = [
    [1, "Remove Hacking Tools", lambda: os.system("bash " + f"$HOME/Linux/century/remove_hacking_tools.sh"), stat[0]],
    [2, "Setup Firewall", lambda: os.system("bash " + f"$HOME/Linux/century/ufw.sh"), stat[1]],
    [3, "Manage Users", lambda: os.system("bash " + f"$HOME/Linux/century/users.py"), stat[2]],
    [4, "Check Sudoers", lambda: os.system("bash " + f"$HOME/Linux/century/sudoers.sh"), stat[3]],
    [5, "Rohans Script", lambda: os.system("bash " + f"$HOME/Linux/century/rohans_script.sh"), stat[4]],
    [6, "Set Password Policy", lambda: os.system("bash " + f"$HOME/Linux/century/password_policy.sh"), stat[5]],
    [7, "Change Passwords", lambda: os.system("bash " + f"$HOME/Linux/century/passwords.sh"), stat[6]],
    [8, "Harden Cron", lambda: os.system("bash " + f"$HOME/Linux/century/cron_hardening.sh"), stat[7]],
    [9, "Configure Updates Policies", lambda: os.system("bash " + f"$HOME/Linux/century/update_policy.sh"), stat[8]],
    [10, "ClamAV", lambda: os.system("bash " + f"$HOME/Linux/century/clamav.sh"), stat[9]],
    [11, "Set proper permissions on system files", lambda: os.system("bash " + f"$HOME/Linux/century/sys_file_perms.sh"), stat[10]],
    [12, "Stegseek", lambda: os.system("bash " + f"$HOME/Linux/century/stegseek.sh"), stat[11]],
    [13, "Check Services", lambda: os.system("bash " + f"$HOME/Linux/century/check_services.sh"), stat[12]],
    [14, "Nmap Self Scan", lambda: os.system("bash " + f"$HOME/Linux/century/nmap.sh"), stat[13]],
    [15, "Find bad files", lambda: os.system("bash " + f"$HOME/Linux/century/locate_files.sh"), stat[14]],
    [16, "Harden PAM", lambda: os.system("bash " + f"$HOME/Linux/century/PAM_hardening.sh"), stat[15]],
    [17, "Harden SSHD", lambda: os.system("bash " + f"$HOME/Linux/century/sshd_hardening.sh"), stat[16]],
    [18, "Harden /etc/sysctl.conf", lambda: os.system("bash " + f"$HOME/Linux/century/sysctl_hardening.sh"), stat[17]]
    ]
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
