!#/bin/bash


echo "net.bridge.bridge-nf-call-iptables  = 1" | sudo tee -a /etc/sysctl.d/k8s.conf
echo "net.bridge.bridge-nf-call-ip6tables  = 1" | sudo tee -a /etc/sysctl.d/k8s.conf
echo "net.ipv4.ip_forward  = 1" | sudo tee -a /etc/sysctl.d/k8s.conf
sysctl --system

VERSION="1.32"

curl -fsSL https://pkgs.k8s.io/core:/stable:/v${VERSION}/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v${VERSION}/deb/ /" | sudo tee /etc/apt/sources.list.d/kubernetes.list


apt update
apt install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl
systemctl enable --now kubelet

kubeadm config images pull

#kubeadm init phase upload-certs --upload-certs
#kubeadm token create --print-join-command


IP=$(hostname -I | cut -d " " -f2)
#kubeadm join 192.168.26.10:6443 --token cb6tlt.kumfc5vizajp73hi --discovery-token-ca-cert-hash sha256:xxx --apiserver-advertise-address=$IP --certificate-key=xxx --control-plane
