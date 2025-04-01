#!/bin/bash

echo "###################################################################################"
echo
echo "## Remote Access"
echo
echo "###################################################################################"

source /vagrant/env.sh

cd $ROOT_DIR


kubectl config set-cluster kubernetes-the-hard-way \
--certificate-authority=ca.crt \
--embed-certs=true \
--server=https://server.kubernetes.local:6443

kubectl config set-credentials admin \
--client-certificate=admin.crt \
--client-key=admin.key

kubectl config set-context kubernetes-the-hard-way \
--cluster=kubernetes-the-hard-way \
--user=admin

kubectl config use-context kubernetes-the-hard-way

kubectl get nodes