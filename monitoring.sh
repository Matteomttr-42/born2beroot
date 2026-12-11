#!/bin/bash

arg=$(uname -a)
printf "#Architecture: %s\n" "${arg}"

arg=$(lscpu | grep Socket | awk '{print $2}')
printf "#CPU physical: %s\n" "${arg}"

arg=$(nproc)
printf "#vCPU: %s\n" "${arg}"

arg=$(free -m | grep Mem | awk '{print $3}')
arg1=$(free -m | grep Mem | awk '{print $2}')
arg2=$(free -m | grep Mem | awk '{print $3/$2 * 100}')
printf "#Memory Usage: %s/%sMB (%.2f%%)\n" "${arg}" "${arg1}" "${arg2}"

arg=$(df -m | awk '/^\/dev\// {used += $3} END {printf "%d", used}')
arg1=$(df -m | awk '/^\/dev\// {total += $2} END {printf "%d", total}')
arg2=$(df -m | awk '/^\/dev\// {used += $3; total += $2} END {printf "%d", used / total * 100}')
printf "#Disk Usage: %s/%sMB (%s%%)\n" "${arg}" "${arg1}" "${arg2}"

arg=$(vmstat 1 2 | tail -n 1 | awk '{printf "%.1f", $13 + $14}')
printf "#CPU load: %s%%\n" "${arg}"

arg=$(who -b | awk '{print $3 " " $4}')
printf "#Last boot: %s\n" "${arg}"

arg=$(lsblk | awk '{print $6}' | grep  'lvm' | wc -l)
if [ "${arg}" -gt 0 ]
then
	printf "#LVM use: yes\n"
else
	printf "#LVM use: no\n"
fi

arg=$(ss -t | grep ESTAB | wc -l)
printf "#Connections TCP: %s ESTABLISHED\n" "${arg}"

arg=$(who | wc -l)
printf "#User log: %s\n" "${arg}"

arg=$(hostname -I)
arg1=$(ip link | awk '/link\/ether/ {print $2}')
printf "#Network: IP %s (%s)\n" "${arg}" "${arg1}"

arg=$(journalctl -q _COMM=sudo | grep COMMAND | wc -l)
printf "#Sudo: %s cmd\n" "${arg}"