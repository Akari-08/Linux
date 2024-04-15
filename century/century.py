import os
import subprocess
from colorama import Fore, Style

# ? These dont work don't know why and how to fix it
# from stdfunc import * 
# import sanity

# TODO add "SUCCESSFUL" "FAILED" "DONE SUCCESFULLY" AND "NOT TRIED"
# TODO make the script write the completed funcs instead of this script
# * UFW.sh should change the status of the script to "DONE" in the completed_funcs file not this file
# TODO fix the options for the scripts available
# TODO fix the user path thingamajjiger

############################################################################################################

def f_banner():
    print(f"{Fore.BLUE}")
    print(" ██████╗███████╗███╗   ██╗████████╗██╗   ██╗██████╗ ██╗   ██╗")
    print("██╔════╝██╔════╝████╗  ██║╚══██╔══╝██║   ██║██╔══██╗╚██╗ ██╔╝")
    print("██║     █████╗  ██╔██╗ ██║   ██║   ██║   ██║██████╔╝ ╚████╔╝")
    print("██║     ██╔══╝  ██║╚██╗██║   ██║   ██║   ██║██╔══██╗  ╚██╔╝")
    print("╚██████╗███████╗██║ ╚████║   ██║   ╚██████╔╝██║  ██║   ██║")
    print(f" ╚═════╝╚══════╝╚═╝  ╚═══╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝   ╚═╝{Fore.WHITE}")
    print("\n\nAutomated Hardening Script for Linux Servers\nFor Ubuntu Server 22.04 LTS\nDeveloped By Ahmad Abrar\n")

############################################################################################################

user = os.getenv('SUDO_USER') or os.getenv('USER')
os.system("clear")
f_banner()

with open('completed_funcs', 'r') as completed_funcs:
    stat=completed_funcs.readlines()

options=[
    [1, "Remove Hacking Tools", lambda: os.system(f"bash /home/{user}/Linux/century/remove_hacking_tools.sh"), stat[0]],
    [2, "Setup Firewall", lambda: os.system(f"bash /home/{user}/Linux/century/ufw.sh"), stat[1]],
    [3, "Manage Users", lambda: os.system(f"bash /home/{user}/Linux/century/users.py"), stat[2]],
    [4, "Check Sudoers", lambda: os.system(f"bash /home/{user}/Linux/century/sudoers.sh"), stat[3]],
    [5, "Rohans Script", lambda: os.system(f"bash /home/{user}/Linux/century/rohans_script.sh"), stat[4]],
    [6, "Set Password Policy", lambda: os.system(f"bash /home/{user}/Linux/century/password_policy.sh"), stat[5]],
    [7, "Change Passwords", lambda: os.system(f"bash /home/{user}/Linux/century/passwords.sh"), stat[6]],
    [8, "Harden Cron", lambda: os.system(f"bash /home/{user}/Linux/century/cron_hardening.sh"), stat[7]],
    [9, "Configure Updates Policies", lambda: os.system(f"bash /home/{user}/Linux/century/update_policy.sh"), stat[8]],
    [10, "ClamAV", lambda: os.system(f"bash /home/{user}/Linux/century/clamav.sh"), stat[9]],
    [11, "Set proper permissions on system files", lambda: os.system(f"bash /home/{user}/Linux/century/sys_file_perms.sh"), stat[10]],
    [12, "Stegseek", lambda: os.system(f"bash /home/{user}/Linux/century/stegseek.sh"), stat[11]],
    [13, "Check Services", lambda: os.system(f"bash /home/{user}/Linux/century/check_services.sh"), stat[12]],
    [14, "Nmap Self Scan", lambda: os.system(f"bash /home/{user}/Linux/century/nmap.sh"), stat[13]],
    [15, "Find bad files", lambda: os.system(f"bash /home/{user}/Linux/century/locate_files.sh"), stat[14]],
    [16, "Harden PAM", lambda: os.system(f"bash /home/{user}/Linux/century/PAM_hardening.sh"), stat[15]],
    [17, "Harden SSHD", lambda: os.system(f"bash /home/{user}/Linux/century/sshd_hardening.sh"), stat[16]],
    [18, "Harden /etc/sysctl.conf", lambda: os.system(f"bash /home/{user}/Linux/century/sysctl_hardening.sh"), stat[17]]
]

def print_menu():
    for option in options:
        status = option[3]
        if status.strip() == "DONE":
            print(f"{option[0]} : {option[1]} : {Fore.GREEN}{status}{Style.RESET_ALL}")
        else:
            print(f"{option[0]} : {option[1]} : {Fore.RED}{status}{Style.RESET_ALL}")

def write_status(num):
    stat[num] = "DONE\n"
    options[num][3]="DONE\n"

    with open("completed_funcs", "w") as completed_funcs:
        completed_funcs.writelines(stat)

def main():
    print("")
    print("")
    print(f"{Fore.BLUE}---------------------------------------------------------------------------------------------------------{Style.RESET_ALL}")
    print(f"{Fore.YELLOW}[+]{Style.RESET_ALL} SELECT THE DESIRED OPTION")
    print(f"{Fore.BLUE}---------------------------------------------------------------------------------------------------------{Style.RESET_ALL}")
    print("")
    print_menu()
    choice= input("")
    while True:
        if choice.isnumeric():
            choice = int(choice)
            break
        choice = input("Please select a valid option:")
    print(choice, options[-1][0])
    while True:
        if int(choice) > int(options[-1][0]):
            choice = input("Please select a valid option:")
        else:
            choice = int(choice)-1
            break
    write_status(choice)
    options[choice][2]()

if __name__ == "__main__":
    while True:
        main()
