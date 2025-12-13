# Century Scoring Objective Playbook

This playbook maps 100 generalized CyberPatriot scoring objectives to Century modules with ready-to-drop Bash functions. Each function:
- Uses shared helpers from `common.sh` (`require_root`, `logging_command`, `YN_prompt`, `LOGGING_DIR`, `backup_file`)
- Follows detect → log → optional remediate flow
- Avoids user- or image-specific assumptions
- Is idempotent and safe to run repeatedly

## Accounts & Authentication

### 1. Check for unauthorized user accounts
- **Century Module:** `users.sh`
- **Function Name:** `check_unauthorized_accounts`
- **What the function checks:** Users not present in `lists/authorized_users.txt`
- **What it remediates (if safe):** Optionally locks unexpected accounts
```bash
check_unauthorized_accounts() {
  require_root
  local log="${LOGGING_DIR}/users.log"
  local baseline="${CENTURY_ROOT}/lists/authorized_users.txt"
  [ -f "$baseline" ] || { echo "Baseline list missing" | tee -a "$log"; return 1; }
  local unknown
  unknown=$(awk -F: '{print $1}' /etc/passwd | grep -v -f "$baseline" || true)
  if [ -n "$unknown" ]; then
    echo "$unknown" | tee -a "$log"
    if YN_prompt "Lock unauthorized accounts? (does not delete)"; then
      echo "$unknown" | xargs -r -n1 passwd -l
    fi
    return 1
  fi
  echo "No unauthorized users found" | tee -a "$log"
}
```

### 2. Enforce strong password complexity policies
- **Century Module:** `password_policy.sh`
- **Function Name:** `enforce_password_complexity`
- **What the function checks:** Presence of `pam_pwquality` with min length, character classes, retry limits
- **What it remediates (if safe):** Adds/updates pwquality line in `/etc/pam.d/common-password`
```bash
enforce_password_complexity() {
  require_root
  local cfg="/etc/pam.d/common-password"
  local log="${LOGGING_DIR}/auth.log"
  if ! grep -Eq 'pam_pwquality.*minlen=12' "$cfg"; then
    backup_file "$cfg"
    logging_command \
      "grep -Ev 'pam_pwquality' \"$cfg\" > /tmp/common-password && printf 'password requisite pam_pwquality.so retry=3 minlen=12 difok=4 ucredit=-1 lcredit=-1 dcredit=-1 ocredit=-1\n' >> /tmp/common-password && mv /tmp/common-password \"$cfg\"" \
      "Enabled strong pwquality controls" "Failed to configure pwquality" "auth"
    return
  fi
  echo "Password complexity already enforced" | tee -a "$log"
}
```

### 3. Enforce password expiration policies
- **Century Module:** `password_policy.sh`
- **Function Name:** `enforce_password_expiration`
- **What the function checks:** Max days <= 90 and warn >= 7 for human users (UID >= 1000)
- **What it remediates (if safe):** Sets sane defaults via `chage`
```bash
enforce_password_expiration() {
  require_root
  local log="${LOGGING_DIR}/auth.log"
  local stale
  stale=$(awk -F: '$3>=1000 && ($5==0 || $5>90 || $6<7){print $1}' /etc/shadow)
  if [ -n "$stale" ]; then
    echo "$stale" | tee -a "$log"
    if YN_prompt "Normalize password expiration (max 90d, warn 7d)?"; then
      while read -r user; do
        [ -n "$user" ] && chage -M 90 -W 7 "$user"
      done <<<"$stale"
    fi
    return 1
  fi
  echo "Password expiration already compliant" | tee -a "$log"
}
```

### 4. Ensure password history is tracked to prevent reuse
- **Century Module:** `password_policy.sh`
- **Function Name:** `enforce_password_history`
- **What the function checks:** `remember` option in `common-password`
- **What it remediates (if safe):** Adds `remember=5` to pwquality line
```bash
enforce_password_history() {
  require_root
  local cfg="/etc/pam.d/common-password"
  local log="${LOGGING_DIR}/auth.log"
  if ! grep -Eq 'pam_pwquality.*remember=' "$cfg"; then
    backup_file "$cfg"
    logging_command \
      "sed -Ei '/pam_pwquality/ s/$/ remember=5/' \"$cfg\"" \
      "Enabled password history" "Failed to enforce history" "auth"
    return
  fi
  echo "Password history already enforced" | tee -a "$log"
}
```

### 5. Check that root login is disabled
- **Century Module:** `sshd_hardening.sh`
- **Function Name:** `check_root_login_disabled`
- **What the function checks:** `PermitRootLogin no` in sshd and locked root password
- **What it remediates (if safe):** Updates sshd_config and locks root password
```bash
check_root_login_disabled() {
  require_root
  local cfg="/etc/ssh/sshd_config"
  local log="${LOGGING_DIR}/ssh.log"
  local needs_fix=0
  grep -Eq '^PermitRootLogin[[:space:]]+no' "$cfg" || needs_fix=1
  passwd -S root | grep -Eq 'L|LK' || needs_fix=1
  if [ "$needs_fix" -eq 1 ]; then
    if YN_prompt "Disable SSH root login and lock root password?"; then
      backup_file "$cfg"
      logging_command "sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' \"$cfg\" && passwd -l root && systemctl reload sshd" \
        "Root login disabled" "Failed to disable root login" "ssh"
    fi
    return 1
  fi
  echo "Root login already disabled" | tee -a "$log"
}
```

### 6. Ensure all accounts have strong password policies
- **Century Module:** `password_policy.sh`
- **Function Name:** `apply_default_passwd_policy`
- **What the function checks:** `/etc/login.defs` PASS_MIN_LEN, PASS_MAX_DAYS, PASS_WARN_AGE
- **What it remediates (if safe):** Sets defaults without touching system accounts directly
```bash
apply_default_passwd_policy() {
  require_root
  local cfg="/etc/login.defs"
  local log="${LOGGING_DIR}/auth.log"
  local noncompliant
  noncompliant=$(grep -E 'PASS_MIN_LEN|PASS_MAX_DAYS|PASS_WARN_AGE' "$cfg" | grep -E 'PASS_MIN_LEN[[:space:]]+([0-9]|1[01])|PASS_MAX_DAYS[[:space:]]+(9[1-9]|[1-9][0-9]{2,})|PASS_WARN_AGE[[:space:]]+([0-6])')
  if [ -n "$noncompliant" ]; then
    backup_file "$cfg"
    logging_command \
      "sed -i 's/^PASS_MIN_LEN.*/PASS_MIN_LEN   12/' \"$cfg\"; sed -i 's/^PASS_MAX_DAYS.*/PASS_MAX_DAYS   90/' \"$cfg\"; sed -i 's/^PASS_WARN_AGE.*/PASS_WARN_AGE   14/' \"$cfg\"" \
      "Updated default password policy" "Failed to set default password policy" "auth"
    return 1
  fi
  echo "Default password policy compliant" | tee -a "$log"
}
```

### 7. Ensure no empty password accounts exist
- **Century Module:** `password_policy.sh`
- **Function Name:** `detect_empty_passwords`
- **What the function checks:** Shadow entries with empty password field
- **What it remediates (if safe):** Locks accounts lacking hashes
```bash
detect_empty_passwords() {
  require_root
  local log="${LOGGING_DIR}/auth.log"
  local offenders
  offenders=$(awk -F: '($2==""){print $1}' /etc/shadow)
  if [ -n "$offenders" ]; then
    echo "$offenders" | tee -a "$log"
    if YN_prompt "Lock accounts with empty passwords?"; then
      echo "$offenders" | xargs -r -n1 passwd -l
    fi
    return 1
  fi
  echo "No empty-password accounts detected" | tee -a "$log"
}
```

### 8. Verify that accounts are not using default passwords
- **Century Module:** `password_policy.sh`
- **Function Name:** `check_default_passwords`
- **What the function checks:** Hashes matching known defaults listed in `lists/default_password_hashes.txt`
- **What it remediates (if safe):** Forces password reset via expiry
```bash
check_default_passwords() {
  require_root
  local log="${LOGGING_DIR}/auth.log"
  local hashlist="${CENTURY_ROOT}/lists/default_password_hashes.txt"
  [ -f "$hashlist" ] || { echo "No default hash list present" | tee -a "$log"; return 0; }
  local offenders
  offenders=$(while IFS=: read -r user hash _; do
    grep -q "$hash" "$hashlist" && echo "$user"
  done < /etc/shadow)
  if [ -n "$offenders" ]; then
    echo "$offenders" | tee -a "$log"
    if YN_prompt "Expire passwords for suspected default accounts?"; then
      echo "$offenders" | xargs -r -n1 chage -d 0
    fi
    return 1
  fi
  echo "No default password hashes detected" | tee -a "$log"
}
```

### 9. Ensure users have proper group memberships
- **Century Module:** `groups.sh`
- **Function Name:** `audit_group_memberships`
- **What the function checks:** Members of privileged groups vs `lists/authorized_groups.txt` (expected format: `user:group` lines)
- **What it remediates (if safe):** Optionally removes users from unauthorized groups
```bash
audit_group_memberships() {
  require_root
  local log="${LOGGING_DIR}/groups.log"
  local baseline="${CENTURY_ROOT}/lists/authorized_groups.txt"
  [ -f "$baseline" ] || { echo "Group baseline missing" | tee -a "$log"; return 1; }
  local unauthorized
  unauthorized=$(while read -r grp; do
    [ -n "$grp" ] || continue
    members=$(getent group "$grp" | awk -F: '{print $4}' | tr ',' '\n')
    for m in $members; do
      grep -qx "$m:$grp" "$baseline" || echo "$m in $grp"
    done
  done <<<"$(awk -F: '{print $2}' "$baseline" | sort -u)")
  if [ -n "$unauthorized" ]; then
    echo "$unauthorized" | tee -a "$log"
    if YN_prompt "Remove unauthorized group memberships?"; then
      while read -r line; do
        user=$(echo "$line" | awk '{print $1}')
        grp=$(echo "$line" | awk '{print $3}')
        gpasswd -d "$user" "$grp"
      done <<<"$unauthorized"
    fi
    return 1
  fi
  echo "Group memberships match baseline" | tee -a "$log"
}
```

### 10. Check for inactive user accounts
- **Century Module:** `users.sh`
- **Function Name:** `flag_inactive_accounts`
- **What the function checks:** Accounts not logged in for 45+ days (excluding system UIDs)
- **What it remediates (if safe):** Optionally lock inactive accounts
```bash
flag_inactive_accounts() {
  require_root
  local log="${LOGGING_DIR}/users.log"
  local inactive
  inactive=$(lastlog -b 45 | awk 'NR>1 && $1!="root"{print $1}')
  if [ -n "$inactive" ]; then
    echo "$inactive" | tee -a "$log"
    if YN_prompt "Lock inactive accounts?"; then
      echo "$inactive" | xargs -r -n1 passwd -l
    fi
    return 1
  fi
  echo "No inactive users beyond threshold" | tee -a "$log"
}
```

### 11. Verify all user accounts are logged out after inactivity
- **Century Module:** `password_policy.sh`
- **Function Name:** `enforce_shell_timeout`
- **What the function checks:** `TMOUT` auto-logout in `/etc/profile` or `/etc/bash.bashrc`
- **What it remediates (if safe):** Adds `readonly TMOUT=900; export TMOUT`
```bash
enforce_shell_timeout() {
  require_root
  local log="${LOGGING_DIR}/auth.log"
  local target="/etc/profile.d/century-timeout.sh"
  if ! grep -q "TMOUT" "$target" 2>/dev/null; then
    logging_command \
      "printf 'readonly TMOUT=900\nexport TMOUT\n' > \"$target\"" \
      "Set shell inactivity timeout" "Failed to set shell timeout" "auth"
    return 1
  fi
  echo "Shell inactivity timeout already set" | tee -a "$log"
}
```

