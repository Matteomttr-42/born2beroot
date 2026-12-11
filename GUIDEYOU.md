*This project was carried out personally by Matteo Mattera.*

# Born2beRoot: Universal Study Guide (Debian, mandatory part)

A guide to understand the project and check your work. It is **not** a copy-paste solution.
Replace `<login>` with your 42 <login> everywhere.
 
> The subject says: if you use something you cannot explain, you fail the defense.
> For each step, read the goal, try it yourself, then check it. Use `man <command>`.
> Always check the current subject for the final rules. This guide follows version 5.2.

---

## 0. Final checklist

- [ ] Debian stable, **no graphical interface** (grade 0 otherwise)
- [ ] AppArmor running at boot
- [ ] At least 2 encrypted LVM partitions
- [ ] SSH on port **4242**, **no root <login>**
- [ ] UFW active at boot, only port **4242** open
- [ ] Hostname = `<login>42`
- [ ] User `<login>` in groups `sudo` and `user42`
- [ ] Strong password policy (see section 7)
- [ ] Strong sudo rules (see section 8)
- [ ] `monitoring.sh` in bash, shown with `wall` at boot and every 10 minutes
- [ ] All passwords changed after configuration (root too)
- [ ] `README.md` and `signature.txt` at the root of the Git repository
- [ ] VM never in Git, no snapshot at the start of a defense

---

## 1. Installation (VirtualBox)

Create the VM in VirtualBox (or UTM if you cannot use VirtualBox) (Linux, Debian 64-bit, at least 1 CPU, 1 GB RAM, 30 GB disk).

In the Debian installer:

| Step | Choice |
|---|---|
| Menu | **Install** (not Graphical install) |
| Language, location, keyboard | Your choice |
| Hostname | `<login>42` (<login> + 42) |
| Domain | Empty |
| Root password | Strong password (see rules below) |
| Full name and username | `<login>` |
| User password | Strong password, **different** from root |
| Partitioning method | **Guided - use entire disk and set up encrypted LVM** |
| Disk | The first disk |
| Scheme | **Separate /home partition** |
| Encryption passphrase | Strong passphrase (long, 20+ characters is a good habit) |
| Write changes to disk | Yes |
| Extra installation media | No |
| Mirror country | Your choice |
| Archive mirror | `deb.debian.org` |
| HTTP proxy | Empty |
| Package usage survey | No |
| **Software to install** | See warning below |
| GRUB boot loader | Yes |
| Boot device | `/dev/sda` |
| Finish | Continue (reboot) |

**Software selection (important):**
- **Untick** "Debian desktop environment" and "GNOME" (or any other desktop).
- Keep "SSH server" and "standard system utilities" ticked.
- A graphical interface gives you **0**.

**Password rules (to follow already now):**
- At least 10 characters
- At least 1 uppercase, 1 lowercase, 1 number
- No more than 3 identical characters in a row
- Does not contain the user name
- A special character is **not** required by the subject

**At boot:** enter the disk passphrase, then your <login> and password.

Check later:
```bash
lsblk                 # shows the crypt and lvm layout
sudo aa-status        # AppArmor is loaded
```

---

## 2. Base packages

Become root once with `su -`, then prefer `sudo` from your normal user.

You need: `sudo`, `ufw`, `libpam-pwquality`, `openssh-server`, and an editor.

```bash
su -                       # become root (use sudo afterwards when you can)
apt update
apt install -y sudo vim ufw libpam-pwquality openssh-server
exit
```

Why these packages:
- `sudo`: run commands as root, with logs.
- `ufw`: simple firewall.
- `libpam-pwquality`: creates the `pam_pwquality.so` line (password quality).
- `openssh-server`: creates `/etc/ssh/sshd_config`.

> Install `openssh-server` **before** you edit `sshd_config`.
> If not, `vim` creates an **empty** file and the default one is missing.

Check:
```bash
dpkg -l openssh-server libpam-pwquality     # lines must start with "ii"
```

**Defense question: `apt` vs `aptitude`?**
`apt` is a simple command-line tool. `aptitude` is a higher-level tool with a
**text** interface (not graphical) and a better dependency resolver.
Both use `dpkg` underneath.

---

## 3. Users and groups

Goal: create the group `user42` and add your user to `sudo` and `user42`.

```bash
sudo groupadd user42
sudo usermod -aG sudo,user42 <login>    # -a is vital: without it you lose other groups
getent group sudo
getent group user42
groups <login>
```

