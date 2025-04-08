#!/bin/bash

echo "###################################################################################"
echo
echo "## Certs management"
echo
echo "###################################################################################"

source /vagrant/env.sh

cd $ROOT_DIR

ETCD_VERSION="v3.5.0"

wget -q https://github.com/etcd-io/etcd/releases/download/${ETCD_VERSION}/etcd-${ETCD_VERSION}-linux-amd64.tar.gz
tar -xzf "etcd-${ETCD_VERSION}-linux-amd64.tar.gz"

# create rootCA

echo "192.168.26.110 etcd-1.kubernetes.local etcd-1
192.168.26.111 etcd-2.kubernetes.local etcd-2
192.168.26.112 etcd-3.kubernetes.local etcd-3" > $ETCD_FILE

openssl genrsa -out ca.key 4096
openssl req -x509 -new -sha512 -noenc \
  -key ca.key -days 3653 \
  -config ca.conf \
  -out ca.crt

while read IP FQDN HOST; do 
  openssl genrsa -out "${HOST}.key" 4096

  openssl req -new -key "${HOST}.key" -sha256 \
    -section ${HOST} \
    -out "${HOST}.csr" \
    -extfile <(printf "subjectAltName=DNS:${HOST},DNS:${FQDN},IP:${IP}")

  openssl x509 -req -days 3653 -in "${HOST}.csr" \
    -copy_extensions copyall \
    -sha256 -CA "ca.crt" \
    -CAkey "ca.key" \
    -CAcreateserial \
    -out "${HOST}.crt"

done < $ETCD_FILE

ls -1 *.crt *.key *.csr

## push workers certs

while read IP FQDN HOST; do

  ssh root@${HOST} mkdir -p /etc/etcd /var/lib/etcd

  scp ${HOST}.crt \
    ${HOST}.key \
    ca.crt
    root@${HOST}:/etc/etcd/

done < $ETCD_FILE

while read IP FQDN HOST; do
  if [ "$CLUSTER" != "" ]; then
    CLUSTER="${CLUSTER},"
  fi
  CLUSTER="${CLUSTER}etcd${i}=http://${IP}:2380"
  i=$((i+1))
done < $ETCD_FILE

while read IP FQDN HOST; do

echo "ETCD_NAME=${HOST}
ETCD_DATA_DIR=/var/lib/etcd
ETCD_LISTEN_PEER_URLS=\"http://${IP}:2380\"
ETCD_LISTEN_CLIENT_URLS=\"http://${IP}:2379,http://127.0.0.1:2379\"
ETCD_INITIAL_ADVERTISE_PEER_URLS=\"http://${IP}:2380\"
ETCD_ADVERTISE_CLIENT_URLS=\"http://${IP}:2379\"
ETCD_INITIAL_CLUSTER=\"$CLUSTER\"
ETCD_INITIAL_CLUSTER_TOKEN=\"etcd-cluster\"
ETCD_INITIAL_CLUSTER_STATE=new" > ${HOST}.etcd.default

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
  --name=\${HOST} \\
  --data-dir=\${ETCD_DATA_DIR} \\
  --initial-advertise-peer-urls=http://\${IP}:2380 \\
  --listen-peer-urls=http://\${IP}:2380 \\
  --advertise-client-urls=http://\${IP}:2379 \\
  --listen-client-urls=http://\${IP}:2379,http://127.0.0.1:2379 \\
  --initial-cluster-token=\${ETCD_INITIAL_CLUSTER_TOKEN} \\
  --initial-cluster=\${ETCD_INITIAL_CLUSTER} \\
  --initial-cluster-state=\${ETCD_INITIAL_CLUSTER_STATE} \\
  --peer-cert-file=/etc/etcd/\${HOST}.crt \\
  --peer-key-file=/etc/etcd/\${HOST}.key \\
  --peer-client-cert-auth=true \\
  --peer-trusted-ca-file=/etc/etcd/ca.crt
Restart=on-failure
LimitNOFILE=40000

[Install]
WantedBy=multi-user.target" > ${HOST}.etcd.systemd

while read IP FQDN HOST; do

  ssh root@${HOST} mkdir -p /etc/etcd /var/lib/etcd

  scp ${HOST}.crt ${HOST}.key root@${HOST}:/etc/etcd/

  scp ${HOST}.etcd.default root@${HOST}:/etc/default/etcd

  scp ${HOST}.etcd.systemd root@${HOST}:/etc/systemd/system/etcd.service

  scp "etcd-${ETCD_VERSION}-linux-amd64/etcd"* root@${HOST}:/usr/local/bin/

  ssh root@${HOST} "
    chmod +x /usr/local/bin/* \
    chmod 700 /var/lib/etcd \
    systemctl daemon-reload; \
    systemctl enable etcd; \
    systemctl start etcd; \
    etcdctl member list   

done < $ETCD_FILE