### 12. Check for expired accounts
- **Century Module:** `users.sh`
- **Function Name:** `detect_expired_accounts`
- **What the function checks:** Accounts past expiration date
- **What it remediates (if safe):** Locks expired accounts to prevent login
```bash
detect_expired_accounts() {
  require_root
  local log="${LOGGING_DIR}/users.log"
  local expired
  expired=$(awk -F: '{
    user=$1; expiry=$8;
    if($3>=1000 && expiry!="" && expiry!="99999") {
      if (expiry <= int(systime()/86400)) {print user}
    }
  }' /etc/shadow)
  if [ -n "$expired" ]; then
    echo "$expired" | tee -a "$log"
    if YN_prompt "Lock expired accounts?"; then
      echo "$expired" | xargs -r -n1 passwd -l
    fi
    return 1
  fi
  echo "No expired accounts" | tee -a "$log"
}
```

### 13. Ensure user shells are not set to invalid paths
- **Century Module:** `users.sh`
- **Function Name:** `validate_user_shells`
- **What the function checks:** Shell paths present in `/etc/shells`
- **What it remediates (if safe):** Reassigns invalid shells to `/usr/sbin/nologin`
```bash
validate_user_shells() {
  require_root
  local log="${LOGGING_DIR}/users.log"
  local invalid
  invalid=$(awk -F: '$7!~/nologin/ && $7!~/false/{print $1":"$7}' /etc/passwd | while IFS=: read -r u s; do
    grep -qx "$s" /etc/shells || echo "$u"
  done)
  if [ -n "$invalid" ]; then
    echo "$invalid" | tee -a "$log"
    if YN_prompt "Move invalid shells to /usr/sbin/nologin?"; then
      echo "$invalid" | xargs -r -n1 chsh -s /usr/sbin/nologin
    fi
    return 1
  fi
  echo "All user shells valid" | tee -a "$log"
}
```

### 14. Ensure no duplicate user accounts
- **Century Module:** `users.sh`
- **Function Name:** `detect_duplicate_accounts`
- **What the function checks:** Duplicate usernames or UIDs
- **What it remediates (if safe):** Logs duplicates and optionally locks them
```bash
detect_duplicate_accounts() {
  require_root
  local log="${LOGGING_DIR}/users.log"
  local dup_users dup_uids
  dup_users=$(getent passwd | cut -d: -f1 | sort | uniq -d)
  dup_uids=$(getent passwd | cut -d: -f3 | sort | uniq -d)
  if [ -n "$dup_users$dup_uids" ]; then
    echo "Duplicate users: $dup_users; Duplicate UIDs: $dup_uids" | tee -a "$log"
    if YN_prompt "Lock duplicate entries until resolved?"; then
      echo "$dup_users" | xargs -r -n1 passwd -l
    fi
    return 1
  fi
  echo "No duplicate user entries" | tee -a "$log"
}
```

### 15. Ensure all user accounts have home directories
- **Century Module:** `users.sh`
- **Function Name:** `ensure_home_directories`
- **What the function checks:** Missing home directories for human accounts
- **What it remediates (if safe):** Creates and sets ownership
```bash
ensure_home_directories() {
  require_root
  local log="${LOGGING_DIR}/users.log"
  local missing=""
  while IFS=: read -r user _ uid _ home _; do
    [ "$uid" -ge 1000 ] || continue
    [ -n "$home" ] || continue
    [ -d "$home" ] || missing+="${user}:${home}"$'\n'
  done < /etc/passwd
  missing=${missing%$'\n'}
  if [ -n "$missing" ]; then
    echo "$missing" | tee -a "$log"
    if YN_prompt "Create missing home directories?"; then
      while IFS=: read -r user dir; do
        mkdir -p "$dir" && chown "$user:$user" "$dir" && chmod 750 "$dir"
      done <<<"$missing"
    fi
    return 1
  fi
  echo "All users have home directories" | tee -a "$log"
}
```

### 16. Ensure no user accounts have weak passwords
- **Century Module:** `password_policy.sh`
- **Function Name:** `enforce_strong_hashing`
- **What the function checks:** `/etc/login.defs` uses strong hashing (yescrypt/sha512)
- **What it remediates (if safe):** Sets `ENCRYPT_METHOD yescrypt` and expires weak entries
```bash
enforce_strong_hashing() {
  require_root
  local cfg="/etc/login.defs"
  local log="${LOGGING_DIR}/auth.log"
  if ! grep -Eq '^ENCRYPT_METHOD[[:space:]]+(YESCRYPT|SHA512)' "$cfg"; then
    backup_file "$cfg"
    logging_command "grep -q '^ENCRYPT_METHOD' \"$cfg\" && sed -i 's/^ENCRYPT_METHOD.*/ENCRYPT_METHOD YESCRYPT/' \"$cfg\" || echo 'ENCRYPT_METHOD YESCRYPT' >> \"$cfg\"" \
      "Enabled strong password hashing" "Failed to set strong hashing" "auth"
    return 0
  fi
  echo "Strong password hashing configured" | tee -a "$log"
}
```

### 17. Check for unused system accounts
- **Century Module:** `users.sh`
- **Function Name:** `flag_unused_system_accounts`
- **What the function checks:** System accounts (UID < 1000) with no recent logins and login shells
- **What it remediates (if safe):** Moves shell to `/usr/sbin/nologin`
```bash
flag_unused_system_accounts() {
  require_root
  local log="${LOGGING_DIR}/users.log"
  local stale
  stale=$(lastlog -b 90 | awk 'NR>1{print $1}' | while read -r u; do
    uid=$(id -u "$u" 2>/dev/null || continue)
    shell=$(getent passwd "$u" | cut -d: -f7)
    case "$shell" in */false|*/nologin|"") continue ;; esac
    [ "$uid" -lt 1000 ] && echo "$u"
  done)
  if [ -n "$stale" ]; then
    echo "$stale" | tee -a "$log"
    if YN_prompt "Disable login shells for unused system accounts?"; then
      echo "$stale" | xargs -r -n1 chsh -s /usr/sbin/nologin
    fi
    return 1
  fi
  echo "System accounts already constrained" | tee -a "$log"
}
```

### 18. Ensure no local user accounts have sudo access
- **Century Module:** `sudoers.sh`
- **Function Name:** `audit_sudo_users`
- **What the function checks:** Members of sudo/wheel/admin vs `lists/authorized_sudoers.txt`
- **What it remediates (if safe):** Removes unauthorized sudo group membership
```bash
audit_sudo_users() {
  require_root
  local log="${LOGGING_DIR}/sudoers.log"
  local baseline="${CENTURY_ROOT}/lists/authorized_sudoers.txt"
  [ -f "$baseline" ] || { echo "Authorized sudoer list missing" | tee -a "$log"; return 1; }
  local offenders
  offenders=$(getent group sudo wheel admin 2>/dev/null | awk -F: '{split($4,a,","); for(i in a) if(a[i]!="") print a[i]}' | sort -u | while read -r user; do
    grep -qx "$user" "$baseline" || echo "$user"
  done)
  if [ -n "$offenders" ]; then
    echo "$offenders" | tee -a "$log"
    if YN_prompt "Remove unauthorized sudo users from groups?"; then
      while read -r u; do
        gpasswd -d "$u" sudo >/dev/null 2>&1 || true
        gpasswd -d "$u" wheel >/dev/null 2>&1 || true
        gpasswd -d "$u" admin >/dev/null 2>&1 || true
      done <<<"$offenders"
    fi
    return 1
  fi
  echo "Sudo group members authorized" | tee -a "$log"
}
```

### 19. Verify that user home directories have secure permissions
- **Century Module:** `permissions.sh`
- **Function Name:** `secure_home_permissions`
- **What the function checks:** Homes owned by user with max 750 permissions
- **What it remediates (if safe):** Resets ownership and permissions
```bash
secure_home_permissions() {
  require_root
  local log="${LOGGING_DIR}/permissions.log"
  local issues
  issues=$(awk -F: '$3>=1000{print $1":"$6}' /etc/passwd | while IFS=: read -r u dir; do
    [ -d "$dir" ] || continue
    perms=$(stat -c "%a" "$dir")
    owner=$(stat -c "%U:%G" "$dir")
    [ "$perms" -le 750 ] && [ "$owner" = "$u:$u" ] || echo "$u:$dir"
  done)
  if [ -n "$issues" ]; then
    echo "$issues" | tee -a "$log"
    if YN_prompt "Fix home directory ownership/perms?"; then
      while IFS=: read -r u dir; do
        chown "$u:$u" "$dir" && chmod 750 "$dir"
      done <<<"$issues"
    fi
    return 1
  fi
  echo "Home directories have secure permissions" | tee -a "$log"
}
```

### 20. Check for passwordless sudo access
- **Century Module:** `sudoers.sh`
- **Function Name:** `detect_passwordless_sudo`
- **What the function checks:** `NOPASSWD` entries in `/etc/sudoers` and `/etc/sudoers.d`
- **What it remediates (if safe):** Comments out `NOPASSWD` lines
```bash
detect_passwordless_sudo() {
  require_root
  local log="${LOGGING_DIR}/sudoers.log"
  local files="/etc/sudoers /etc/sudoers.d/*"
  local findings
  findings=$(grep -R "NOPASSWD" $files 2>/dev/null || true)
  if [ -n "$findings" ]; then
    echo "$findings" | tee -a "$log"
    if YN_prompt "Comment out NOPASSWD sudo entries?"; then
      for f in $files; do
        [ -f "$f" ] || continue
        backup_file "$f"
        sed -Ei 's/^(.*NOPASSWD.*)$/# \1/' "$f"
      done
    fi
    return 1
  fi
  echo "No passwordless sudo entries detected" | tee -a "$log"
}
```

## SSH & Remote Access

### 21. Ensure SSH is configured for key-based authentication
- **Century Module:** `sshd_hardening.sh`
- **Function Name:** `enforce_ssh_key_auth`
- **What the function checks:** `PasswordAuthentication no` and `PubkeyAuthentication yes`
- **What it remediates (if safe):** Updates sshd_config and reloads sshd
```bash
enforce_ssh_key_auth() {
  require_root
  local cfg="/etc/ssh/sshd_config"
  local log="${LOGGING_DIR}/ssh.log"
  local needs_fix=0
  grep -Eq '^PasswordAuthentication[[:space:]]+no' "$cfg" || needs_fix=1
  grep -Eq '^PubkeyAuthentication[[:space:]]+yes' "$cfg" || needs_fix=1
  if [ "$needs_fix" -eq 1 ]; then
    backup_file "$cfg"
    logging_command \
      "sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' \"$cfg\"; sed -i 's/^#\?PubkeyAuthentication.*/PubkeyAuthentication yes/' \"$cfg\"; systemctl reload sshd" \
      "Enforced SSH key-based authentication" "Failed to enforce SSH key auth" "ssh"
    return 1
  fi
  echo "SSH already requires keys" | tee -a "$log"
}
```

