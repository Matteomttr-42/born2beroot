*This project has been created as part of the 42 curriculum by <mamatter>.*

# Born2beRoot

## Description

Born2beRoot is a system administration project. The goal is to create a
first server inside a virtual machine and to follow strict security rules.

The server is a minimal system. It has no graphical interface. The project
teaches the basics of virtualization, disk encryption, user management,
network security, and simple automation.

Main features of the project:

- A virtual machine with encrypted LVM partitions
- An SSH service on port 4242 (root <mamatter> is forbidden)
- A firewall that only allows port 4242
- A strong password policy (minimum of 2 days between changes, warning 7 days before expiration, password must not contain the username, 7 characters different from the previous one (except for root))
- A strict `sudo` configuration
- A user with the `sudo` and `user42` groups
- A bash script, `monitoring.sh`, that shows system information on all
  terminals every 10 minutes

## Instructions

1. Install VirtualBox (or UTM if VirtualBox cannot be used).
2. Create a new virtual machine and install the operating system without a
   graphical interface.
3. Configure the system following the rules of the subject.
4. Get the signature of the virtual disk (`.vdi` file, or `.qcow2` for UTM):

```bash
sha1sum <your_machine>.vdi
```

5. Paste the signature in the `signature.txt` file at the root of the
   repository.

Notes:

- The virtual machine must **never** be added to the Git repository.
- The signature changes when the virtual machine starts. Work on a copy of
  the disk to keep the signature valid for the evaluation.
- No snapshots may exist at the start of an evaluation.

## Project Description

### Operating system choice

The operating system used is **Debian** (latest stable version). Debian is
recommended for beginners in system administration.

### Main design choices

| Topic | Choice |
|-------|--------|
| Partitions | Encrypted LVM with several logical volumes (`/`, `swap`, `/home`) |
| Hostname | `<mamatter>42` |
| Users | `root` and `<mamatter>` (groups: `user42`, `sudo`) |
| SSH | Port 4242, root <mamatter> disabled |
| Firewall | UFW, only port 4242 open, active at startup |
| Security module | AppArmor, running at startup |
| Password policy | Expires every 30 days, minimum 10 characters, uppercase, lowercase, number, no more than 3 identical characters in a row |
| Sudo rules | 3 attempts, custom error message, logs in `/var/log/sudo/`, TTY mode enabled, restricted paths |
| Monitoring | `monitoring.sh` run every 10 minutes with `cron` and `wall`, can be found in the folder ../../usr/local/bin/minotoring.sh |
| Services | Only the minimum: SSH, UFW, sudo, cron |

### Comparisons

**Debian vs Rocky Linux**

| | Debian | Rocky Linux |
|---|--------|-------------|
| Family | Independent, community project | Based on Red Hat Enterprise Linux (RHEL) |
| Package manager | `apt` / `dpkg` | `dnf` / `rpm` |
| Security module | AppArmor | SELinux |
| Firewall tool | UFW | firewalld |
| Advantages | Easy to learn, very large community, many packages | Close to RHEL, popular in companies, strong security by default |
| Disadvantages | Older package versions in stable | More complex to set up, harder for beginners |

**AppArmor vs SELinux**

| | AppArmor | SELinux |
|---|----------|---------|
| Method | Rules based on file paths | Rules based on labels on files and processes |
| Difficulty | Simpler | More complex, but more precise |
| Used by | Debian, Ubuntu | Rocky, RHEL, Fedora |

**UFW vs firewalld**

| | UFW | firewalld |
|---|-----|-----------|
| Goal | Simple interface for the firewall | Firewall manager with zones |
| Difficulty | Very easy | More features, more complex |
| Used by | Debian, Ubuntu | Rocky, RHEL, Fedora |

**VirtualBox vs UTM**

| | VirtualBox | UTM |
|---|------------|-----|
| Platforms | Windows, Linux, macOS (Intel) | macOS (Intel and Apple Silicon) |
| Disk format | `.vdi` | `.qcow2` |
| Advantages | Free, easy, many guides | Works on Apple Silicon (M1/M2/M3) |
| Disadvantages | Limited on Apple Silicon | Fewer guides, fewer features |

## Resources

- [Debian documentation](https://www.debian.org/doc/)
- [Debian Administrator's Handbook](https://debian-handbook.info/)
- [Rocky Linux documentation](https://docs.rockylinux.org/)
- [VirtualBox manual](https://www.virtualbox.org/manual/)
- [UTM documentation](https://docs.getutm.app/)
- [sudo manual](https://www.sudo.ws/docs/man/sudoers.man/)
- [UFW (Ubuntu documentation)](https://help.ubuntu.com/community/UFW)
- [AppArmor (Debian wiki)](https://wiki.debian.org/AppArmor)
- [SELinux (Red Hat documentation)](https://docs.redhat.com/)
- [LVM (Debian wiki)](https://wiki.debian.org/LVM)
- [cron (Debian wiki)](https://wiki.debian.org/cron)

### Use of AI

AI was used as a learning assistant only. It was used to explain concepts
(for example LVM, AppArmor, and the difference between `apt` and
`aptitude`) and to help write this README. The configuration of the virtual
machine and the `monitoring.sh` script were done and tested by the author,
who is able to explain every part during the evaluation.