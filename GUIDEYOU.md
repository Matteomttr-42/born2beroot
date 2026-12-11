# Born2beroot

In first config on first boot

- intaller menu : choose Install
- Select language and localisation : it doesn't matter
- hostname : login+42 "mamatter42"
- domaine : None
- Root password : your password (Majuscule, special character, numbers and 10 de taille)
- full name for the new user : login "mamatter"
- username for your account : login "mamatter"
- password for user : your password (Majuscule, special character, numbers and 10 de taille)
- Partitionning method : Guided - use entire disk and set up encrypted LVM
- Select disk to partitionning : select the first disk
- partitioning : Separate /home partitions
- encryption passphrase : your password (Majuscule, special character, numbers and 20 de taille)
- finish the partitionning
- yes (i don't have the message but the issue is yes !)
- Extra installation media : No
- Mirror country : it doesn't matter
- archive mirror : deb.debian.org
- https proxy : None
- package usage survey : No
- software to install : hits everything except standard system utilities
- grub boot loader : yes
- boot loader : /dev/sda
- reboot : continue

for unlock disk enter your passphrase
and after this enter your login and your password !

Use `su -` to become root
after this :
apt update
apt install -y sudo
apt install -y vim
apt install -y ufw (this is a Firewall on Linux)
sudo apt update
sudo apt-get install libpam-modules libpam-runtime pam

sudo groupadd user42
sudo tail /etc/group
sudo usermod -a -G sudo,user42 mamatter
groups mamatter

exit

sudo apt install -y openssh-server
sudo dpkg -l openssh-server (The line should start with ii)

vim /etc/ssh/sshd_config

in sshd_config file: 
delete # after Port and change the Port to 4242
and delete # after PermitRootLogin and change prohibit-password by no
after this :wq

sudo systemctl restart sshd
ss -tunlp
sshd -T | grep -i permitrootlogin

sudo ufw enable
sudo ufw allow 4242
sudo service ufw start
sudo ufw reload
sudo ufw status

sudo vim /etc/login.defs

in vm settings, choose network and avanced settings
search forwarding and add new port !
- name : ssh
- Protocol : TCP
- Host IP : None
- HostPort : 4242
- Guest IP : None
- Guest Port : 4242

in login.defs file:
Change PASS_MAX_DAYS to 30
Change PASS_MIN_DAYS to 2
Change PASS_WARN_AGE to 7
after this :wq

sudo chage -M 30 -m 2 -W 7 utilisateur
sudo chage -M 30 -m 2 -W 7 root
sudo chage -l utilisateur
sudo chage -l root

sudo apt install -y libpam-pwquality
dpkg -l libpam-pwquality

sudo vim /etc/pam.d/common-password 

at end of line "password requisite pam_pwquality.so retry=3" add "minlen=10 ucredit=-1 lcredit=-1 dcredit=-1 maxrepeat=3 usercheck=1 difok=7 enforce_for_root"
after this :wq

sudo mkdir /var/log/sudo
sudo visudo -f /etc/sudoers.d/yourfilename

add in this new file:
Defaults	passwd_tries=3
Defaults	badpass_message="Your password is incorrect!"
Defaults	log_input
Defaults	log_output
Defaults	iolog_dir="/var/log/sudo"
Defaults	requiretty
Defaults	secure_path="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/snap/bin"
after this :wq

sudo chmod 0440 etc/sudoers.d/yourfilename
ls /etc/sudoers.d
sudo visudo -c

sudo passwd root
Authenticate with your user password
enter your new password
retype new password

if the new password is rigth you see
passwd: password updated successfully

passwd your_user
Authenticate with your user password
enter your new password
retype new password

if the new password is rigth you see
passwd: password updated successfully

sudo chage -l mamatter
sudo chage -l root
grep pwquality /etc/pam.d/common-password
sudo visudo -c

cd ../../usr/local/bin
sudo touch monitoring.sh
ls -l

sudo vim monitoring.sh
copy and paste monitoring.sh
after this :wq

bash monitoring.sh

cd
crontab -e
add two line : 
*/10 * * * * bash /home/user/script.sh | wall -n
@reboot bash /chemin/vers/script.sh | wall -n
after this :wq

crontab -l
sudo systemctl reboot