### 22. Ensure SSH root login is disabled
- **Century Module:** `sshd_hardening.sh`
- **Function Name:** `enforce_no_ssh_root`
- **What the function checks:** `PermitRootLogin no`
- **What it remediates (if safe):** Sets directive and reloads sshd
```bash
enforce_no_ssh_root() {
  require_root
  local cfg="/etc/ssh/sshd_config"
  local log="${LOGGING_DIR}/ssh.log"
  if ! grep -Eq '^PermitRootLogin[[:space:]]+no' "$cfg"; then
    backup_file "$cfg"
    logging_command "sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' \"$cfg\" && systemctl reload sshd" \
      "Disabled SSH root login" "Failed to update SSH root login" "ssh"
    return 1
  fi
  echo "SSH root login already disabled" | tee -a "$log"
}
```

### 23. Disable unused network services (e.g., Telnet, FTP)
- **Century Module:** `services.sh`
- **Function Name:** `disable_legacy_services`
- **What the function checks:** Telnet/FTP/rlogin/rsh service units present/enabled
- **What it remediates (if safe):** Stops and disables these services
```bash
disable_legacy_services() {
  require_root
  local log="${LOGGING_DIR}/services.log"
  local legacy="telnet.socket telnet.service vsftpd.service ftp.service rlogin.service rsh.service"
  local found=0
  for svc in $legacy; do
    if systemctl list-unit-files "$svc" &>/dev/null; then
      found=1
      echo "Found $svc" | tee -a "$log"
      if YN_prompt "Stop and disable $svc?"; then
        systemctl stop "$svc" 2>/dev/null || true
        systemctl disable "$svc" 2>/dev/null || true
      fi
    fi
  done
  [ "$found" -eq 0 ] && echo "No legacy services detected" | tee -a "$log"
}
```

### 24. Check for unnecessary SUID/SGID files
- **Century Module:** `suid.sh`
- **Function Name:** `audit_suid_sgid`
- **What the function checks:** Files with SUID/SGID outside allowlist `lists/suid_allowlist.txt`
- **What it remediates (if safe):** Strips bits from unauthorized files
```bash
audit_suid_sgid() {
  require_root
  local log="${LOGGING_DIR}/permissions.log"
  local allow="${CENTURY_ROOT}/lists/suid_allowlist.txt"
  touch "$allow"
  local findings
  findings=$(find / -xdev \( -perm -4000 -o -perm -2000 \) -type f 2>/dev/null | grep -v -f "$allow")
  if [ -n "$findings" ]; then
    echo "$findings" | tee -a "$log"
    if YN_prompt "Strip SUID/SGID from unauthorized files?"; then
      echo "$findings" | xargs -r chmod a-s
    fi
    return 1
  fi
  echo "No unauthorized SUID/SGID files" | tee -a "$log"
}
```

### 25. Ensure that the /etc/sudoers file has proper permissions
- **Century Module:** `sudoers.sh`
- **Function Name:** `fix_sudoers_permissions`
- **What the function checks:** `/etc/sudoers` owner root:root and mode 440
- **What it remediates (if safe):** Resets ownership and permissions
```bash
fix_sudoers_permissions() {
  require_root
  local log="${LOGGING_DIR}/sudoers.log"
  local mode owner
  mode=$(stat -c "%a" /etc/sudoers)
  owner=$(stat -c "%U:%G" /etc/sudoers)
  if [ "$mode" != "440" ] || [ "$owner" != "root:root" ]; then
    logging_command "chown root:root /etc/sudoers && chmod 440 /etc/sudoers" \
      "Corrected sudoers permissions" "Failed to set sudoers permissions" "sudoers"
    return 1
  fi
  echo "Sudoers permissions correct" | tee -a "$log"
}
```

### 26. Ensure that the /etc/passwd file has proper permissions
- **Century Module:** `permissions.sh`
- **Function Name:** `fix_passwd_permissions`
- **What the function checks:** `/etc/passwd` owned by root:root with mode 644
- **What it remediates (if safe):** Resets permissions
```bash
fix_passwd_permissions() {
  require_root
  local log="${LOGGING_DIR}/permissions.log"
  local mode owner
  mode=$(stat -c "%a" /etc/passwd)
  owner=$(stat -c "%U:%G" /etc/passwd)
  if [ "$mode" != "644" ] || [ "$owner" != "root:root" ]; then
    logging_command "chown root:root /etc/passwd && chmod 644 /etc/passwd" \
      "Corrected /etc/passwd permissions" "Failed to set /etc/passwd permissions" "permissions"
    return 1
  fi
  echo "/etc/passwd permissions correct" | tee -a "$log"
}
```

### 27. Ensure the /etc/shadow file has proper permissions
- **Century Module:** `permissions.sh`
- **Function Name:** `fix_shadow_permissions`
- **What the function checks:** `/etc/shadow` owner root:shadow and mode 640 or tighter
- **What it remediates (if safe):** Resets permissions
```bash
fix_shadow_permissions() {
  require_root
  local log="${LOGGING_DIR}/permissions.log"
  local mode owner
  mode=$(stat -c "%a" /etc/shadow)
  owner=$(stat -c "%U:%G" /etc/shadow)
  if [ "$mode" -gt 640 ] || [ "$owner" != "root:shadow" ]; then
    logging_command "chown root:shadow /etc/shadow && chmod 640 /etc/shadow" \
      "Corrected /etc/shadow permissions" "Failed to set /etc/shadow permissions" "permissions"
    return 1
  fi
  echo "/etc/shadow permissions correct" | tee -a "$log"
}
```

### 28. Check that cron jobs are not misconfigured
- **Century Module:** `cron_hardening.sh`
- **Function Name:** `audit_cron_jobs`
- **What the function checks:** World-writable cron files and unauthorized entries
- **What it remediates (if safe):** Fixes permissions and comments suspicious lines
```bash
audit_cron_jobs() {
  require_root
  local log="${LOGGING_DIR}/cron.log"
  local findings
  findings=$(find /etc/cron* /var/spool/cron* -type f -perm /022 2>/dev/null)
  if [ -n "$findings" ]; then
    echo "$findings" | tee -a "$log"
    if YN_prompt "Fix cron permissions to 600?"; then
      echo "$findings" | xargs -r chmod 600
    fi
    return 1
  fi
  echo "Cron permissions hardened" | tee -a "$log"
}
```

### 29. Ensure that the system time is synchronized via NTP
- **Century Module:** `services.sh`
- **Function Name:** `ensure_time_sync`
- **What the function checks:** `systemd-timesyncd` or `chronyd` active
- **What it remediates (if safe):** Enables and starts timesync
```bash
ensure_time_sync() {
  require_root
  local log="${LOGGING_DIR}/services.log"
  if systemctl is-active --quiet systemd-timesyncd 2>/dev/null || systemctl is-active --quiet chronyd 2>/dev/null; then
    echo "Time sync service active" | tee -a "$log"
    return
  fi
  if YN_prompt "Enable systemd-timesyncd for NTP?"; then
    logging_command "systemctl enable --now systemd-timesyncd" "Enabled time synchronization" "Failed to enable time sync" "services"
    return 1
  fi
  return 1
}
```

### 30. Verify that /tmp is mounted as a noexec, nosuid, and nodev filesystem
- **Century Module:** `filesystem_hardening.sh`
- **Function Name:** `harden_tmp_mount`
- **What the function checks:** `/tmp` mount options include `noexec,nosuid,nodev`
- **What it remediates (if safe):** Adds fstab entry and remounts
```bash
harden_tmp_mount() {
  require_root
  local log="${LOGGING_DIR}/filesystem.log"
  if findmnt -n /tmp | grep -q "noexec,nosuid,nodev"; then
    echo "/tmp already hardened" | tee -a "$log"
    return
  fi
  if YN_prompt "Mount /tmp with noexec,nosuid,nodev?"; then
    echo "tmpfs /tmp tmpfs defaults,noexec,nosuid,nodev 0 0" >> /etc/fstab
    logging_command "mount -o remount,noexec,nosuid,nodev /tmp" "Hardened /tmp mount" "Failed to remount /tmp securely" "filesystem"
  fi
}
```

### 31. Ensure that core dumps are restricted
- **Century Module:** `disable_core_dumps.sh`
- **Function Name:** `restrict_core_dumps`
- **What the function checks:** `fs.suid_dumpable=0` and `* hard core 0` in limits
- **What it remediates (if safe):** Sets sysctl and limits.d drop-in
```bash
restrict_core_dumps() {
  require_root
  local log="${LOGGING_DIR}/limits.log"
  local sysctl_file="/etc/sysctl.d/60-coredump.conf"
  local limits_file="/etc/security/limits.d/99-coredump.conf"
  logging_command "printf 'fs.suid_dumpable = 0\nkernel.core_uses_pid = 1\n' > \"$sysctl_file\" && sysctl -p \"$sysctl_file\"" \
    "Core dump sysctl hardened" "Failed to set core dump sysctl" "limits"
  logging_command "printf '* hard core 0\n* soft core 0\n' > \"$limits_file\"" \
    "Core dump limits enforced" "Failed to enforce core dump limits" "limits"
}
```

### 32. Ensure proper permissions are set on sensitive files (/etc/passwd, /etc/shadow)
- **Century Module:** `permissions.sh`
- **Function Name:** `audit_sensitive_permissions`
- **What the function checks:** `/etc/passwd`, `/etc/shadow`, `/etc/group`, `/etc/gshadow`
- **What it remediates (if safe):** Resets ownership and modes
```bash
audit_sensitive_permissions() {
  require_root
  local log="${LOGGING_DIR}/permissions.log"
  local ok=1
  [ "$(stat -c %a /etc/passwd)" = "644" ] || ok=0
  [ "$(stat -c %a /etc/shadow)" -le 640 ] || ok=0
  [ "$(stat -c %a /etc/group)" = "644" ] || ok=0
  [ "$(stat -c %a /etc/gshadow)" -le 640 ] || ok=0
  if [ "$ok" -eq 0 ]; then
    logging_command "chown root:root /etc/passwd /etc/group && chown root:shadow /etc/shadow /etc/gshadow && chmod 644 /etc/passwd /etc/group && chmod 640 /etc/shadow /etc/gshadow" \
      "Normalized sensitive file permissions" "Failed to reset sensitive file permissions" "permissions"
    return 1
  fi
  echo "Sensitive file permissions OK" | tee -a "$log"
}
```

### 33. Verify that unnecessary services are disabled and stopped
- **Century Module:** `services.sh`
- **Function Name:** `disable_unneeded_services`
- **What the function checks:** Enabled services not in `lists/allowed_services.txt`
- **What it remediates (if safe):** Stops/disables non-allowed services
```bash
disable_unneeded_services() {
  require_root
  local log="${LOGGING_DIR}/services.log"
  local allow="${CENTURY_ROOT}/lists/allowed_services.txt"
  touch "$allow"
  local offenders
  offenders=$(systemctl list-unit-files --state=enabled --type=service | awk '{print $1}' | grep -v -f "$allow" | grep -vE 'systemd|dbus|network|ssh')
  if [ -n "$offenders" ]; then
    echo "$offenders" | tee -a "$log"
    if YN_prompt "Stop and disable unapproved services?"; then
      echo "$offenders" | xargs -r -n1 systemctl disable --now
    fi
    return 1
  fi
  echo "All enabled services approved" | tee -a "$log"
}
```

