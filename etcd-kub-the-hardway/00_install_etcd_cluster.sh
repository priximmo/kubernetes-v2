#!/bin/bash

echo "###################################################################################"
echo
echo "## ETCD cluster"
echo
echo "###################################################################################"

source /vagrant/env.sh

cd /root/
git clone --depth 1 https://github.com/kelseyhightower/kubernetes-the-hard-way.git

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

openssl genrsa -out ca-etcd.key 4096
openssl req -x509 -new -nodes -key ca-etcd.key -days 10000 -out ca-etcd.crt -subj "/CN=etcd-ca"

# gen peer key/crt
while read IP FQDN HOST; do 
  openssl genrsa -out "${HOST}-peer.key" 4096

  openssl req -new -key "${HOST}-peer.key" -sha256 -out "${HOST}-peer.csr" -subj "/CN=${HOST}-peer" -addext "subjectAltName=DNS:etcd-1,DNS:etcd-2,DNS:etcd-3,DNS:localhost,IP:192.168.26.110,IP:192.168.26.111,IP:192.168.26.112,IP:127.0.0.1,IP:127.0.1.1"

  openssl x509 -req -days 3653 -in "${HOST}-peer.csr" \
    -copy_extensions copyall \
    -sha256 -CA "ca-etcd.crt" \
    -CAkey "ca-etcd.key" \
    -CAcreateserial \
    -out "${HOST}-peer.crt"

done < $ETCD_FILE

# gen server key/crt

openssl genrsa -out "server-etcd.key" 4096

openssl req -new -key "server-etcd.key" -sha256 -out "server-etcd.csr" -subj "/CN=server" -addext "subjectAltName=DNS:etcd-1,DNS:etcd-2,DNS:etcd-3,DNS:localhost,DNS:haetcd,IP:192.168.26.110,IP:192.168.26.111,IP:192.168.26.112,IP:192.168.26.113,IP:127.0.0.1,IP:127.0.1.1"

openssl x509 -req -days 3653 -in "server-etcd.csr" \
  -copy_extensions copyall \
  -sha256 -CA "ca-etcd.crt" \
  -CAkey "ca-etcd.key" \
  -CAcreateserial \
  -out "server-etcd.crt"

# gen client key/crt

openssl genrsa -out "client-etcd.key" 4096

openssl req -new -key "client-etcd.key" -sha256 -out "client.csr" -subj "/CN=client" -addext "subjectAltName=DNS:etcd-1,DNS:etcd-2,DNS:etcd-3,DNS:localhost,DNS:haetcd,IP:192.168.26.110,IP:192.168.26.111,IP:192.168.26.112,IP:192.168.26.113,IP:127.0.0.1,IP:127.0.1.1"

openssl x509 -req -days 3653 -in "client.csr" \
  -copy_extensions copyall \
  -sha256 -CA "ca-etcd.crt" \
  -CAkey "ca-etcd.key" \
  -CAcreateserial \
  -out "client-etcd.crt"

sshpass -p 'password' scp client-etcd.crt client-etcd.key ca-etcd.crt root@haetcd:~

ls -1 *.crt *.key *.csr

## push workers certs

while read IP FQDN HOST; do

  ssh -n root@${HOST} mkdir -p /etc/etcd /var/lib/etcd \

  scp -B *.crt \
    *.key \
    ca-etcd.crt \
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
ETCD_TRUSTED_CA_FILE=/etc/etcd/ca-etcd.crt
ETCD_CERT_FILE=/etc/etcd/server-etcd.crt
ETCD_KEY_FILE=/etc/etcd/server-etcd.key
ETCD_PEER_CLIENT_CERT_AUTH=true
ETCD_PEER_TRUSTED_CA_FILE=/etc/etcd/ca-etcd.crt
ETCD_PEER_CERT_FILE=/etc/etcd/${HOST}-peer.crt
ETCD_HEARTBEAT_INTERVAL=500
ETCD_ELECTION_TIMEOUT=3000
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

# etcdctl --endpoints=https://192.168.26.110:2379 --cacert=ca-etcd.crt --cert=client-etcd.crt --key=client.key member list
# etcdctl --endpoints=https://haetcd:2379 --cacert=ca-etcd.crt --cert=client-etcd.crt --key=client-etcd.key member list

#ETCDCTL_API=3 etcdctl --data-dir /var/lib/etcd snapshot restore --name=etcd-1 --initial-cluster etcd-1=https://192.168.26.110:2380,etcd-2=https://192.168.26.111:2380,etcd-3=https://192.168.26.112:2380 --initial-advertise-peer-urls=https://192.168.26.110:2380 snp.db

#ETCDCTL_API=3 etcdctl --endpoints=https://haetcd:2379 --cacert=ca-etcd.crt --cert=client-etcd.crt --key=client.key snapshot save snp.db