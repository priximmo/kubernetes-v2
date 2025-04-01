#!/bin/bash

echo "###################################################################################"
echo
echo "## Workers"
echo
echo "###################################################################################"


source /vagrant/env.sh

cd $ROOT_DIR

for host in node-0 node-1; do
  SUBNET=$(grep $host machines.txt | cut -d " " -f 5)
  sed "s|SUBNET|$SUBNET|g" \
    configs/10-bridge.conf > 10-bridge.conf 
    
  sed "s|SUBNET|$SUBNET|g" \
    configs/kubelet-config.yaml > kubelet-config.yaml
    
  scp 10-bridge.conf kubelet-config.yaml \
  root@$host:~/
done

cd $ROOT_DIR

for host in node-0 node-1; do
  scp \
    downloads/runc.amd64 \
    downloads/crictl-v1.31.1-linux-amd64.tar.gz \
    downloads/cni-plugins-linux-amd64-v1.6.0.tgz \
    downloads/containerd-2.0.0-linux-amd64.tar.gz \
    configs/99-loopback.conf \
    configs/containerd-config.toml \
    configs/kubelet-config.yaml \
    configs/kube-proxy-config.yaml \
    root@$host:~/
done

for host in node-0 node-1; do
  IP_HOST=$(grep $host machines.txt | cut -d " " -f 1)
  ssh root@$host "
    sed -i 's/mode.*/mode: \"ipvs\"/' kube-proxy-config.yaml
    echo "">> kube-proxy-config.yaml
    echo "nodePortAddresses:" >> kube-proxy-config.yaml
    echo '  - '$IP_HOST/32 >> kube-proxy-config.yaml
    "
done

cd $ROOT_DIR

for host in node-0 node-1; do
  scp \
    downloads/kubectl \
    downloads/kubelet \
    downloads/kube-proxy \
    root@$host:/usr/local/bin/
done

cd $ROOT_DIR

for host in node-0 node-1; do
  scp \
    units/containerd.service \
    units/kubelet.service \
    units/kube-proxy.service \
    root@$host:/etc/systemd/system/
done

cd $ROOT_DIR

for host in node-0 node-1; do
  ssh root@$host "apt-get update; \
    apt-get -y -q install socat conntrack ipset; \
    swapoff -a; \
    mkdir -p \
      /etc/cni/net.d \
      /opt/cni/bin \
      /var/lib/kubelet \
      /var/lib/kube-proxy \
      /var/lib/kubernetes \
      /var/run/kubernetes; \
      mkdir -p containerd; \
      tar -xvf crictl-v1.31.1-linux-amd64.tar.gz; \
      tar -xvf containerd-2.0.0-linux-amd64.tar.gz -C containerd; \
      tar -xvf cni-plugins-linux-amd64-v1.6.0.tgz -C /opt/cni/bin/; \
      mv runc.amd64 runc; \
      mv crictl runc /usr/local/bin/; \
      mv containerd/bin/* /bin/
  "
done

cd $ROOT_DIR

for host in node-0 node-1; do
  ssh root@$host "
    mv 10-bridge.conf 99-loopback.conf /etc/cni/net.d/; \
    mkdir -p /etc/containerd/; \
    mv containerd-config.toml /etc/containerd/config.toml;
  "
done

cd $ROOT_DIR
for host in node-0 node-1; do
  ssh root@$host "chmod +x /usr/local/bin/*"
done

for host in node-0 node-1; do
  ssh root@$host "
    mv kubelet-config.yaml /var/lib/kubelet/; \
    mv kube-proxy-config.yaml /var/lib/kube-proxy/; \
    systemctl daemon-reload; \
    systemctl enable containerd kubelet kube-proxy; \
    systemctl start containerd kubelet kube-proxy;\
  "
done

ssh root@server "kubectl get nodes --kubeconfig admin.kubeconfig"