Log out and log in again so the groups are active.

Notes:
- Primary group: the main group of a user (default: same name as the user).
- Secondary groups: extra groups that give extra rights.
- The `sudo` group = users allowed to run commands as root (logged and safer).

---

## 4. SSH (port 4242, no root <login>)

Goal: SSH on port 4242, no root <login>.

```bash
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak     # backup first
sudo vim /etc/ssh/sshd_config
```

In the file:
- `Port 4242` (remove the `#`)
- `PermitRoot<login> no` (remove the `#`)
  - `prohibit-password` is **not enough**: root could still use an SSH key.

```bash
sudo systemctl restart ssh
sudo ss -tunlp | grep 4242
sudo sshd -T | grep -iE "^(port|permitroot<login>)"
```

Expected: `port 4242` and `permitroot<login> no`.

**VirtualBox port forwarding** (to connect from your computer):
VM Settings > Network > Advanced > Port Forwarding > add a rule:

| Name | Protocol | Host IP | Host port | Guest IP | Guest port |
|---|---|---|---|---|---|
| ssh | TCP | (empty) | 4242 | (empty) | 4242 |

Test from your computer: `ssh <login>@127.0.0.1 -p 4242`.

**Defense questions:**
- What is SSH? It is an encrypted remote connection. Telnet sends text in clear.
- Why forbid root <login>? Everyone knows `root` exists, so attackers only need to guess the password.
- What does a pipe `|` do? It sends the output of one command to the input of another.

---

## 5. Firewall (UFW)

Goal: UFW active at boot, only port 4242 open.
Best order: **allow first, then enable**.

```bash
sudo ufw allow 4242
sudo ufw enable
sudo ufw status numbered
systemctl is-enabled ufw       # must say: enabled
```

Expected: `Status: active`, `4242` ALLOW for IPv4 and IPv6, **no other port**.
Remove a wrong rule with `sudo ufw delete <number>`.

Notes: `ufw reload` and `service ufw start` are not needed after `enable`.

**Defense questions:** What is a firewall? Why only one port? (Fewer open doors = smaller attack surface.)

---

## 6. Password expiry rules

Goal: expire every 30 days, minimum 2 days between changes, warning 7 days before.

- File `/etc/<login>.defs`: `PASS_MAX_DAYS`, `PASS_MIN_DAYS`, `PASS_WARN_AGE`. This only affects **new** users.
- For **existing** users (your user and root), use `chage` (`man chage`). Be careful: `-m` and `-M` are different.
- Check: `sudo chage -l <user>`.

Default values for **new** users:
```bash
sudo vim /etc/<login>.defs
```
- `PASS_MAX_DAYS 30`
- `PASS_MIN_DAYS 2`
- `PASS_WARN_AGE 7`

Existing users are **not** changed by `<login>.defs`. Use `chage`:
```bash
sudo chage -M 30 -m 2 -W 7 <login>     # -M max, -m min (lowercase!), -W warning
sudo chage -M 30 -m 2 -W 7 root
sudo chage -l <login>
sudo chage -l root
grep -E "^PASS_(MAX|MIN|WARN)" /etc/<login>.defs
```

---

## 7. Password quality rules (PAM)

Goal: the rules of the subject (length, character types, repeats, user name, difference from old password, also for root).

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
| `ucredit=-1` | At least 1 uppercase (negative = "at least") |
| `lcredit=-1` | At least 1 lowercase |
| `dcredit=-1` | At least 1 digit |
| `maxrepeat=3` | Refuse more than 3 identical characters in a row |
| `usercheck=1` | Password must not contain the user name |
| `difok=7` | 7 characters different from the old password |
| `enforce_for_root` | Rules also apply to root |

Notes:
- `difok` does not apply to root (the subject says so).
- A wrong option name is **silently ignored**. Read the line slowly.
- Keep a root session open while testing.

Test with a **test user**:
```bash
sudo adduser testuser
sudo passwd testuser       # try: too short, no uppercase, no digit, 4 same letters, contains "testuser"
sudo userdel -r testuser
```

**Defense questions:** What is PAM? Why is the quality check before `pam_unix.so`?

---

## 8. Sudo rules

Goal: 3 attempts, custom bad-password message, input and output logs in `/var/log/sudo/`, TTY mode, restricted `secure_path`.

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

