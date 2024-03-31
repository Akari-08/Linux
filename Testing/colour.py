from colorama import Fore, Back, Style

# Text to display
text = "This text is colorful!"

# Print text in all foreground colors using f-strings
print(f"{Fore.BLACK}{text}{Style.RESET_ALL}")
print(f"{Fore.RED}{text}{Style.RESET_ALL}")
print(f"{Fore.GREEN}{text}{Style.RESET_ALL}")
print(f"{Fore.YELLOW}{text}{Style.RESET_ALL}")
print(f"{Fore.BLUE}{text}{Style.RESET_ALL}")
print(f"{Fore.MAGENTA}{text}{Style.RESET_ALL}")
print(f"{Fore.CYAN}{text}{Style.RESET_ALL}")
print(f"{Fore.WHITE}{text}{Style.RESET_ALL}")
print(f"{Fore.LIGHTBLACK_EX}{text}{Style.RESET_ALL}")
print(f"{Fore.LIGHTRED_EX}{text}{Style.RESET_ALL}")
print(f"{Fore.LIGHTGREEN_EX}{text}{Style.RESET_ALL}")
print(f"{Fore.LIGHTYELLOW_EX}{text}{Style.RESET_ALL}")
print(f"{Fore.LIGHTBLUE_EX}{text}{Style.RESET_ALL}")
print(f"{Fore.LIGHTMAGENTA_EX}{text}{Style.RESET_ALL}")
print(f"{Fore.LIGHTCYAN_EX}{text}{Style.RESET_ALL}")
print(f"{Fore.LIGHTWHITE_EX}{text}{Style.RESET_ALL}")

# Print text with all background colors using f-strings
print(f"{Back.BLACK}{text}{Style.RESET_ALL}")
print(f"{Back.RED}{text}{Style.RESET_ALL}")
print(f"{Back.GREEN}{text}{Style.RESET_ALL}")
print(f"{Back.YELLOW}{text}{Style.RESET_ALL}")
print(f"{Back.BLUE}{text}{Style.RESET_ALL}")
print(f"{Back.MAGENTA}{text}{Style.RESET_ALL}")
print(f"{Back.CYAN}{text}{Style.RESET_ALL}")
print(f"{Back.WHITE}{text}{Style.RESET_ALL}")
