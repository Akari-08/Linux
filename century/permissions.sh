#!/bin/bash

# files
# - /etc/passwd
# - /etc/passwd-
# - /etc/shadow
# - /etc/shadow-
# - /etc/group
# - /etc/group-
# - /etc/gshadow
# - /etc/gshadow-
# - /etc/gshadow.d
# - /etc/gshadow.d/

# directories
# - /etc/sudoers.d
# - /etc/sudoers.d/
# - /etc/sudoers
# - /etc/sudoers-

chmod 644 /etc/passwd
chmod 600 /etc/passwd-
chmod 640 /etc/shadow
chmod 600 /etc/shadow-
chmod 644 /etc/group
chmod 600 /etc/group-
chmod 640 /etc/gshadow
chmod 600 /etc/gshadow-
chmod 750 /etc/gshadow.d
chmod 750 /etc/gshadow.d/
chmod 750 /etc/sudoers.d
chmod 750 /etc/sudoers.d/
chmod 440 /etc/sudoers
chmod 440 /etc/sudoers-
chmod 600 /etc/group-
chmod 750 /etc/gshadow.d/
chmod 750 /etc/gshadow.d
chmod 640 /etc/gshadow
chmod 600 /etc/gshadow-
chmod 750 /etc/sudoers.d
chmod 750 /etc/sudoers.d/
chmod 440 /etc/sudoers
chmod 440 /etc/sudoers-

chattr -i /etc/passwd
chattr -i /etc/passwd-
chattr -i /etc/shadow
chattr -i /etc/shadow-
chattr -i /etc/group
chattr -i /etc/group-
chattr -i /etc/gshadow
chattr -i /etc/gshadow-
chattr -i /etc/gshadow.d
chattr -i /etc/gshadow.d/
chattr -i /etc/sudoers.d
chattr -i /etc/sudoers.d/
chattr -i /etc/sudoers
chattr -i /etc/sudoers-
chattr -i /etc/group-
chattr -i /etc/gshadow.d/
chattr -i /etc/gshadow.d
chattr -i /etc/gshadow
chattr -i /etc/gshadow-
chattr -i /etc/sudoers.d
chattr -i /etc/sudoers.d/
chattr -i /etc/sudoers
chattr -i /etc/sudoers-

exit 0
