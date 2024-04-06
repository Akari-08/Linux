import os
import subprocess
from colorama import Fore, Style

# Script works just need to add stuff to it

# test 3

# ? These dont work don't know why and how to fix it
# from stdfunc import * 
# import sanity

# TODO add "SUCCESSFUL" "FAILED" "DONE SUCCESFULLY" AND "NOT TRIED"
# TODO make the script wertie the completed funcs instead of this script
# TODO fix the options for the scripts available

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

os.system("clear")
f_banner()

with open('completed_funcs', 'r') as completed_funcs:
    stat=completed_funcs.readlines()

options=[
    [1, "Remove Hacking Tools", lambda: os.system("bash /home/$SUDO_USER/Linux/century/remove_hacking_tools.sh"), stat[0]],
    [2, "Setup Firewall", lambda: os.system("bash /home/$SUDO_USER/Linux/century/firewall.sh"), stat[1]],
    [3, "Manage Users", lambda: os.system("python3 /home/$SUDO_USER/Linux/century/manage_users.py"), stat[2]],
    [4, "Check Sudoers", lambda: os.system("bash /home/$SUDO_USER/Linux/century/check_sudoers.sh"), stat[3]],
    [5, "Check groups", lambda: os.system("bash /home/$SUDO_USER/Linux/century/check_groups.sh"), stat[4]],
    [6, "Set Password Policy", lambda: os.system("bash /home/$SUDO_USER/Linux/century/password_policy.sh"), stat[5]],
    [7, "Change Passwords", lambda: os.system("bash /home/$SUDO_USER/Linux/century/change_passwords.sh"), stat[6]],
    [8, "Harden Cron", lambda: os.system("bash /home/$SUDO_USER/Linux/century/cron_hardening.sh"), stat[7]],
    [9, "Configure Updates Policies", lambda: os.system("bash /home/$SUDO_USER/Linux/century/update_policy.sh"), stat[8]],
    [10, "Updates OS", lambda: os.system("bash /home/$SUDO_USER/Linux/century/update_os.sh"), stat[9]],
    [11, "Set proper permissions on system files", lambda: os.system("bash /home/$SUDO_USER/Linux/century/sys_file_perms.sh"), stat[10]],
    [12, "Configure Sudoers file", lambda: os.system("bash /home/$SUDO_USER/Linux/century/update_os.sh"), stat[11]],
    [13, "Check Services", lambda: os.system("bash /home/$SUDO_USER/Linux/century/check_services.sh"), stat[12]],
    [14, "Nmap Self Scan", lambda: os.system("bash /home/$SUDO_USER/Linux/century/self_scan.sh"), stat[13]],
    [15, "Find bad files", lambda: os.system("bash /home/$SUDO_USER/Linux/century/find_files.sh"), stat[14]],
    [16, "Harden PAM", lambda: os.system("bash /home/$SUDO_USER/Linux/century/PAM_hardening.sh"), stat[15]],
    [17, "Harden SSHD", lambda: os.system("bash /home/$SUDO_USER/Linux/century/sshd_hardening.sh"), stat[16]],
    [18, "Harden /etc/sysctl.conf", lambda: os.system("bash /home/$SUDO_USER/Linux/century/sysctl_hardening.sh"), stat[17]]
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