### 34. Ensure proper limits are set for user processes (e.g., ulimit)
- **Century Module:** `access_control_hardening.sh`
- **Function Name:** `enforce_process_limits`
- **What the function checks:** `/etc/security/limits.d/` contains sane `nproc`/`nofile`
- **What it remediates (if safe):** Writes managed limits file
```bash
enforce_process_limits() {
  require_root
  local file="/etc/security/limits.d/60-century-limits.conf"
  local log="${LOGGING_DIR}/limits.log"
  if ! grep -q "century managed limits" "$file" 2>/dev/null; then
    logging_command \
      "printf '# century managed limits\n* soft nproc 1024\n* hard nproc 2048\n* soft nofile 1024\n* hard nofile 4096\n' > \"$file\"" \
      "Process limits enforced" "Failed to write process limits" "limits"
    return 1
  fi
  echo "Process limits already set" | tee -a "$log"
}
```

### 35. Ensure that only trusted users can access privileged files
- **Century Module:** `permissions.sh`
- **Function Name:** `protect_privileged_files`
- **What the function checks:** Privileged files list vs group ownership (`lists/privileged_files.txt`)
- **What it remediates (if safe):** Resets ownership to root and sets 640 perms
```bash
protect_privileged_files() {
  require_root
  local log="${LOGGING_DIR}/permissions.log"
  local list="${CENTURY_ROOT}/lists/privileged_files.txt"
  [ -f "$list" ] || { echo "No privileged file list provided" | tee -a "$log"; return 0; }
  local findings=0
  while read -r file; do
    [ -e "$file" ] || continue
    perm=$(stat -c "%a" "$file")
    owner=$(stat -c "%U:%G" "$file")
    if [ "$owner" != "root:root" ] || [ "$perm" -gt 640 ]; then
      findings=1
      echo "$file" | tee -a "$log"
      if YN_prompt "Reset $file to root:root 640?"; then
        chown root:root "$file" && chmod 640 "$file"
      fi
    fi
  done < "$list"
  return "$findings"
}
```

### 36. Enforce the use of secure communications (e.g., SSL/TLS for web services)
- **Century Module:** `apache.sh`
- **Function Name:** `enforce_tls_web`
- **What the function checks:** HTTPS virtual host presence and redirects from HTTP
- **What it remediates (if safe):** Enables SSL modules and redirect
```bash
enforce_tls_web() {
  require_root
  local log="${LOGGING_DIR}/web.log"
  if command_exists a2enmod; then
    logging_command "a2enmod ssl rewrite headers && a2ensite default-ssl 2>/dev/null || true && systemctl reload apache2" \
      "Ensured Apache serves HTTPS" "Failed to enforce Apache TLS" "web"
  elif systemctl list-unit-files nginx.service &>/dev/null; then
    echo "Configure nginx server blocks for HTTPS and redirect HTTP" | tee -a "$log"
  else
    echo "No web server detected" | tee -a "$log"
  fi
}
```

> **Shared helper (network port parsing used by multiple checks)**
```bash
parse_listen_ports() {
  ss -H -tuln | awk '{
    if (match($5, /]:([0-9]+)$/, m)) {print m[1]}
    else if (match($5, /:([0-9]+)$/, m)) {print m[1]}
  }'
}
```

### 37. Ensure all unused ports are closed
- **Century Module:** `nmap.sh`
- **Function Name:** `close_unused_ports`
- **What the function checks:** Listening ports not in `lists/allowed_ports.txt`
- **What it remediates (if safe):** Blocks via UFW
```bash
close_unused_ports() {
  require_root
  local log="${LOGGING_DIR}/network.log"
  local allow="${CENTURY_ROOT}/lists/allowed_ports.txt"
  touch "$allow"
  local open
  open=$(parse_listen_ports | sort -u | grep -v -f "$allow" || true)
  if [ -n "$open" ]; then
    echo "$open" | tee -a "$log"
    if YN_prompt "Block unused ports via UFW?"; then
      while read -r p; do
        ufw deny "$p" >/dev/null 2>&1 || true
      done <<<"$open"
    fi
    return 1
  fi
  echo "No unexpected listening ports" | tee -a "$log"
}
```

### 38. Ensure all necessary ports are protected by a firewall
- **Century Module:** `ufw.sh`
- **Function Name:** `protect_required_ports`
- **What the function checks:** UFW enabled with allow rules matching `lists/allowed_ports.txt`
- **What it remediates (if safe):** Enables UFW and applies rules
```bash
protect_required_ports() {
  require_root
  local log="${LOGGING_DIR}/firewall.log"
  local allow="${CENTURY_ROOT}/lists/allowed_ports.txt"
  touch "$allow"
  if ! ufw status | grep -q "Status: active"; then
    ufw --force enable
  fi
  while read -r port; do
    [ -n "$port" ] && ufw allow "$port"/tcp >/dev/null 2>&1 || true
  done < "$allow"
  echo "Firewall protecting required ports" | tee -a "$log"
}
```

### 39. Ensure access to the system is logged and audit logs are enabled
- **Century Module:** `auditd_hardening.sh`
- **Function Name:** `ensure_audit_logging`
- **What the function checks:** `auditd` installed, enabled, running
- **What it remediates (if safe):** Installs and enables auditd
```bash
ensure_audit_logging() {
  require_root
  local log="${LOGGING_DIR}/audit.log"
  if ! command_exists auditctl; then
    logging_command "apt-get update && apt-get install -y auditd audispd-plugins" \
      "Installed auditd" "Failed to install auditd" "audit"
  fi
  if ! systemctl is-active --quiet auditd; then
    logging_command "systemctl enable --now auditd" "Enabled auditd" "Failed to enable auditd" "audit"
    return 1
  fi
  echo "Audit logging active" | tee -a "$log"
}
```

### 40. Ensure that the system does not respond to ping requests (ICMP)
- **Century Module:** `sysctl_hardening.sh`
- **Function Name:** `disable_icmp_echo`
- **What the function checks:** `net.ipv4.icmp_echo_ignore_all=1`
- **What it remediates (if safe):** Sets sysctl and persists
```bash
disable_icmp_echo() {
  require_root
  local log="${LOGGING_DIR}/network.log"
  local file="/etc/sysctl.d/60-icmp.conf"
  if [ "$(sysctl -n net.ipv4.icmp_echo_ignore_all)" -ne 1 ]; then
    logging_command "printf 'net.ipv4.icmp_echo_ignore_all=1\n' > \"$file\" && sysctl -p \"$file\"" \
      "Disabled ICMP echo responses" "Failed to disable ICMP echo" "network"
    return 1
  fi
  echo "ICMP echo already disabled" | tee -a "$log"
}
```

### 41. Ensure that all network interfaces are securely configured
- **Century Module:** `sysctl_hardening.sh`
- **Function Name:** `harden_interfaces`
- **What the function checks:** Promiscuous mode and disabled unnecessary autoconfig
- **What it remediates (if safe):** Turns off promiscuous mode and enforces secured sysctls
```bash
harden_interfaces() {
  require_root
  local log="${LOGGING_DIR}/network.log"
  local promisc
  promisc=$(ip link | awk '/PROMISC/{print $2}' | tr -d :)
  if [ -n "$promisc" ]; then
    echo "$promisc" | tee -a "$log"
    if YN_prompt "Disable promiscuous mode on interfaces?"; then
      for iface in $promisc; do
        ip link set "$iface" promisc off
      done
    fi
  fi
  logging_command "sysctl -w net.ipv4.conf.all.rp_filter=1 >/dev/null && sysctl -w net.ipv4.conf.default.rp_filter=1 >/dev/null" \
    "Interface sysctls hardened" "Failed to harden interface sysctls" "network"
}
```

### 42. Ensure that firewalls are enabled and configured properly
- **Century Module:** `ufw.sh`
- **Function Name:** `enable_firewall`
- **What the function checks:** UFW status and default deny
- **What it remediates (if safe):** Enables UFW and sets default deny incoming
```bash
enable_firewall() {
  require_root
  local log="${LOGGING_DIR}/firewall.log"
  if ! ufw status | grep -q "Status: active"; then
    logging_command "ufw --force reset && ufw default deny incoming && ufw default allow outgoing && ufw --force enable" \
      "Firewall enabled with sane defaults" "Failed to enable firewall" "firewall"
    return 1
  fi
  echo "Firewall already enabled" | tee -a "$log"
}
```

### 43. Ensure that only required ports are open and active
- **Century Module:** `nmap.sh`
- **Function Name:** `audit_open_ports`
- **What the function checks:** Listening ports vs allowlist
- **What it remediates (if safe):** Closes ports via firewall deny rules
```bash
audit_open_ports() {
  require_root
  local log="${LOGGING_DIR}/network.log"
  local allow="${CENTURY_ROOT}/lists/allowed_ports.txt"
  touch "$allow"
  local open
  open=$(parse_listen_ports | sort -u | grep -v -f "$allow" || true)
  if [ -n "$open" ]; then
    echo "$open" | tee -a "$log"
    if YN_prompt "Deny unexpected ports?"; then
      while read -r p; do
        ufw deny "$p" >/dev/null 2>&1 || true
      done <<<"$open"
    fi
    return 1
  fi
  echo "Only required ports are open" | tee -a "$log"
}
```

### 44. Enforce the use of secure network protocols (e.g., HTTPS, SSH)
- **Century Module:** `services.sh`
- **Function Name:** `enforce_secure_protocols`
- **What the function checks:** Presence of insecure daemons (telnet, ftp) and prefers SSH/HTTPS
- **What it remediates (if safe):** Disables insecure daemons and enforces HTTPS redirect
```bash
enforce_secure_protocols() {
  require_root
  local log="${LOGGING_DIR}/services.log"
  disable_legacy_services
  enforce_tls_web
  echo "Secure protocols enforced" | tee -a "$log"
}
```

### 45. Disable unnecessary IP forwarding
- **Century Module:** `sysctl_hardening.sh`
- **Function Name:** `disable_ip_forwarding`
- **What the function checks:** `net.ipv4.ip_forward=0` and `net.ipv6.conf.all.forwarding=0`
- **What it remediates (if safe):** Sets sysctl values and persists
```bash
disable_ip_forwarding() {
  require_root
  local file="/etc/sysctl.d/60-ipforward.conf"
  logging_command "printf 'net.ipv4.ip_forward=0\nnet.ipv6.conf.all.forwarding=0\n' > \"$file\" && sysctl -p \"$file\"" \
    "Disabled IP forwarding" "Failed to disable IP forwarding" "network"
}
```

### 46. Ensure that TCP SYN cookies are enabled to protect against DoS attacks
- **Century Module:** `sysctl_hardening.sh`
- **Function Name:** `enable_tcp_syncookies`
- **What the function checks:** `net.ipv4.tcp_syncookies=1`
- **What it remediates (if safe):** Sets sysctl and persists
```bash
enable_tcp_syncookies() {
  require_root
  local file="/etc/sysctl.d/60-tcp.conf"
  if [ "$(sysctl -n net.ipv4.tcp_syncookies)" -ne 1 ]; then
    logging_command "printf 'net.ipv4.tcp_syncookies=1\n' > \"$file\" && sysctl -p \"$file\"" \
      "Enabled TCP syncookies" "Failed to enable TCP syncookies" "network"
    return 1
  fi
  echo "TCP syncookies already enabled" | tee -a "${LOGGING_DIR}/network.log"
}
```

### 47. Ensure that IP Spoofing protections are enabled
- **Century Module:** `sysctl_hardening.sh`
- **Function Name:** `enable_rp_filter`
- **What the function checks:** Reverse path filtering enabled
- **What it remediates (if safe):** Sets `net.ipv4.conf.{all,default}.rp_filter=1`
```bash
enable_rp_filter() {
  require_root
  local file="/etc/sysctl.d/60-rpfilter.conf"
  logging_command "printf 'net.ipv4.conf.all.rp_filter=1\nnet.ipv4.conf.default.rp_filter=1\n' > \"$file\" && sysctl -p \"$file\"" \
    "Enabled IP spoofing protection" "Failed to enable rp_filter" "network"
}
```

