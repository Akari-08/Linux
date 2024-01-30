#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int main() {
    char *sources_list = "/etc/apt/sources.list";
    char *script_name = "your_script_name"; // replace with your actual script name

    // Check if running with root privileges
    if (geteuid() == 0) {
        fprintf(stderr, "Running as root. Exiting...\n");
        exit(1);
    }

    // Run apt update
    if (system("sudo apt update") == 0) {
        printf("apt update successful.\n");
    } else {
        printf("apt update failed. Fixing...\n");

        // Replace sources.list
        printf("Replacing sources.list\n");
        if (system("cp $HOME/your_script_name/baselining/sources.list /etc/apt/sources.list") != 0) {
            fprintf(stderr, "Failed to replace sources.list. Exiting...\n");
            exit(1);
        }

        // Open URL to download apt
        printf("Opening URL to download apt...\n");
        if (system("xdg-open https://packages.ubuntu.com/search?keywords=apt") != 0) {
            fprintf(stderr, "Failed to open URL. Exiting...\n");
            exit(1);
        }
    }

    return 0;
}
