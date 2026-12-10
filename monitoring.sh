#!/bin/bash

arg=$(uname -a)
printf "#Architecture: ${arg}\n"

arg=$(lscpu | grep Socket | awk '{print $2}')
printf "#CPU physical: ${arg}\n"

arg=$(nproc)
printf "#vCPU: ${arg}\n"

arg=$(free -m | grep Mem | awk '{print $3}')
arg1=$(free -m | grep Mem | awk '{print $2}')
arg2=$(free -m | grep Mem | awk '{print $3/$2 * 100}')
printf "#Memory Usage: ${arg}/${arg1}MB (%.2f%%)\n" "${arg2}"

arg=$(df -h --block-size=G --total | tail -n 1 | awk '{print $3}' | cut -d G -f1)
arg1=$(df -h --block-size=G --total | tail -n 1 | awk '{print $2}' | cut -d G -f1)
arg2=$(df -h --block-size=G --total | tail -n 1 | awk '{print $5}' | cut -d G -f1)
printf "#Disk Usage: ${arg}/${arg1}Gb (%s)\n" "${arg2}"

arg=$(vmstat | tail -n 1 | awk '{print $14}')
arg1=$(vmstat | tail -n 1 | awk '{print $13}')
arg2=$((arg + arg1))
printf "#CPU load: ${arg2}%%\n"

arg=$(who -b | awk '{print $3 " " $4}')
printf "#Last boot: ${arg}\n"

arg=$(lsblk | awk '{print $6}' | grep  'lvm' | wc -l)
if [ ${arg} -gt 0 ]
then
	printf "#LVM use: yes\n"
else
	printf "#LVM use: no\n"
fi

arg=$(ss -t | grep ESTAB | wc -l)
printf "#Connections TCP: $arg ESTABLISHED\n"

arg=$(who | wc -l)
printf "#User log: ${arg}\n"

arg=$(hostname -I)
arg1=$(ip link | tail -n 2 | grep "link" | awk '{print $2}')
printf "#Network: IP ${arg} (${arg1})\n"

arg=$(journalctl -q _COMM=sudo | grep COMMAND | wc -l)
printf "#Sudo: ${arg} cmd\n"