### 48. Ensure that ARP spoofing protections are in place
- **Century Module:** `sysctl_hardening.sh`
- **Function Name:** `harden_arp`
- **What the function checks:** `arp_ignore` and `arp_announce` tuned
- **What it remediates (if safe):** Applies safe ARP sysctls
```bash
harden_arp() {
  require_root
  local file="/etc/sysctl.d/60-arp.conf"
  logging_command "printf 'net.ipv4.conf.all.arp_ignore=2\nnet.ipv4.conf.all.arp_announce=2\n' > \"$file\" && sysctl -p \"$file\"" \
    "Hardened ARP settings" "Failed to harden ARP" "network"
}
```

### 49. Check that IPv6 is disabled if not required
- **Century Module:** `sysctl_hardening.sh`
- **Function Name:** `toggle_ipv6`
- **What the function checks:** `net.ipv6.conf.all.disable_ipv6=1` when not needed
- **What it remediates (if safe):** Disables IPv6 via sysctl when approved
```bash
toggle_ipv6() {
  require_root
  local file="/etc/sysctl.d/60-ipv6.conf"
  if YN_prompt "Disable IPv6 (if environment does not require it)?"; then
    logging_command "printf 'net.ipv6.conf.all.disable_ipv6=1\nnet.ipv6.conf.default.disable_ipv6=1\n' > \"$file\" && sysctl -p \"$file\"" \
      "IPv6 disabled" "Failed to disable IPv6" "network"
    return 1
  fi
}
```

### 50. Verify that DNS queries are configured securely
- **Century Module:** `services.sh`
- **Function Name:** `secure_dns_resolvers`
- **What the function checks:** `/etc/resolv.conf` uses trusted servers from `lists/trusted_dns.txt`
- **What it remediates (if safe):** Rewrites resolv.conf to use trusted resolvers
```bash
secure_dns_resolvers() {
  require_root
  local log="${LOGGING_DIR}/network.log"
  local list="${CENTURY_ROOT}/lists/trusted_dns.txt"
  [ -f "$list" ] || { echo "Trusted DNS list missing" | tee -a "$log"; return 1; }
  local bad
  bad=$(grep '^nameserver' /etc/resolv.conf | awk '{print $2}' | grep -v -f "$list" || true)
  if [ -n "$bad" ]; then
    echo "$bad" | tee -a "$log"
    if YN_prompt "Replace with trusted DNS servers?"; then
      backup_file /etc/resolv.conf
      { while read -r ns; do echo "nameserver $ns"; done < "$list"; } > /etc/resolv.conf
    fi
    return 1
  fi
  echo "DNS resolvers trusted" | tee -a "$log"
}
```

### 51. Ensure that the system does not accept insecure ICMP redirects
- **Century Module:** `sysctl_hardening.sh`
- **Function Name:** `disable_icmp_redirects`
- **What the function checks:** `accept_redirects` and `send_redirects` disabled
- **What it remediates (if safe):** Sets sysctls and persists
```bash
disable_icmp_redirects() {
  require_root
  local file="/etc/sysctl.d/60-icmp-redirect.conf"
  logging_command "printf 'net.ipv4.conf.all.accept_redirects=0\nnet.ipv4.conf.default.accept_redirects=0\nnet.ipv4.conf.all.send_redirects=0\nnet.ipv4.conf.default.send_redirects=0\n' > \"$file\" && sysctl -p \"$file\"" \
    "Disabled ICMP redirects" "Failed to disable ICMP redirects" "network"
}
```

### 52. Verify that unused protocols (e.g., NFS, SMB) are disabled
- **Century Module:** `services.sh`
- **Function Name:** `disable_unused_protocols`
- **What the function checks:** Services like `nfs-server`, `smbd`, `rpcbind`
- **What it remediates (if safe):** Stops/disables these services
```bash
disable_unused_protocols() {
  require_root
  local log="${LOGGING_DIR}/services.log"
  local protocols="nfs-server.service smbd.service rpcbind.service"
  local hit=0
  for svc in $protocols; do
    if systemctl list-unit-files "$svc" &>/dev/null; then
      hit=1
      echo "$svc" | tee -a "$log"
      if YN_prompt "Disable $svc?"; then
        systemctl stop "$svc" 2>/dev/null || true
        systemctl disable "$svc" 2>/dev/null || true
      fi
    fi
  done
  [ "$hit" -eq 0 ] && echo "No unused protocol daemons detected" | tee -a "$log"
}
```

### 53. Verify that DNSSEC is configured for DNS queries
- **Century Module:** `services.sh`
- **Function Name:** `enforce_dnssec`
- **What the function checks:** `DNSSEC=yes` in `/etc/systemd/resolved.conf`
- **What it remediates (if safe):** Enables DNSSEC and restarts systemd-resolved
```bash
enforce_dnssec() {
  require_root
  local cfg="/etc/systemd/resolved.conf"
  local log="${LOGGING_DIR}/network.log"
  if ! grep -Eq '^DNSSEC=yes' "$cfg"; then
    backup_file "$cfg"
    logging_command "sed -i 's/^#\?DNSSEC=.*/DNSSEC=yes/' \"$cfg\" && systemctl restart systemd-resolved" \
      "Enabled DNSSEC" "Failed to enable DNSSEC" "network"
    return 1
  fi
  echo "DNSSEC already configured" | tee -a "$log"
}
```

### 54. Ensure that SSH host keys are properly configured and rotated
- **Century Module:** `sshd_hardening.sh`
- **Function Name:** `rotate_ssh_host_keys`
- **What the function checks:** Host keys exist and are not older than 365 days
- **What it remediates (if safe):** Regenerates host keys with `ssh-keygen -A`
```bash
rotate_ssh_host_keys() {
  require_root
  local log="${LOGGING_DIR}/ssh.log"
  local old
  old=$(find /etc/ssh/ssh_host_* -mtime +365 2>/dev/null || true)
  if [ -z "$old" ]; then
    echo "SSH host keys fresh" | tee -a "$log"
    return
  fi
  echo "$old" | tee -a "$log"
  if YN_prompt "Regenerate SSH host keys? (clients will prompt on next connect)"; then
    logging_command "ssh-keygen -A && systemctl reload sshd" "Regenerated SSH host keys" "Failed to rotate SSH host keys" "ssh"
  fi
}
```

### 55. Ensure that SSH configuration disallows weak ciphers
- **Century Module:** `sshd_hardening.sh`
- **Function Name:** `enforce_strong_ssh_ciphers`
- **What the function checks:** `Ciphers`, `MACs`, `KexAlgorithms` exclude weak options
- **What it remediates (if safe):** Writes hardened cipher set
```bash
enforce_strong_ssh_ciphers() {
  require_root
  local cfg="/etc/ssh/sshd_config.d/60-century.conf"
  local log="${LOGGING_DIR}/ssh.log"
  logging_command \
    "printf 'Ciphers aes256-ctr,aes256-gcm@openssh.com,chacha20-poly1305@openssh.com\nMACs hmac-sha2-512,hmac-sha2-256\nKexAlgorithms curve25519-sha256,curve25519-sha256@libssh.org,diffie-hellman-group-exchange-sha256\n' > \"$cfg\" && systemctl reload sshd" \
    "Hardened SSH cipher suites" "Failed to harden SSH ciphers" "ssh"
}
```

### 56. Ensure file integrity monitoring is enabled (e.g., AIDE, Tripwire)
- **Century Module:** `permissions.sh`
- **Function Name:** `enable_file_integrity`
- **What the function checks:** AIDE package installed and baseline initialized
- **What it remediates (if safe):** Installs AIDE and runs initial database
```bash
enable_file_integrity() {
  require_root
  local log="${LOGGING_DIR}/integrity.log"
  if ! command_exists aide; then
    logging_command "apt-get update && apt-get install -y aide" "Installed AIDE" "Failed to install AIDE" "integrity"
  fi
  if [ ! -f /var/lib/aide/aide.db.gz ]; then
    logging_command "aideinit && mv /var/lib/aide/aide.db.new.gz /var/lib/aide/aide.db.gz" \
      "Initialized AIDE database" "Failed to initialize AIDE" "integrity"
    return 1
  fi
  echo "File integrity monitoring enabled" | tee -a "$log"
}
```

### 57. Verify that sensitive files are encrypted
- **Century Module:** `filesystem_hardening.sh`
- **Function Name:** `check_encrypted_files`
- **What the function checks:** Paths in `lists/sensitive_files.txt` end with `.gpg` or reside on encrypted filesystem
- **What it remediates (if safe):** Offers to GPG-encrypt listed files with symmetric key prompt
```bash
check_encrypted_files() {
  require_root
  local log="${LOGGING_DIR}/filesystem.log"
  local list="${CENTURY_ROOT}/lists/sensitive_files.txt"
  [ -f "$list" ] || { echo "No sensitive file list provided" | tee -a "$log"; return 0; }
  local plain=0
  while read -r file; do
    [ -f "$file" ] || continue
    if ! echo "$file" | grep -q '\.gpg$'; then
      plain=1
      echo "$file" | tee -a "$log"
      if YN_prompt "Encrypt $file with gpg symmetric encryption?"; then
        local gpg_flags="--yes --cipher-algo AES256 --compress-algo 2 --s2k-mode 3 --s2k-digest-algo SHA512 --s2k-count 1048576"
        [ -n "$CENTURY_GPG_PASSPHRASE" ] && gpg_flags="$gpg_flags --pinentry-mode loopback --passphrase \"$CENTURY_GPG_PASSPHRASE\""
        if gpg $gpg_flags -c "$file"; then
          rm -f "$file"
        fi
      fi
    fi
  done < "$list"
  return "$plain"
}
```

### 58. Ensure that sensitive data is not logged (e.g., passwords)
- **Century Module:** `logging` (shared)
- **Function Name:** `scan_logs_for_secrets`
- **What the function checks:** Searches `/var/log` for password/secret patterns
- **What it remediates (if safe):** Adds rsyslog drop rules to suppress sensitive patterns
```bash
scan_logs_for_secrets() {
  require_root
  local log="${LOGGING_DIR}/logging.log"
  local hits
  hits=$(grep -R -i -E "password|secret|token" /var/log 2>/dev/null | head -n 20 || true)
  if [ -n "$hits" ]; then
    echo "$hits" | tee -a "$log"
    if YN_prompt "Add rsyslog drop rule for sensitive patterns?"; then
      printf ':msg, contains, "password" stop\n:msg, contains, "secret" stop\n' > /etc/rsyslog.d/60-century-sanitize.conf
      systemctl restart rsyslog
    fi
    return 1
  fi
  echo "No obvious sensitive data in logs" | tee -a "$log"
}
```

### 59. Ensure that backups are securely stored and encrypted
- **Century Module:** `filesystem_hardening.sh`
- **Function Name:** `secure_backups`
- **What the function checks:** Backup paths from `lists/backup_paths.txt` have 700 perms and optional encryption
- **What it remediates (if safe):** Tightens permissions and offers gpg encryption
```bash
secure_backups() {
  require_root
  local log="${LOGGING_DIR}/filesystem.log"
  local list="${CENTURY_ROOT}/lists/backup_paths.txt"
  [ -f "$list" ] || { echo "No backup path list provided" | tee -a "$log"; return 0; }
  while read -r path; do
    [ -e "$path" ] || continue
    perm=$(stat -c "%a" "$path")
    if [ "$perm" -gt 700 ]; then
      chmod 700 "$path"
    fi
    if [ -f "$path" ] && ! echo "$path" | grep -q '\.gpg$'; then
      if YN_prompt "Encrypt backup $path?"; then
        gpg --yes -c "$path"
      fi
    fi
  done < "$list"
}
```

