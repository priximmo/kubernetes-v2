#!/bin/bash

echo "###################################################################################"
echo
echo "## Control Plane"
echo
echo "###################################################################################"

source /vagrant/env.sh

cd $ROOT_DIR

ssh root@server "
  mkdir -p /etc/kubernetes/config; \
  mkdir -p /var/lib/kubernetes/
  "

scp \
  downloads/kube-apiserver \
  downloads/kube-controller-manager \
  downloads/kube-scheduler \
  downloads/kubectl \
  root@server:/usr/local/bin/

ssh root@server "chmod +x /usr/local/bin/*"

scp \
  kube-controller-manager.kubeconfig \
  kube-scheduler.kubeconfig \
  ca-etcd.crt ca-etcd.key \
  client-etcd.crt client-etcd.key \
  ca.crt ca.key \
  kube-api-server.key \
  kube-api-server.crt \
  service-accounts.key \
  service-accounts.crt \
  encryption-config.yaml \
  root@server:/var/lib/kubernetes/

sed -i s#--etcd-servers=.*#"--etcd-servers=https://haetcd:2379 \\\\\n  --etcd-cafile=/var/lib/kubernetes/ca-etcd.crt \\\\\n  --etcd-certfile=/var/lib/kubernetes/client-etcd.crt \\\\\n  --etcd-keyfile=/var/lib/kubernetes/client-etcd.key \\\\"#g units/kube-apiserver.service

scp \
  units/kube-apiserver.service \
  units/kube-controller-manager.service \
  units/kube-scheduler.service \
  root@server:/etc/systemd/system/

scp \
  configs/kube-scheduler.yaml \
  configs/kube-apiserver-to-kubelet.yaml \
  root@server:/etc/kubernetes/config/

ssh root@server "
  systemctl daemon-reload; \
  systemctl enable kube-apiserver kube-controller-manager kube-scheduler; \
  systemctl start kube-apiserver kube-controller-manager kube-scheduler
  "

sleep 30s

ssh root@server "kubectl apply -f /etc/kubernetes/config/kube-apiserver-to-kubelet.yaml --kubeconfig admin.kubeconfig"

curl -k --cacert ca.crt https://server.kubernetes.local:6443/version