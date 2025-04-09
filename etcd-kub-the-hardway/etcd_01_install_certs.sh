#!/bin/bash

echo "###################################################################################"
echo
echo "## Certs management"
echo
echo "###################################################################################"

source /vagrant/env.sh

mkdir -p $ROOT_DIR
cd $ROOT_DIR

ETCD_VERSION="v3.5.0"

apt -y -q install wget curl vim openssl git sshpass

echo "192.168.26.110 etcd-1.kubernetes.local etcd-1
192.168.26.111 etcd-2.kubernetes.local etcd-2
192.168.26.112 etcd-3.kubernetes.local etcd-3" > $ETCD_FILE

echo "Host *
    StrictHostKeyChecking no" > /root/.ssh/config

ssh-keygen -b 2048 -t rsa -f /root/.ssh/id_rsa -q -N ''

while read IP FQDN HOST SUBNET; do 
    sshpass -p 'password' ssh-copy-id -i ~/.ssh/id_rsa.pub root@${HOST}
done < $ETCD_FILE

wget -q https://github.com/etcd-io/etcd/releases/download/${ETCD_VERSION}/etcd-${ETCD_VERSION}-linux-amd64.tar.gz
tar -xzf "etcd-${ETCD_VERSION}-linux-amd64.tar.gz"

# create rootCA

rm -f *.crt *.key *.csr

openssl genrsa -out ca.key 4096
openssl req -x509 -new -nodes -key ca.key -days 10000 -out ca.crt -subj "/CN=etcd-ca"

# gen peer key/crt
while read IP FQDN HOST; do 
  openssl genrsa -out "${HOST}-peer.key" 4096

  openssl req -new -key "${HOST}-peer.key" -sha256 -out "${HOST}-peer.csr" -subj "/CN=${HOST}-peer" -addext "subjectAltName=DNS:etcd-1,DNS:etcd-2,DNS:etcd-3,DNS:localhost,IP:192.168.26.110,IP:192.168.26.111,IP:192.168.26.112,IP:127.0.0.1,IP:127.0.1.1"

  openssl x509 -req -days 3653 -in "${HOST}-peer.csr" \
    -copy_extensions copyall \
    -sha256 -CA "ca.crt" \
    -CAkey "ca.key" \
    -CAcreateserial \
    -out "${HOST}-peer.crt"

done < $ETCD_FILE

# gen client key/crt
while read IP FQDN HOST; do 
  openssl genrsa -out "${HOST}-client.key" 4096

  openssl req -new -key "${HOST}-client.key" -sha256 -out "${HOST}-client.csr" -subj "/CN=${HOST}-client" -addext "subjectAltName=DNS:etcd-1,DNS:etcd-2,DNS:etcd-3,DNS:localhost,IP:192.168.26.110,IP:192.168.26.111,IP:192.168.26.112,IP:127.0.0.1,IP:127.0.1.1"

  openssl x509 -req -days 3653 -in "${HOST}-client.csr" \
    -copy_extensions copyall \
    -sha256 -CA "ca.crt" \
    -CAkey "ca.key" \
    -CAcreateserial \
    -out "${HOST}-client.crt"

done < $ETCD_FILE

ls -1 *.crt *.key *.csr

## push workers certs

while read IP FQDN HOST; do

  ssh -n root@${HOST} mkdir -p /etc/etcd /var/lib/etcd \

  scp -B ${HOST}*.crt \
    ${HOST}*.key \
    ca.crt \
    root@${HOST}:/etc/etcd/

done < $ETCD_FILE

while read IP FQDN HOST; do
  if [ "$CLUSTER" != "" ]; then
    CLUSTER="${CLUSTER},"
  fi
  i=$((i+1))
  CLUSTER="${CLUSTER}etcd-${i}=https://${IP}:2380"
done < $ETCD_FILE


while read IP FQDN HOST; do
echo "ETCD_NAME=${HOST}
ETCD_DATA_DIR=/var/lib/etcd
ETCD_LISTEN_PEER_URLS=\"https://${IP}:2380\"
ETCD_LISTEN_CLIENT_URLS=\"https://${IP}:2379,https://127.0.0.1:2379\"
ETCD_INITIAL_ADVERTISE_PEER_URLS=\"https://${IP}:2380\"
ETCD_ADVERTISE_CLIENT_URLS=\"https://${IP}:2379\"
ETCD_INITIAL_CLUSTER=\"$CLUSTER\"
ETCD_INITIAL_CLUSTER_TOKEN=\"etcd-cluster\"
ETCD_INITIAL_CLUSTER_STATE=new
ETCD_CLIENT_CERT_AUTH=true
ETCD_TRUSTED_CA_FILE=/etc/etcd/ca.crt
ETCD_CERT_FILE=/etc/etcd/${HOST}-client.crt
ETCD_KEY_FILE=/etc/etcd/${HOST}-client.key
ETCD_PEER_CLIENT_CERT_AUTH=true
ETCD_PEER_TRUSTED_CA_FILE=/etc/etcd/ca.crt
ETCD_PEER_CERT_FILE=/etc/etcd/${HOST}-peer.crt
ETCD_HEARTBEAT_INTERVAL=1000
ETCD_ELECTION_TIMEOUT=2000
ETCD_PEER_KEY_FILE=/etc/etcd/${HOST}-peer.key" > ${HOST}.etcd.default
done < $ETCD_FILE

while read IP FQDN HOST; do
echo "[Unit]
Description=etcd - highly-available key value store
Documentation=https://github.com/etcd-io/etcd
After=network.target

[Service]
User=root
Type=exec
EnvironmentFile="/etc/default/etcd"
ExecStart=/usr/local/bin/etcd
Restart=on-failure
LimitNOFILE=40000

[Install]
WantedBy=multi-user.target" > ${HOST}.etcd.systemd
done < $ETCD_FILE

while read IP FQDN HOST; do
  scp -B ${HOST}.etcd.default root@${HOST}:/etc/default/etcd

  ssh -n root@${HOST} mkdir -p /etc/etcd /var/lib/etcd

  scp -B ${HOST}.etcd.default root@${HOST}:/etc/default/etcd

  scp -B ${HOST}.etcd.systemd root@${HOST}:/etc/systemd/system/etcd.service

  scp -B "etcd-${ETCD_VERSION}-linux-amd64/etcd"* root@${HOST}:/usr/local/bin/

  ssh -n root@${HOST} "
    chmod +x /usr/local/bin/*; \
    chmod 700 /var/lib/etcd; \
    systemctl daemon-reload; \
    systemctl enable etcd; \
    systemctl start etcd  
  "
done < $ETCD_FILE

# etcdctl --endpoints=https://192.168.26.110:2379 --cacert=ca.crt --cert=etcd-1-client.crt --key=etcd-1-client.key member list
