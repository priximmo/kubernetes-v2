#!/bin/bash


IP=$(hostname -I | cut -d " " -f2)

IP_SANS=$(awk '$2 ~ "kubm" {print $1}' /etc/hosts | tr "\n" ",")

kubeadm init --apiserver-advertise-address=$IP --apiserver-cert-extra-sans=${IP_SANS}127.0.0.1 --node-name=$HOSTNAME --pod-network-cidr=10.200.0.0/16  --service-cidr=10.201.0.0/16  --control-plane-endpoint=192.168.26.20:6666

CERT_KUBEADM=$(kubeadm init phase upload-certs --upload-certs | tail -1)
JOIN_COMMAND=$(kubeadm token create --print-join-command)

rm -f /vagrant/tmp_join.sh
touch /vagrant/tmp_join.sh
echo "JOIN_COMMAND=\"$JOIN_COMMAND --certificate-key=${CERT_KUBEADM}\"" >/vagrant/tmp_join.sh

mkdir -p $HOME/.kube /home/vagrant/.kube
cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
chown $(id -u):$(id -g) $HOME/.kube/config

cp -i /etc/kubernetes/admin.conf /home/vagrant/.kube/config
chown vagrant:vagrant -R /home/vagrant/.kube
chmod 700 -R /home/vagrant/.kube
kubectl apply -f https://raw.githubusercontent.com/cloudnativelabs/kube-router/master/daemonset/kubeadm-kuberouter.yaml
#kubectl -n kube-system delete ds kube-proxy
sleep 20s
#kubectl apply -f https://raw.githubusercontent.com/cloudnativelabs/kube-router/master/daemonset/kubeadm-kuberouter-all-features.yaml
