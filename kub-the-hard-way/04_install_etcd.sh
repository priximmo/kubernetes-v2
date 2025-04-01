#!/bin/bash

echo "###################################################################################"
echo
echo "## ETCD"
echo
echo "###################################################################################"

source /vagrant/env.sh

cd $ROOT_DIR

export ENCRYPTION_KEY=$(head -c 32 /dev/urandom | base64)

envsubst < configs/encryption-config.yaml > encryption-config.yaml

scp encryption-config.yaml root@server:~/

tar xzf downloads/etcd-v3.4.34-linux-amd64.tar.gz

scp etcd-v3.4.34-linux-amd64/etcd* root@server:/usr/local/bin/
ssh root@server "chmod +x /usr/local/bin/*"
scp units/etcd.service root@server:/etc/systemd/system/

ssh root@server "
  mkdir -p /etc/etcd /var/lib/etcd; \
  chmod 700 /var/lib/etcd; \
  cp ca.crt kube-api-server.key kube-api-server.crt /etc/etcd/; \
  systemctl daemon-reload; \
  systemctl enable etcd; \
  systemctl start etcd; \
  etcdctl member list
  "