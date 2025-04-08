#!/bin/bash

echo "###################################################################################"
echo
echo "## Hosts & FQDN"
echo
echo "###################################################################################"


source /vagrant/env.sh

echo "Host *
    StrictHostKeyChecking no" > /root/.ssh/config

ssh-keygen -b 2048 -t rsa -f /root/.ssh/id_rsa -q -N ''
while read IP FQDN HOST SUBNET; do 
    sshpass -p 'password' ssh-copy-id -i ~/.ssh/id_rsa.pub root@${HOST}
done < $MACHINE_FILE



## test ssh access
while read IP FQDN HOST SUBNET; do ssh -n root@${IP} uname -o -m; done < $MACHINE_FILE

## set fqdn & /etc/hosts

while read IP FQDN HOST SUBNET; do 
    CMD="sed -i 's/^127.0.1.1.*/127.0.1.1\t${FQDN} ${HOST}/' /etc/hosts"
    ssh -n root@${IP} "$CMD"
done < $MACHINE_FILE

while read IP FQDN HOST SUBNET; do
  ssh -n root@${IP} hostname --fqdn
done < $MACHINE_FILE


echo "" > hosts
echo "# Kubernetes The Hard Way" >> hosts
while read IP FQDN HOST SUBNET; do 
    ENTRY="${IP} ${FQDN} ${HOST}"
    echo $ENTRY >> hosts
done < $MACHINE_FILE

cat hosts >> /etc/hosts

while read IP FQDN HOST SUBNET; do ssh -n root@${IP} uname -o -m -n; done < $MACHINE_FILE

while read IP FQDN HOST SUBNET; do
  scp hosts root@${HOST}:~/
  ssh -n \
    root@${HOST} "cat hosts >> /etc/hosts"
done < $MACHINE_FILE