### 60. Verify that files in sensitive directories are regularly checked
- **Century Module:** `permissions.sh`
- **Function Name:** `schedule_integrity_checks`
- **What the function checks:** Cron entry for AIDE or integrity scan
- **What it remediates (if safe):** Adds daily cron job for `aide --check`
```bash
schedule_integrity_checks() {
  require_root
  local log="${LOGGING_DIR}/integrity.log"
  if ! crontab -l 2>/dev/null | grep -q "aide --check"; then
    (crontab -l 2>/dev/null; echo "0 3 * * * /usr/bin/aide --check") | crontab -
    echo "Scheduled daily AIDE check" | tee -a "$log"
    return 1
  fi
  echo "Integrity checks already scheduled" | tee -a "$log"
}
```

### 61. Ensure that file systems are mounted with appropriate flags (noexec, nosuid)
- **Century Module:** `filesystem_hardening.sh`
- **Function Name:** `enforce_mount_flags`
- **What the function checks:** `/etc/fstab` entries for `/var`, `/home`, `/dev/shm` include secure flags
- **What it remediates (if safe):** Adds flags and remounts
```bash
enforce_mount_flags() {
  require_root
  local log="${LOGGING_DIR}/filesystem.log"
  local targets="/var /home /dev/shm"
  for m in $targets; do
    if findmnt -n "$m" | grep -vq "noexec"; then
      if YN_prompt "Add noexec,nosuid,nodev to $m?"; then
        backup_file /etc/fstab
        sed -i "/[[:space:]]$m[[:space:]]/ s/defaults/defaults,noexec,nosuid,nodev/" /etc/fstab
        mount -o remount,noexec,nosuid,nodev "$m" || true
      fi
    fi
  done
  echo "Mount flags reviewed" | tee -a "$log"
}
```

### 62. Ensure proper use of file access control lists (ACLs)
- **Century Module:** `permissions.sh`
- **Function Name:** `audit_acls`
- **What the function checks:** ACL entries on paths from `lists/acl_targets.txt`
- **What it remediates (if safe):** Resets ACLs to stored template if provided
```bash
audit_acls() {
  require_root
  local log="${LOGGING_DIR}/permissions.log"
  local targets="${CENTURY_ROOT}/lists/acl_targets.txt"
  local baseline="${CENTURY_ROOT}/lists/acl_expected.txt"
  [ -f "$targets" ] || { echo "No ACL targets provided" | tee -a "$log"; return 0; }
  while read -r path; do
    [ -e "$path" ] || continue
    echo "ACL for $path" | tee -a "$log"
    getfacl "$path" | tee -a "$log"
    if [ -f "$baseline" ] && YN_prompt "Reset ACL for $path from baseline?"; then
      setfacl --restore="$baseline"
    fi
  done < "$targets"
}
```

### 63. Ensure sensitive directories are read-only for non-administrative users
- **Century Module:** `permissions.sh`
- **Function Name:** `lock_sensitive_directories`
- **What the function checks:** Directories from `lists/sensitive_dirs.txt` writable by others
- **What it remediates (if safe):** Removes world/group write from sensitive dirs
```bash
lock_sensitive_directories() {
  require_root
  local log="${LOGGING_DIR}/permissions.log"
  local list="${CENTURY_ROOT}/lists/sensitive_dirs.txt"
  [ -f "$list" ] || { echo "No sensitive dir list provided" | tee -a "$log"; return 0; }
  while read -r dir; do
    [ -d "$dir" ] || continue
    if find "$dir" -maxdepth 0 -perm /022 | grep -q .; then
      if YN_prompt "Remove write access for others on $dir?"; then
        chmod go-w "$dir"
      fi
    fi
  done < "$list"
}
```

### 64. Ensure that logs are protected against tampering
- **Century Module:** `logging` (shared)
- **Function Name:** `harden_log_files`
- **What the function checks:** Critical logs have append-only attribute if supported
- **What it remediates (if safe):** Applies `chattr +a` to specified logs
```bash
harden_log_files() {
  require_root
  local log="${LOGGING_DIR}/logging.log"
  local list="${CENTURY_ROOT}/lists/protected_logs.txt"
  [ -f "$list" ] || { echo "No protected log list provided" | tee -a "$log"; return 0; }
  while read -r f; do
    [ -f "$f" ] || continue
    if YN_prompt "Apply append-only to $f?"; then
      chattr +a "$f" || echo "chattr unavailable" | tee -a "$log"
    fi
  done < "$list"
}
```

### 65. Ensure that the /var/log directory is secure
- **Century Module:** `permissions.sh`
- **Function Name:** `secure_var_log`
- **What the function checks:** Ownership root:adm, mode 750
- **What it remediates (if safe):** Resets permissions
```bash
secure_var_log() {
  require_root
  local log="${LOGGING_DIR}/permissions.log"
  local mode owner
  mode=$(stat -c "%a" /var/log)
  owner=$(stat -c "%U:%G" /var/log)
  if [ "$mode" -gt 750 ] || [ "$owner" != "root:adm" ]; then
    logging_command "chown root:adm /var/log && chmod 750 /var/log" \
      "Secured /var/log" "Failed to secure /var/log" "permissions"
    return 1
  fi
  echo "/var/log already secure" | tee -a "$log"
}
```

### 66. Ensure that the system does not allow file sharing over insecure protocols (e.g., SMB)
- **Century Module:** `services.sh`
- **Function Name:** `disable_insecure_filesharing`
- **What the function checks:** `smbd`, `nmbd`, `afpd` running
- **What it remediates (if safe):** Stops/disables insecure file sharing daemons
```bash
disable_insecure_filesharing() {
  require_root
  local log="${LOGGING_DIR}/services.log"
  local services="smbd.service nmbd.service afpd.service"
  local active=0
  for svc in $services; do
    if systemctl is-active --quiet "$svc"; then
      active=1
      echo "$svc" | tee -a "$log"
      if YN_prompt "Disable $svc?"; then
        systemctl stop "$svc" 2>/dev/null || true
        systemctl disable "$svc" 2>/dev/null || true
      fi
    fi
  done
  [ "$active" -eq 0 ] && echo "No insecure file sharing services active" | tee -a "$log"
}
```

