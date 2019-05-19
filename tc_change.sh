#!/bin/bash
DEV=eth0
/sbin/tc class change dev $DEV parent 1: classid 1:1 cbq rate $1 allot 1500 prio 5 bounded isolated 