Check:
```bash
ls -l /etc/sudoers.d/            # mode -r--r----- (0440), owner root
sudo chmod 0440 /etc/sudoers.d/sudo_config     # only if the mode is wrong (note the leading "/")
sudo visudo -c                   # must say: parsed OK
sudo -k; sudo ls                 # type a wrong password 3 times: your message, then stop
sudo ls -R /var/log/sudo         # log files must exist
```

Notes:
- Always use `visudo`. It checks the syntax before saving.
- `iolog_dir` = folder for input/output logs. `logfile` = plain text log. They are different.
- `requiretty` is a security rule: sudo needs a real terminal.

---

## 9. Change all passwords (after the configuration)

After the configuration, change the password of **every** account, root included.

```bash
sudo passwd root
passwd                       # as <login> (the 2-day minimum can block you; root can use "sudo passwd <login>")
```

- Use **different** passwords for root and `<login>`.
- If root changes a user password, `difok` is not checked (the old one is unknown).
- Test a bad password first: it must be refused. Then enter a good one.
- Write the passwords and the disk passphrase down in a safe place **outside** the VM.

Check: `sudo chage -l <login>` ("Last password change" = today).

---

## 10. Monitoring script

Write it **yourself**. Test each command alone in the terminal first, then store values in variables.
The subject example shows the exact output format. Do not print errors.

Location: `/usr/local/bin/monitoring.sh`. First line: `#!/bin/bash`.

```bash
sudo vim /usr/local/bin/monitoring.sh
sudo chmod +x /usr/local/bin/monitoring.sh
sudo /usr/local/bin/monitoring.sh          # no errors allowed
```

Script (understand every line; the defense asks you to explain and change it):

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

