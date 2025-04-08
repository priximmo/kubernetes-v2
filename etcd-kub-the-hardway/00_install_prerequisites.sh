#!/bin/bash

## prerequisites

echo "###################################################################################"
echo
echo "## Prerequites"
echo
echo "###################################################################################"

source /vagrant/env.sh

apt -y install wget curl vim openssl git sshpass

echo "Prerequisites"

## install kubectl

curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
kubectl version --client

## install thw repo
cd /root/
git clone --depth 1 https://github.com/kelseyhightower/kubernetes-the-hard-way.git

cd $ROOT_DIR

sed -i s/"arm64"/"amd64"/g downloads.txt

wget -qq --https-only -P downloads -i downloads.txt

ls -larth downloads

## machines database

echo "192.168.26.100  server.kubernetes.local server
192.168.26.103  node-0.kubernetes.local node-0 10.200.0.0/24
192.168.26.104  node-1.kubernetes.local node-1 10.200.1.0/24" > $MACHINE_FILE