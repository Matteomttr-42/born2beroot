# Born2beRoot: Study Guide

**Debian, mandatory part · Subject version 5.2**

A guide to understand the project and check your work.
It is a study aid, **not** a copy-paste solution: at the defense you must explain every step.

**How to use it:** for each section, read the goal, try it yourself, then check your result.
Use `man <command>` often. Replace `<login>` with your own 42 login.
Always check the current subject for the final rules.

---

## Table of contents

0. [Final checklist](#0-final-checklist)
1. [Installation](#1-installation)
2. [Base packages](#2-base-packages)
3. [Users and groups](#3-users-and-groups)
4. [SSH](#4-ssh)
5. [Firewall (UFW)](#5-firewall-ufw)
6. [Password expiry](#6-password-expiry)
7. [Password quality (PAM)](#7-password-quality-pam)
8. [Sudo rules](#8-sudo-rules)
9. [Change all passwords](#9-change-all-passwords)
10. [Monitoring script](#10-monitoring-script)
11. [Cron and wall](#11-cron-and-wall)
12. [Signature and submission](#12-signature-and-submission)
13. [Defense: what to prepare](#13-defense-what-to-prepare)
14. [Questions and short answers](#14-questions-and-short-answers)
15. [Common mistakes](#15-common-mistakes)

---

## 0. Final checklist

- [ ] Debian stable (no testing or unstable), **no graphical interface** (grade 0 otherwise)
- [ ] AppArmor running at boot
- [ ] At least 2 encrypted LVM partitions
- [ ] SSH on port **4242**, root login impossible
- [ ] UFW active at boot, only port **4242** open
- [ ] Hostname is `<login>42`
- [ ] User `<login>` is in the groups `sudo` and `user42`
- [ ] Password expiry and quality rules (sections 6 and 7)
- [ ] Sudo rules (section 8)
- [ ] `monitoring.sh` in bash, shown with `wall` at boot and every 10 minutes
- [ ] All passwords changed after the configuration (root too)
- [ ] `README.md` and `signature.txt` at the root of the Git repository
- [ ] The VM is **never** in Git, and no snapshot exists at the start of a defense

---

## 1. Installation

Create the VM in VirtualBox (or UTM if you cannot use VirtualBox):
Linux, Debian 64-bit, at least 1 CPU, 1 GB RAM, 30 GB disk.

In the Debian installer:

| Step | Choice |
|---|---|
| Menu | **Install** (not "Graphical install") |
| Language, location, keyboard | Your choice |
| Hostname | `<login>42` |
| Domain | Empty |
| Root password | Strong password (see rules below) |
| Full name and username | `<login>` |
| User password | Strong password, **different** from root |
| Partitioning method | **Guided - use entire disk and set up encrypted LVM** |
| Disk | The first disk |
| Scheme | **Separate /home partition** |
| Encryption passphrase | Strong passphrase (20+ characters is a good habit) |
| Write changes to disk | Yes |
| Extra installation media | No |
| Mirror country | Your choice |
| Archive mirror | `deb.debian.org` |
| HTTP proxy | Empty |
| Package usage survey | No |
| Software to install | See the warning below |
| GRUB boot loader | Yes |
| Boot device | `/dev/sda` |
| Finish | Continue (reboot) |

**Software selection (important)**
- **Untick** "Debian desktop environment" and "GNOME" (or any other desktop).
- Keep "SSH server" and "standard system utilities" ticked.
- A graphical interface gives you **0**.

**Password rules (apply them from the start)**
- At least 10 characters
- At least 1 uppercase letter, 1 lowercase letter, 1 number
- No more than 3 identical characters in a row
- Does not contain the user name
- A special character is **not** required by the subject

**At boot:** enter the disk passphrase, then your login and password.

**Check later**
```bash
lsblk                 # shows the crypt and lvm layout
sudo aa-status        # AppArmor is loaded
```

---

## 2. Base packages

Become root once with `su -`, then prefer `sudo` from your normal user.

```bash
su -
apt update
apt install -y sudo vim ufw libpam-pwquality openssh-server
exit
```

| Package | Why |
|---|---|
| `sudo` | Run commands as root, with logs |
| `ufw` | Simple firewall |
| `libpam-pwquality` | Creates the `pam_pwquality.so` line (password quality) |
| `openssh-server` | Creates `/etc/ssh/sshd_config` |

> Install `openssh-server` **before** you edit `sshd_config`.
> Otherwise your editor creates an **empty** file and the default configuration is missing.

**Check:** `dpkg -l openssh-server libpam-pwquality`. Each line must start with `ii`.

**Defense question: `apt` vs `aptitude`?**
`apt` is a simple command-line tool. `aptitude` is a higher-level tool with a **text** interface
(not graphical) and a better dependency resolver. Both use `dpkg` underneath.

---

## 3. Users and groups

**Goal:** create the group `user42` and add your user to `sudo` and `user42`.

```bash
sudo groupadd user42
sudo usermod -aG sudo,user42 <login>    # -a is vital: without it you lose your other groups
getent group sudo
getent group user42
groups <login>
```

Log out and log in again so the groups become active.

**Notes**
- Primary group: the main group of a user (by default, same name as the user).
- Secondary groups: extra groups that give extra rights.
- The `sudo` group: users allowed to run commands as root (logged and safer).

---

## 4. SSH

**Goal:** SSH on port 4242, root login impossible.

```bash
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak     # backup first
sudo vim /etc/ssh/sshd_config
```

In the file:
- `Port 4242` (remove the `#`)
- `PermitRootLogin no` (remove the `#`)
  - `prohibit-password` is **not enough**: root could still use an SSH key.

```bash
sudo systemctl restart ssh
sudo ss -tunlp | grep 4242
sudo sshd -T | grep -iE "^(port|permitrootlogin)"
```

Expected: `port 4242` and `permitrootlogin no`.

**VirtualBox port forwarding** (to connect from your computer):
VM Settings > Network > Advanced > Port Forwarding > add a rule.

| Name | Protocol | Host IP | Host port | Guest IP | Guest port |
|---|---|---|---|---|---|
| ssh | TCP | (empty) | 4242 | (empty) | 4242 |

Test from your computer: `ssh <login>@127.0.0.1 -p 4242`.

**Defense questions**
- What is SSH? An encrypted remote connection. Telnet sends text in clear.
- Why forbid root login? Everyone knows `root` exists, so an attacker only needs to guess the password.
- What does a pipe `|` do? It sends the output of one command to the input of another.

---

## 5. Firewall (UFW)

**Goal:** UFW active at boot, only port 4242 open.
Best order: **allow first, then enable.**

```bash
sudo ufw allow 4242
sudo ufw enable
sudo ufw status numbered
systemctl is-enabled ufw       # must say: enabled
```

Expected: `Status: active`, `4242` ALLOW for IPv4 and IPv6, **no other port**.
Remove a wrong rule with `sudo ufw delete <number>`.
`ufw reload` and `service ufw start` are not needed after `enable`.

**Defense questions:** What is a firewall? Why only one port?
(Fewer open doors means a smaller attack surface.)

---

## 6. Password expiry

**Goal:** expire every 30 days, minimum 2 days between changes, warning 7 days before.

**Defaults for new users** (`/etc/login.defs`):
```bash
sudo vim /etc/login.defs
```
- `PASS_MAX_DAYS 30`
- `PASS_MIN_DAYS 2`
- `PASS_WARN_AGE 7`

**Existing users** are **not** changed by `login.defs`. Use `chage` (`man chage`):
```bash
sudo chage -M 30 -m 2 -W 7 <login>     # -M max, -m min (lowercase!), -W warning
sudo chage -M 30 -m 2 -W 7 root
sudo chage -l <login>
sudo chage -l root
grep -E "^PASS_(MAX|MIN|WARN)" /etc/login.defs
```

---

## 7. Password quality (PAM)

**Goal:** apply the subject rules (length, character types, repeats, user name,
difference from the old password, also for root).

```bash
sudo cp /etc/pam.d/common-password /etc/pam.d/common-password.bak
sudo vim /etc/pam.d/common-password
```

Find the line with `pam_pwquality.so`. It must be **one single line**, above `pam_unix.so`.
Add these options at the **end of the same line** (keep `retry=3`):

```
minlen=10 ucredit=-1 lcredit=-1 dcredit=-1 maxrepeat=3 usercheck=1 difok=7 enforce_for_root
```

| Option | Meaning |
|---|---|
| `minlen=10` | At least 10 characters |
| `ucredit=-1` | At least 1 uppercase (negative means "at least") |
| `lcredit=-1` | At least 1 lowercase |
| `dcredit=-1` | At least 1 digit |
| `maxrepeat=3` | Refuse more than 3 identical characters in a row |
| `usercheck=1` | The password must not contain the user name |
| `difok=7` | 7 characters different from the old password |
| `enforce_for_root` | The rules also apply to root |

**Notes**
- `difok` does not apply to root (the subject says so).
- A wrong option name is **silently ignored**. Read the line slowly.
- Keep a root session open while testing.

**Test with a temporary user**
```bash
sudo adduser testuser
sudo passwd testuser     # try: too short, no uppercase, no digit, 4 same letters, contains "testuser"
sudo userdel -r testuser
```

**Defense questions:** What is PAM? Why does the quality check come before `pam_unix.so`?

---

## 8. Sudo rules

**Goal:** 3 attempts, custom bad-password message, input and output logs in `/var/log/sudo/`,
TTY mode, restricted `secure_path`.

```bash
sudo mkdir /var/log/sudo
sudo visudo -f /etc/sudoers.d/sudo_config       # no dot in the file name
```

Content:
```
Defaults	passwd_tries=3
Defaults	badpass_message="Your password is incorrect!"
Defaults	log_input
Defaults	log_output
Defaults	iolog_dir="/var/log/sudo"
Defaults	requiretty
Defaults	secure_path="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/snap/bin"
```

**Check**
```bash
ls -l /etc/sudoers.d/                          # mode -r--r----- (0440), owner root
sudo chmod 0440 /etc/sudoers.d/sudo_config     # only if the mode is wrong
sudo visudo -c                                 # must report OK
sudo -k; sudo ls                               # wrong password 3 times: your message, then stop
sudo ls -R /var/log/sudo                       # log files must exist
```

**Notes**
- Always use `visudo`: it checks the syntax before saving.
- `iolog_dir` is the folder for input/output logs. `logfile` is a plain text log. They are different.
- `requiretty` is a security rule: sudo needs a real terminal.

---

## 9. Change all passwords

After the configuration, change the password of **every** account, root included.

```bash
sudo passwd root
passwd                       # as <login> (the 2-day minimum can block you; or use "sudo passwd <login>")
```

- Use **different** passwords for root and `<login>`.
- If root changes a user's password, `difok` is not checked (the old password is unknown).
- Test a bad password first: it must be refused. Then enter a good one.
- Keep the passwords and the disk passphrase in a safe place **outside** the VM.

**Check:** `sudo chage -l <login>` ("Last password change" is today).

---

## 10. Monitoring script

Write it **yourself**. Test each command alone in the terminal, then store the values in variables.
The subject example shows the exact output format. No error may be printed.

Location: `/usr/local/bin/monitoring.sh`. First line: `#!/bin/bash`.

```bash
sudo vim /usr/local/bin/monitoring.sh
sudo chmod +x /usr/local/bin/monitoring.sh
sudo /usr/local/bin/monitoring.sh
```

| Information | Tools to study |
|---|---|
| Architecture, kernel | `uname` |
| Physical CPUs | `lscpu`, `/proc/cpuinfo` |
| Virtual CPUs | `nproc` |
| RAM used / total / % | `free`, `awk` |
| Disk used / total / % | `df`, `awk` |
| CPU load % | `vmstat`, `awk` |
| Last boot | `who -b` |
| LVM active | `lsblk` |
| TCP connections | `ss`, `grep`, `wc` |
| Users logged in | `who`, `wc` |
| IPv4 and MAC | `hostname -I`, `ip link` |
| Sudo commands | `journalctl _COMM=sudo` |

**Points to understand**
- `printf` with `%s`: the value is an argument, so a `%` inside a value cannot break the output.
- `df` with `/^\/dev\//`: only real volumes are counted, `tmpfs` is excluded.
- `vmstat 1 2` + `tail -n 1`: the last line is the **current** value (the first one is the average since boot). `us + sy` is the CPU used.
- `link/ether` filter: selects the real network card, not `lo`.
- `journalctl` needs root to see all messages (a normal user sees a "Hint" message).
- CPU test: run `yes > /dev/null` in a second terminal, the value must go up. Stop it with `Ctrl+C`.

**Author's version (for comparison only, after writing your own):**
[monitoring.sh](https://github.com/Matteomttr-42/born2beroot/blob/main/monitoring.sh)

---

## 11. Cron and wall

**Goal:** show the output on all terminals at boot and every 10 minutes.

```bash
sudo crontab -e
```

Two lines (full path, identical on both lines):
```
@reboot sleep 5; /usr/local/bin/monitoring.sh | wall -n
*/10 * * * * /usr/local/bin/monitoring.sh | wall -n
```

```bash
sudo crontab -l
systemctl is-active cron
```

**Notes**
- Use **root's** crontab (`sudo crontab -e`), not the user's one.
- `<` reads a file. `|` sends the output of a command. Use the pipe here.
- `*/10 * * * *` means every 10 minutes. `10 * * * *` means only at minute 10 of every hour.
- `@reboot` runs once, at startup. `sleep 5` gives the system time to be ready.
- `wall` writes to **all** terminals. `echo` writes only to yours. `-n` removes the banner (root only).
- `;` always runs the next command. `&&` runs it only if the first one succeeded.

**Stop the script without changing it** (asked at the defense)
- Put `#` in front of the line in `sudo crontab -e`, **or**
- `sudo systemctl stop cron` (restart with `sudo systemctl start cron`).

---

## 12. Signature and submission

1. Finish all tests, then **shut down** the VM completely.
2. Go to the VM folder (for example `~/VirtualBox VMs/<your VM>/`).
3. **Copy** the `.vdi` file elsewhere and use the copy for the defense.
   The signature changes as soon as the VM starts.
4. Compute the SHA1:

   | System | Command |
   |---|---|
   | Linux | `sha1sum file.vdi` |
   | macOS | `shasum file.vdi` |
   | Windows | `certUtil -hashfile file.vdi sha1` |
   | UTM | `shasum <machine>.utm/Images/disk-0.qcow2` |

5. Put only the 40-character hash in `signature.txt`, at the root of the repository.
6. The repository contains `README.md` and `signature.txt` only. **Never the VM.**
7. No snapshot may exist at the start of the defense.

**The README must contain** (subject, "Readme Requirements")
- First line in italics: `*This project has been created as part of the 42 curriculum by <login>.*`
- Sections: Description, Instructions, Resources (with an honest "use of AI" part)
- Project description: OS choice, design choices, and 4 comparisons
  (Debian/Rocky, AppArmor/SELinux, UFW/firewalld, VirtualBox/UTM)
- Your real password policy (30 days, 2 days minimum, 7 days warning, rules of section 7)
- The full path `/usr/local/bin/monitoring.sh` (the script lives in the VM, not in the repository)

---

## 13. Defense: what to prepare

**Be able to show**
```bash
head -n 2 /etc/os-release            # Debian version
sudo aa-status                       # AppArmor
lsblk                                # partitions, crypt, lvm
sudo ufw status                      # firewall
sudo ss -tunlp                       # sshd on 4242
getent group sudo; getent group user42
```

**Create a user and a group**
```bash
sudo adduser newuser
sudo groupadd evaluating
sudo usermod -aG evaluating newuser
getent group evaluating
sudo chage -l newuser                # the password rules apply to the new user
```

**Change the hostname**
```bash
sudo hostnamectl set-hostname newname42
sudo vim /etc/hosts                  # replace the old name on the 127.0.1.1 line
sudo reboot
hostnamectl                          # check
```

**Other tests**
- SSH from your computer on port 4242 works with the user and fails with root.
- A wrong sudo password 3 times shows your custom message.
- Stop `monitoring.sh` without modifying it (section 11), then restart it.
- Be ready to change one line of the script in a few minutes.

---

## 14. Questions and short answers

| Question | Short answer |
|---|---|
| Why Debian? | Beginner friendly, large community, simpler AppArmor and UFW |
| Debian vs Rocky? | Debian: community, `apt`. Rocky: RHEL based, `dnf`, SELinux, firewalld |
| What is AppArmor? | A security module that limits programs with rules based on **file paths** |
| What is SELinux? | Same goal, based on **labels** on files and processes. More precise, more complex |
| What is LVM? | Logical volumes on top of disks, easy to resize. Here also encrypted |
| What is UFW? | A simple interface for the Linux firewall |
| `apt` vs `aptitude`? | See section 2 |
| Why `sudo` and not root? | Least privilege, logs, one command at a time |
| Why is a sudoers file read-only? | A changed rule can give or block root rights |
| What is `cron`? `wall`? | A job scheduler. A command that writes a message to all terminals |
| Why does the signature change when the VM starts? | The disk file changes |
| VirtualBox vs UTM? | VirtualBox: `.vdi`, Windows/Linux/Intel Mac. UTM: `.qcow2`, Apple Silicon |

---

## 15. Common mistakes

| Mistake | Fix |
|---|---|
| Empty `sshd_config` | `openssh-server` was not installed first |
| `PermitRootLogin prohibit-password` | Use `no` |
| `ufw 4242` | Use `ufw allow 4242` |
| Typo in a PAM option (`maxreapet`) | A wrong name is silently ignored: use `maxrepeat` |
| `visudo -c` reports bad permissions | Mode `0440`, owner `root:root` |
| `chmod 0440 etc/sudoers.d/...` | The leading `/` is missing |
| Same password for root and user | Use two different passwords |
| `crontab -e` without `sudo` | That is the user's crontab: use `sudo crontab -e` |
| `wall < script` | Use a pipe: `script \| wall` |
| Placeholder paths in cron | Use the real full path |
| `#!bin/bash` or `#!/bin/sh` | `#!/bin/bash` |
| Script run as a normal user shows a "Hint" | Run it as root |
| `print` instead of `printf` | Use `printf` |
| Working as root all the time | Use `sudo` from your normal user |

---

<div align="center">

**Matteo Mattera** (`mamatter`) · 42 Angoulême · [github.com/Matteomttr-42](https://github.com/Matteomttr-42)

*AI assistance was used to help structure and proofread this guide.*

</div>