[monitoring.sh](https://github.com/Matteomttr-42/born2beroot/blob/main/monitoring.sh)

Notes to explain:
- `printf` with `%s`: the value is an argument, so a `%` in a value cannot break it.
- `df` with `/^\/dev\//`: only real volumes, `tmpfs` is excluded.
- `vmstat 1 2` + `tail -n 1`: the last line is the **current** value (the first line is the average since boot). `us + sy` = CPU used.
- `link/ether` filter: selects the real network card, not `lo`.
- `journalctl` needs root to see all messages (a normal user sees a "Hint" message).
- Test the CPU: run `yes > /dev/null` in a second terminal, the value must go up. Stop with `Ctrl+C`.

---

## 11. Cron and wall (root's crontab)

Goal: show the output on all terminals at boot and every 10 minutes.

```bash
sudo crontab -e
```

Two lines (full path, same on both lines):
```
@reboot sleep 5; /usr/local/bin/monitoring.sh | wall -n
*/10 * * * * /usr/local/bin/monitoring.sh | wall -n
```

```bash
sudo crontab -l
systemctl is-active cron
```

Notes:
- Use **root's** crontab (`sudo crontab -e`), not the user's one.
- `<` reads a file. `|` sends the output of a command. Use the pipe here.
- `*/10 * * * *` = every 10 minutes. `10 * * * *` = only at minute 10 of every hour.
- `@reboot` = once, at startup. `sleep 5` gives the system time to be ready.
- `wall` writes to **all** terminals. `echo` writes only to yours. `-n` removes the banner (root only).
- `;` runs the next command always. `&&` runs it only if the first one succeeded.

**Stop the script without changing it** (the defense asks this):
- Put `#` in front of the line in `sudo crontab -e`, **or**
- `sudo systemctl stop cron` (start again with `sudo systemctl start cron`).

---

## 12. Signature and submission

1. Finish all tests. **Shut down** the VM completely.
2. Go to the VM folder (`~/VirtualBox VMs/<your VM>/`).
3. **Copy** the `.vdi` file to another place and use the copy for the defense.
   The signature changes as soon as the VM starts.
4. Compute SHA1:
   - Linux: `sha1sum file.vdi`
   - macOS: `shasum file.vdi`
   - Windows: `certUtil -hashfile file.vdi sha1`
   - UTM: `shasum <machine>.utm/Images/disk-0.qcow2`
5. Put only the 40-character hash in `signature.txt` at the root of the repository.
6. Repository content: `README.md` and `signature.txt` only. **Never the VM.**
7. No snapshot may exist at the start of the defense.

README must contain (page 12 of the subject):
- First line in italics: `*This project has been created as part of the 42 curriculum by <login>.*`
- Sections: Description, Instructions, Resources (with an honest "Use of AI" part)
- Project description: OS choice, design choices, and 4 comparisons
  (Debian/Rocky, AppArmor/SELinux, UFW/firewalld, VirtualBox/UTM)
- Mention the real password policy (30 days, 2 days minimum, 7 days warning, rules of section 7)
- Mention the full path `/usr/local/bin/monitoring.sh` (the script is in the VM, not in the repository)

---

## 13. Defense: commands to know

- Show the OS, AppArmor, partitions, firewall, SSH port (`aa-status`, `lsblk`, `ufw status`, `ss -tunlp`).
- Create a new user, create a group, add the user to it, and show the password rules apply.
- Change the hostname, edit `/etc/hosts`, reboot, and check (`hostnamectl`).
- Connect with SSH on port 4242 with a user, and show root is refused.
- Show a wrong sudo password message and the logs in `/var/log/sudo/`.
- Explain `monitoring.sh`, stop it without changing it, and make a small change to it.

```bash
head -n 2 /etc/os-release            # Debian version
sudo aa-status                       # AppArmor
lsblk                                # partitions, crypt, lvm
sudo ufw status                      # firewall
sudo ss -tunlp                       # sshd on 4242
getent group sudo; getent group user42
```

**Create a new user and group (asked in the defense):**
```bash
sudo adduser newuser
sudo groupadd evaluating
sudo usermod -aG evaluating newuser
getent group evaluating
sudo chage -l newuser                # password rules apply to the new user
```

**Change the hostname (asked in the defense):**
```bash
sudo hostnamectl set-hostname newname42
sudo vim /etc/hosts                  # replace the old name on the 127.0.1.1 line
sudo reboot
hostnamectl                          # check
```

**Other tests:**
- SSH from your computer on port 4242 works with the user, and fails with root.
- Wrong sudo password 3 times: your custom message.
- Stop `monitoring.sh` without modifying it (section 11), then restart it.
- Be ready to change one line of the script in a few minutes.

---

## 14. Defense questions (short answers to prepare)

- Why Debian? (Easier for beginners, big community, AppArmor and UFW are simpler.)
- Debian vs Rocky? (Debian: community, `apt`. Rocky: RHEL based, `dnf`, SELinux, firewalld.)
- What is AppArmor? (Security module that limits programs with rules based on **file paths**.)
- What is SELinux? (Same goal, based on **labels** on files and processes. More precise, more complex.)
- What is LVM? (Logical volumes on top of disks: easy to resize. Here also encrypted.)
- What is UFW? (A simple interface for the Linux firewall.)
- `apt` vs `aptitude`? (See section 2.)
- Why `sudo` and not root? (Least privilege, logs, one command at a time.)
- Why is a sudoers file read-only? (A wrong or changed rule can give or block root rights.)
- What is `cron`? (A job scheduler.) What is `wall`? (Writes a message to all terminals.)
- Why does the signature change when the VM starts? (The disk file changes.)
- VirtualBox vs UTM? (VirtualBox: `.vdi`, Windows/Linux/Intel Mac. UTM: `.qcow2`, Apple Silicon.)

---

## 15. Common mistakes (from my own project)

| Mistake | Fix |
|---|---|
| Empty `sshd_config` | `openssh-server` was not installed. Install it first. |
| `PermitRoot<login> prohibit-password` | Use `no`. |
| `ufw 4242` | Use `ufw allow 4242`. |
| `maxreapet` (typo) | `maxrepeat`. A wrong name is silently ignored. |
| `visudo -c`: bad permissions | `chmod 0440` and owner `root:root` on the file. |
| `chmod 0440 etc/sudoers.d/...` | Missing the leading `/`. |
| Same password for root and user | Use two different passwords. |
| `crontab -e` without `sudo` | That is the user's crontab. Use `sudo crontab -e`. |
| `wall < bash script` | Use a pipe: `script \| wall`. |
| Example paths in cron (`/chemin/vers/...`) | Use the real full path. |
| `#!bin/bash` or `#!/bin/sh` | `#!/bin/bash` |
| Script run without `sudo`: "Hint" message | Run as root. The count of sudo commands needs root. |
| `print` instead of `printf` | `printf`. |
| Working as root all the time | Use `sudo` from your normal user. |

<div align="center">

mamatter 42Angouleme · [Matteomttr-42](https://github.com/Matteomttr-42)

*AI was used for: structure this guide not for read!*

</div>