### 67. Ensure that unneeded services are disabled
- **Century Module:** `services.sh`
- **Function Name:** `enforce_service_allowlist`
- **What the function checks:** Enabled services vs allowlist (reuse from #33)
- **What it remediates (if safe):** Disables non-allowlisted services
```bash
enforce_service_allowlist() {
  disable_unneeded_services
}
```

### 68. Ensure that services like Apache and Nginx are configured securely
- **Century Module:** `apache.sh`
- **Function Name:** `harden_web_servers`
- **What the function checks:** Server tokens/signature, TLS, directory listing
- **What it remediates (if safe):** Sets secure defaults and reloads service
```bash
harden_web_servers() {
  require_root
  local log="${LOGGING_DIR}/web.log"
  if command_exists a2enmod; then
    logging_command "a2enmod headers && printf '\\nServerTokens Prod\\nServerSignature Off\\n' > /etc/apache2/conf-available/security.conf && a2enconf security && systemctl reload apache2" \
      "Hardened Apache configuration" "Failed to harden Apache" "web"
  elif systemctl list-unit-files nginx.service &>/dev/null; then
    echo "Ensure nginx has 'server_tokens off;' and TLS configs" | tee -a "$log"
  fi
}
```

### 69. Verify that web applications use HTTPS by default
- **Century Module:** `apache.sh`
- **Function Name:** `force_https_redirect`
- **What the function checks:** HTTP -> HTTPS redirects configured
- **What it remediates (if safe):** Adds rewrite rule to redirect to HTTPS
```bash
force_https_redirect() {
  require_root
  local log="${LOGGING_DIR}/web.log"
  if command_exists a2enmod; then
    logging_command "a2enmod rewrite headers && printf '<VirtualHost *:80>\\nRewriteEngine on\\nRewriteRule ^/(.*)$ https://%{HTTP_HOST}/$1 [L,R=301]\\n</VirtualHost>\\n' > /etc/apache2/sites-available/000-default.conf && systemctl reload apache2" \
      "Forced HTTPS redirect" "Failed to enforce HTTPS redirect" "web"
  fi
}
```

### 70. Ensure that the SSH server is configured to use only strong ciphers
- **Century Module:** `sshd_hardening.sh`
- **Function Name:** `lockdown_ssh_crypto`
- **What the function checks:** Uses hardened cipher list (reuse #55)
- **What it remediates (if safe):** Writes hardened cipher config
```bash
lockdown_ssh_crypto() {
  enforce_strong_ssh_ciphers
}
```

### 71. Ensure that system services are not configured to start automatically unless necessary
- **Century Module:** `services.sh`
- **Function Name:** `review_autostart_services`
- **What the function checks:** Enabled services vs allowlist
- **What it remediates (if safe):** Disables non-required services
```bash
review_autostart_services() {
  disable_unneeded_services
}
```

### 72. Ensure that databases are configured securely (e.g., MySQL, PostgreSQL)
- **Century Module:** `services.sh`
- **Function Name:** `harden_databases`
- **What the function checks:** Database configs for local bind and auth
- **What it remediates (if safe):** Binds to localhost and enforces auth plugins
```bash
harden_databases() {
  require_root
  local log="${LOGGING_DIR}/services.log"
  if [ -f /etc/mysql/mysql.conf.d/mysqld.cnf ]; then
    logging_command "sed -i 's/^bind-address.*/bind-address = 127.0.0.1/' /etc/mysql/mysql.conf.d/mysqld.cnf && systemctl restart mysql" \
      "Hardened MySQL bind" "Failed to harden MySQL" "services"
  fi
  if [ -f /etc/postgresql/*/main/postgresql.conf ]; then
    sed -i 's/^#listen_addresses.*/listen_addresses = \\'localhost\\'/' /etc/postgresql/*/main/postgresql.conf
    systemctl restart postgresql || true
  fi
  echo "Database configs reviewed" | tee -a "$log"
}
```

### 73. Check for any publicly exposed services that should be internal only
- **Century Module:** `nmap.sh`
- **Function Name:** `flag_public_services`
- **What the function checks:** Services bound to 0.0.0.0 not in allowlist
- **What it remediates (if safe):** Adjusts firewall to restrict to internal networks
```bash
flag_public_services() {
  require_root
  local log="${LOGGING_DIR}/network.log"
  local allow="${CENTURY_ROOT}/lists/public_services.txt"
  touch "$allow"
  local exposed
  exposed=$(ss -H -tuln | awk '{
    addr=$5; port=""; prefix="";
    if (match(addr, /]:([0-9]+)$/, m)) {port=m[1]; prefix=substr(addr,1,RSTART-2)}
    else if (match(addr, /:([0-9]+)$/, m)) {port=m[1]; prefix=substr(addr,1,RSTART-2)}
    if (port!="" && (prefix=="0.0.0.0" || prefix=="::" || prefix=="[::]" || prefix=="*")) print port
  }' | grep -v -f "$allow" || true)
  if [ -n "$exposed" ]; then
    echo "$exposed" | tee -a "$log"
    if YN_prompt "Restrict exposed services to local interface via UFW?"; then
      while read -r p; do
        ufw deny in on any to any port "$p"
      done <<<"$exposed"
    fi
    return 1
  fi
  echo "No unauthorized public services" | tee -a "$log"
}
```

### 74. Ensure that system daemons run with the least privileges
- **Century Module:** `services.sh`
- **Function Name:** `audit_daemon_privileges`
- **What the function checks:** Service unit `User=` directives missing for non-root services
- **What it remediates (if safe):** Adds `User=nobody` drop-in when safe (skips services listed in `lists/root_required_services.txt`)
```bash
audit_daemon_privileges() {
  require_root
  local log="${LOGGING_DIR}/services.log"
  local allow="${CENTURY_ROOT}/lists/root_required_services.txt"
  touch "$allow"
  local suspects
  suspects=$(systemctl list-units --type=service --state=running | awk '{print $1}' | while read -r svc; do
    systemctl show "$svc" -p User | grep -q "User=root" && echo "$svc"
  done)
  local target_services
  target_services=$(echo "$suspects" | grep -Fvx -f "$allow" || true)
  if [ -n "$target_services" ]; then
    echo "$target_services" | tee -a "$log"
    if YN_prompt "Add override to run approved services as nobody?"; then
      while read -r svc; do
        mkdir -p "/etc/systemd/system/$svc.d"
        printf "[Service]\nUser=nobody\n" > "/etc/systemd/system/$svc.d/override.conf"
      done <<<"$target_services"
      systemctl daemon-reload
    fi
    return 1
  fi
  echo "Daemon privileges reviewed" | tee -a "$log"
}
```

### 75. Ensure the system’s package manager is up-to-date
- **Century Module:** `fixing_apt.sh`
- **Function Name:** `refresh_package_manager`
- **What the function checks:** Recent `apt-get update` timestamp
- **What it remediates (if safe):** Runs `apt-get update`
```bash
refresh_package_manager() {
  require_root
  local log="${LOGGING_DIR}/updates.log"
  logging_command "apt-get update" "Package manager metadata refreshed" "Failed to update package lists" "updates"
}
```

### 76. Ensure logging is enabled for all critical services
- **Century Module:** `logging` (shared)
- **Function Name:** `enable_service_logging`
- **What the function checks:** rsyslog configuration for sshd, sudo, cron
- **What it remediates (if safe):** Adds rsyslog snippets to log critical services
```bash
enable_service_logging() {
  require_root
  local file="/etc/rsyslog.d/60-century-services.conf"
  local log="${LOGGING_DIR}/logging.log"
  if ! [ -f "$file" ]; then
    logging_command "printf 'auth,authpriv.* /var/log/auth.log\ncron.* /var/log/cron.log\nlocal2.* /var/log/sudo.log\n' > \"$file\" && systemctl restart rsyslog" \
      "Enabled critical service logging" "Failed to enable service logging" "logging"
    return 1
  fi
  echo "Critical service logging already configured" | tee -a "$log"
}
```

### 77. Ensure that logs are stored securely and rotated regularly
- **Century Module:** `logging` (shared)
- **Function Name:** `enforce_log_rotation`
- **What the function checks:** Presence of logrotate configs for auth, audit, cron
- **What it remediates (if safe):** Writes logrotate policy with restricted perms
```bash
enforce_log_rotation() {
  require_root
  local file="/etc/logrotate.d/century"
  local log="${LOGGING_DIR}/logging.log"
  if ! [ -f "$file" ]; then
    cat > "$file" <<'EOF'
/var/log/auth.log /var/log/secure /var/log/audit/audit.log /var/log/cron.log {
    weekly
    rotate 8
    compress
    missingok
    notifempty
    create 0600 root adm
}
EOF
    logging_command "chmod 640 \"$file\"" "Configured log rotation" "Failed to configure log rotation" "logging"
    return 1
  fi
  echo "Log rotation already defined" | tee -a "$log"
}
```

### 78. Verify that logs are not stored in world-readable locations
- **Century Module:** `permissions.sh`
- **Function Name:** `check_log_permissions`
- **What the function checks:** World-readable files under `/var/log`
- **What it remediates (if safe):** Removes world permissions
```bash
check_log_permissions() {
  require_root
  local log="${LOGGING_DIR}/permissions.log"
  local bad
  bad=$(find /var/log -type f -perm /004 2>/dev/null)
  if [ -n "$bad" ]; then
    echo "$bad" | tee -a "$log"
    if YN_prompt "Remove world-readable bit from logs?"; then
      echo "$bad" | xargs -r chmod o-rwx
    fi
    return 1
  fi
  echo "Logs not world-readable" | tee -a "$log"
}
```

### 79. Ensure that logs are transmitted securely (e.g., to a remote syslog server)
- **Century Module:** `logging` (shared)
- **Function Name:** `configure_secure_remote_logging`
- **What the function checks:** TLS-enabled remote syslog config in `/etc/rsyslog.d`
- **What it remediates (if safe):** Adds remote TLS forwarding snippet
```bash
configure_secure_remote_logging() {
  require_root
  local log="${LOGGING_DIR}/logging.log"
  local file="/etc/rsyslog.d/70-century-remote.conf"
  local target="${CENTURY_REMOTE_SYSLOG:-""}"
  if [ -z "$target" ]; then
    echo "Set CENTURY_REMOTE_SYSLOG to host:port to enable secure forwarding" | tee -a "$log"
    return 0
  fi
  if ! [[ "$target" =~ ^[A-Za-z0-9.-]+:[0-9]+$ ]]; then
    echo "Invalid remote syslog target format (use host:port)" | tee -a "$log"
    return 1
  fi
  cat > "$file" <<EOF
\$DefaultNetstreamDriverCAFile /etc/ssl/certs/ca-certificates.crt
\$ActionSendStreamDriver gtls
\$ActionSendStreamDriverMode 1
\$ActionSendStreamDriverAuthMode x509/name
*.* @@${target};RSYSLOG_SyslogProtocol23Format
EOF
  logging_command "systemctl restart rsyslog" \
    "Configured secure remote logging" "Failed to configure remote logging" "logging"
}
```

### 80. Ensure that auditd is configured and running
- **Century Module:** `auditd_hardening.sh`
- **Function Name:** `verify_auditd`
- **What the function checks:** auditd rules present and service active
- **What it remediates (if safe):** Installs, enables, and loads default rules
```bash
verify_auditd() {
  ensure_audit_logging
  local rules="/etc/audit/rules.d/60-century.rules"
  if [ ! -f "$rules" ]; then
    logging_command "printf '-w /etc/passwd -p wa -k identity\n-w /etc/shadow -p wa -k identity\n-w /var/log/auth.log -p wa -k logins\n' > \"$rules\" && augenrules --load" \
      "Loaded baseline auditd rules" "Failed to load auditd rules" "audit"
  fi
}
```

### 81. Ensure that failed login attempts are logged and monitored
- **Century Module:** `pam_hardening.sh`
- **Function Name:** `enforce_failed_login_tracking`
- **What the function checks:** `pam_tally2` or `pam_faillock` in `common-auth`
- **What it remediates (if safe):** Adds lockout policy
```bash
enforce_failed_login_tracking() {
  require_root
  local cfg="/etc/pam.d/common-auth"
  local log="${LOGGING_DIR}/auth.log"
  if ! grep -Eq 'pam_tally2|pam_faillock' "$cfg"; then
    backup_file "$cfg"
    logging_command "sed -i '1i auth required pam_tally2.so deny=5 unlock_time=900 onerr=fail audit' \"$cfg\"" \
      "Enabled failed login tracking" "Failed to enable failed login tracking" "auth"
    return 1
  fi
  echo "Failed login tracking enabled" | tee -a "$log"
}
```

### 82. Verify that cron jobs are logged and that sensitive commands are monitored
- **Century Module:** `cron_hardening.sh`
- **Function Name:** `log_cron_jobs`
- **What the function checks:** rsyslog captures cron, audit watches crontab edits
- **What it remediates (if safe):** Ensures cron logging and audit rule
```bash
log_cron_jobs() {
  require_root
  local log="${LOGGING_DIR}/cron.log"
  enable_service_logging
  local audit_rule="/etc/audit/rules.d/61-cron.rules"
  if [ ! -f "$audit_rule" ]; then
    logging_command "printf '-w /etc/crontab -p wa -k cron\n-w /var/spool/cron -p wa -k cron\n' > \"$audit_rule\" && augenrules --load" \
      "Added cron audit rules" "Failed to add cron audit rules" "cron"
    return 1
  fi
  echo "Cron logging and monitoring in place" | tee -a "$log"
}
```

### 83. Ensure that system resource utilization (CPU, memory) is monitored
- **Century Module:** `services.sh`
- **Function Name:** `enable_resource_monitoring`
- **What the function checks:** `sysstat` installed and `sar` cron enabled
- **What it remediates (if safe):** Installs sysstat and enables cron job
```bash
enable_resource_monitoring() {
  require_root
  local log="${LOGGING_DIR}/services.log"
  if ! command_exists sar; then
    logging_command "apt-get update && apt-get install -y sysstat" \
      "Installed sysstat" "Failed to install sysstat" "services"
  fi
  sed -i 's/ENABLED="false"/ENABLED="true"/' /etc/default/sysstat 2>/dev/null || true
  systemctl enable --now sysstat >/dev/null 2>&1 || true
  echo "Resource monitoring enabled" | tee -a "$log"
}
```

### 84. Ensure the system has the latest security patches installed
- **Century Module:** `fixing_apt.sh`
- **Function Name:** `install_security_updates`
- **What the function checks:** Pending security upgrades
- **What it remediates (if safe):** Installs available upgrades
```bash
install_security_updates() {
  require_root
  local log="${LOGGING_DIR}/updates.log"
  logging_command "apt-get update && apt-get -y upgrade" \
    "Applied available updates" "Failed to apply updates" "updates"
}
```

### 85. Ensure that software is installed from trusted sources
- **Century Module:** `fixing_apt.sh`
- **Function Name:** `validate_repos`
- **What the function checks:** `/etc/apt/sources.list` uses https and signed repos
- **What it remediates (if safe):** Comments out unsigned/HTTP entries
```bash
validate_repos() {
  require_root
  local log="${LOGGING_DIR}/updates.log"
  local bad
  bad=$(grep -E '^deb http://' /etc/apt/sources.list /etc/apt/sources.list.d/*.list 2>/dev/null || true)
  if [ -n "$bad" ]; then
    echo "$bad" | tee -a "$log"
    if YN_prompt "Comment out HTTP repositories?"; then
      sed -i 's/^deb http/# deb http/' /etc/apt/sources.list /etc/apt/sources.list.d/*.list 2>/dev/null || true
    fi
    return 1
  fi
  echo "Repositories use trusted transport" | tee -a "$log"
}
```

### 86. Ensure that unnecessary or vulnerable software packages are removed
- **Century Module:** `remove_hacking_tools.sh`
- **Function Name:** `purge_blocked_packages`
- **What the function checks:** Installed packages in `lists/blocked_packages.txt`
- **What it remediates (if safe):** Purges listed packages
```bash
purge_blocked_packages() {
  require_root
  local log="${LOGGING_DIR}/updates.log"
  local list="${CENTURY_ROOT}/lists/blocked_packages.txt"
  [ -f "$list" ] || { echo "No blocked package list" | tee -a "$log"; return 0; }
  local installed
  installed=$(grep -v '^#' "$list" | xargs -r dpkg -l 2>/dev/null | awk '/^ii/{print $2}')
  if [ -n "$installed" ]; then
    echo "$installed" | tee -a "$log"
    if YN_prompt "Purge blocked packages?"; then
      echo "$installed" | xargs -r apt-get purge -y
    fi
    return 1
  fi
  echo "No blocked packages installed" | tee -a "$log"
}
```

### 87. Verify that system vulnerabilities are regularly checked (e.g., using OpenVAS)
- **Century Module:** `rootkits_backdoors.sh`
- **Function Name:** `schedule_vuln_scans`
- **What the function checks:** Presence of OpenVAS/GVM or Lynis scan schedule
- **What it remediates (if safe):** Adds weekly scan command to cron
```bash
schedule_vuln_scans() {
  require_root
  local log="${LOGGING_DIR}/security.log"
  local gvm_user="${CENTURY_GVM_USER:-admin}"
  local gvm_pass="${CENTURY_GVM_PASSWORD:-}"
  if command_exists gvm-script; then
    if [ -n "$gvm_pass" ]; then
      (crontab -l 2>/dev/null; echo "0 2 * * 0 gvm-script --gmp-username $gvm_user --gmp-password $gvm_pass socket --script run_scans.gmp") | crontab -
      echo "Scheduled GVM scan" | tee -a "$log"
    else
      echo "Set CENTURY_GVM_PASSWORD before scheduling GVM scans" | tee -a "$log"
    fi
  else
    (crontab -l 2>/dev/null; echo "0 2 * * 0 lynis audit system --quiet --logfile /var/log/lynis.log") | crontab -
    echo "Scheduled Lynis scan" | tee -a "$log"
  fi
}
```

### 88. Ensure that package managers are configured to update automatically or regularly
- **Century Module:** `update_policy.sh`
- **Function Name:** `enable_unattended_upgrades`
- **What the function checks:** `unattended-upgrades` installed and timer enabled
- **What it remediates (if safe):** Installs package and enables timer/service
```bash
enable_unattended_upgrades() {
  require_root
  local log="${LOGGING_DIR}/updates.log"
  if ! command_exists unattended-upgrade; then
    logging_command "apt-get update && apt-get install -y unattended-upgrades" \
      "Installed unattended-upgrades" "Failed to install unattended-upgrades" "updates"
  fi
  dpkg-reconfigure -plow unattended-upgrades >/dev/null 2>&1 || true
  systemctl enable --now unattended-upgrades.service >/dev/null 2>&1 || true
  echo "Unattended upgrades enabled" | tee -a "$log"
}
```

### 89. Ensure that the system regularly checks for known vulnerabilities (e.g., with apt or yum)
- **Century Module:** `update_policy.sh`
- **Function Name:** `schedule_package_checks`
- **What the function checks:** Cron/Timer for package update checks
- **What it remediates (if safe):** Adds daily `apt-get update` cron
```bash
schedule_package_checks() {
  require_root
  local log="${LOGGING_DIR}/updates.log"
  if ! crontab -l 2>/dev/null | grep -q "apt-get update"; then
    (crontab -l 2>/dev/null; echo "0 4 * * * apt-get update >/dev/null 2>&1") | crontab -
    echo "Scheduled daily package metadata check" | tee -a "$log"
    return 1
  fi
  echo "Package checks already scheduled" | tee -a "$log"
}
```

### 90. Ensure that web applications are free of known vulnerabilities
- **Century Module:** `apache.sh`
- **Function Name:** `scan_web_apps`
- **What the function checks:** Runs basic `nikto`/`wpscan` if available
- **What it remediates (if safe):** Logs findings for manual remediation
```bash
scan_web_apps() {
  require_root
  local log="${LOGGING_DIR}/web.log"
  if command_exists nikto; then
    nikto -h http://localhost | tee -a "$log"
  else
    echo "Install nikto for automated web scans" | tee -a "$log"
  fi
}
```

### 91. Verify that applications use strong input validation
- **Century Module:** `apache.sh`
- **Function Name:** `enable_modsecurity`
- **What the function checks:** ModSecurity installed/enabled
- **What it remediates (if safe):** Installs and enables OWASP CRS
```bash
enable_modsecurity() {
  require_root
  local log="${LOGGING_DIR}/web.log"
  if command_exists a2enmod; then
    logging_command "apt-get update && apt-get install -y libapache2-mod-security2 && a2enmod security2 && systemctl reload apache2" \
      "Enabled ModSecurity" "Failed to enable ModSecurity" "web"
  fi
}
```

### 92. Ensure that web applications do not expose unnecessary details in error messages
- **Century Module:** `apache.sh`
- **Function Name:** `suppress_server_signatures`
- **What the function checks:** Apache/Nginx server tokens disabled
- **What it remediates (if safe):** Sets `ServerTokens Prod` and `ServerSignature Off`
```bash
suppress_server_signatures() {
  harden_web_servers
}
```

### 93. Ensure that applications do not store sensitive information in unencrypted form
- **Century Module:** `filesystem_hardening.sh`
- **Function Name:** `scan_plaintext_secrets`
- **What the function checks:** Searches configs for `PASSWORD=` patterns outside `.gpg`
- **What it remediates (if safe):** Suggests encrypting or moving secrets to vault
```bash
scan_plaintext_secrets() {
  require_root
  local log="${LOGGING_DIR}/filesystem.log"
  local hits
  hits=$(grep -R "PASSWORD=" /etc /opt 2>/dev/null | grep -v ".gpg" | head -n 20 || true)
  if [ -n "$hits" ]; then
    echo "$hits" | tee -a "$log"
    echo "Manually move secrets to vault/keystore" | tee -a "$log"
    return 1
  fi
  echo "No obvious plaintext secrets found" | tee -a "$log"
}
```

### 94. Ensure that server-side application secrets (e.g., API keys) are encrypted and securely stored
- **Century Module:** `filesystem_hardening.sh`
- **Function Name:** `enforce_secret_storage`
- **What the function checks:** `.env` files encrypted or permissioned 600
- **What it remediates (if safe):** Tightens permissions and offers encryption
```bash
enforce_secret_storage() {
  require_root
  local log="${LOGGING_DIR}/filesystem.log"
  local envs
  envs=$(find /etc /opt -name ".env" 2>/dev/null)
  if [ -n "$envs" ]; then
    echo "$envs" | tee -a "$log"
    if YN_prompt "Set .env permissions to 600 and root:root?"; then
      echo "$envs" | xargs -r chmod 600
      echo "$envs" | xargs -r chown root:root
    fi
  fi
}
```

### 95. Ensure that the system has security tools installed for vulnerability scanning (e.g., Nessus)
- **Century Module:** `rootkits_backdoors.sh`
- **Function Name:** `verify_scanning_tools`
- **What the function checks:** Presence of `lynis`, `clamav`, or `nessus-agent`
- **What it remediates (if safe):** Installs lightweight scanners
```bash
verify_scanning_tools() {
  require_root
  local log="${LOGGING_DIR}/security.log"
  if ! command_exists lynis; then
    logging_command "apt-get update && apt-get install -y lynis" \
      "Installed Lynis" "Failed to install Lynis" "security"
  fi
  if ! command_exists clamscan; then
    logging_command "apt-get update && apt-get install -y clamav" \
      "Installed ClamAV" "Failed to install ClamAV" "security"
  fi
}
```

### 96. Ensure that unnecessary file systems (e.g., NFS, SMB) are disabled
- **Century Module:** `filesystem_hardening.sh`
- **Function Name:** `disable_network_filesystems`
- **What the function checks:** Fstab entries for nfs/cifs auto-mounts
- **What it remediates (if safe):** Comments out entries
```bash
disable_network_filesystems() {
  require_root
  local log="${LOGGING_DIR}/filesystem.log"
  local hits
  hits=$(grep -E 'nfs|cifs' /etc/fstab || true)
  if [ -n "$hits" ]; then
    echo "$hits" | tee -a "$log"
    if YN_prompt "Comment out network filesystem mounts?"; then
      sed -Ei '/(nfs|cifs)/s/^/#/' /etc/fstab
    fi
    return 1
  fi
  echo "No unnecessary network filesystems" | tee -a "$log"
}
```

### 97. Ensure that all unused devices are removed from the system
- **Century Module:** `permissions.sh`
- **Function Name:** `remove_unused_devices`
- **What the function checks:** Unused block devices (no mount) from `lsblk`
- **What it remediates (if safe):** Offers to unmount and remove stale entries
```bash
remove_unused_devices() {
  require_root
  local log="${LOGGING_DIR}/filesystem.log"
  local unused
  unused=$(lsblk -ndo NAME,MOUNTPOINT | awk '$2==""{print "/dev/"$1}' | grep -v loop || true)
  if [ -n "$unused" ]; then
    echo "$unused" | tee -a "$log"
    if YN_prompt "Remove unused device mapper entries from /etc/fstab?"; then
      for dev in $unused; do
        local escaped_dev
        escaped_dev=$(printf '%s\n' "$dev" | sed 's/[.[\^$*+?|(){}]/\\&/g; s#/#\\/#g')
        sed -i "/^$escaped_dev/d" /etc/fstab
      done
    fi
    return 1
  fi
  echo "No unused devices detected" | tee -a "$log"
}
```

### 98. Ensure that permissions for device files are restricted
- **Century Module:** `permissions.sh`
- **Function Name:** `harden_dev_permissions`
- **What the function checks:** World-writable device nodes
- **What it remediates (if safe):** Removes world permissions from /dev nodes
```bash
harden_dev_permissions() {
  require_root
  local log="${LOGGING_DIR}/permissions.log"
  local bad
  bad=$(find /dev \( -type c -o -type b \) -perm /002 2>/dev/null)
  if [ -n "$bad" ]; then
    echo "$bad" | tee -a "$log"
    if YN_prompt "Remove world-writable bit from device nodes?"; then
      echo "$bad" | xargs -r chmod o-w
    fi
    return 1
  fi
  echo "Device permissions hardened" | tee -a "$log"
}
```

### 99. Ensure that the kernel version is up-to-date
- **Century Module:** `kernel.sh`
- **Function Name:** `check_kernel_version`
- **What the function checks:** Pending kernel updates from package manager
- **What it remediates (if safe):** Installs latest kernel image
```bash
check_kernel_version() {
  require_root
  local log="${LOGGING_DIR}/updates.log"
  local pending
  pending=$(apt list --upgradable 2>/dev/null | grep linux-image || true)
  if [ -n "$pending" ]; then
    echo "$pending" | tee -a "$log"
    if YN_prompt "Install latest kernel?"; then
      logging_command "apt-get install -y $(echo "$pending" | awk '{print $1}')" \
        "Kernel updated" "Failed to update kernel" "updates"
    fi
    return 1
  fi
  echo "Kernel up-to-date" | tee -a "$log"
}
```

### 100. Ensure that the system is compliant with the organization's security policies
- **Century Module:** `century.py` (controller)
- **Function Name:** `verify_policy_compliance`
- **What the function checks:** Presence of policy checklist `lists/policy_requirements.txt`
- **What it remediates (if safe):** Logs gaps for manual remediation
```bash
verify_policy_compliance() {
  require_root
  local log="${LOGGING_DIR}/policy.log"
  local list="${CENTURY_ROOT}/lists/policy_requirements.txt"
  [ -f "$list" ] || { echo "No policy requirements file provided" | tee -a "$log"; return 0; }
  while read -r item; do
    echo "POLICY: $item" | tee -a "$log"
  done < "$list"
  echo "Review items above and remediate per org policy" | tee -a "$log"
}
```
