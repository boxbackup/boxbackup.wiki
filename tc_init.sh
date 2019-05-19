#!/bin/bash
DEV=eth0
SERVER_IP=127.0.0.1
SPEED=200kBit

tc qdisc add dev $DEV root handle 1: cbq avpkt 1000 bandwidth 100mbit 
tc class add dev $DEV parent 1: classid 1:1 cbq rate $SPEED allot 1500 prio 5 bounded isolated 
tc filter add dev $DEV parent 1: protocol ip prio 16 u32  match ip dst $SERVER_IP flowid 1:1
