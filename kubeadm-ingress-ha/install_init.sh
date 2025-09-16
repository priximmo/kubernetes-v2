#!/bin/bash


install_tooling(){
  wget -qq https://github.com/jonmosco/kube-ps1/archive/refs/tags/v0.9.0.tar.gz 
  tar xzf v0.9.0.tar.gz 
  cp kube-ps1-0.9.0/kube-ps1.sh /usr/local/bin/
  chmod +x /usr/local/bin/kube-ps1.sh
  curl -sL https://github.com/ahmetb/kubectx/releases/download/v0.9.5/kubens -o /usr/local/bin/kubens && sudo chmod +x /usr/local/bin/kubens
  curl -sL https://github.com/ahmetb/kubectx/releases/download/v0.9.5/kubectx -o /usr/local/bin/kubectx && sudo chmod +x /usr/local/bin/kubectx

  wget -qq https://github.com/derailed/k9s/releases/download/v0.32.5/k9s_linux_amd64.deb && apt install ./k9s_linux_amd64.deb && rm k9s_linux_amd64.deb
  apt-get install bash-completion
  echo "source <(kubectl completion bash)" >> ~/.bashrc
}

install_nginx_ingress(){
git clone https://github.com/nginx/kubernetes-ingress.git --branch v4.0.1
cd kubernetes-ingress
kubectl apply -f deployments/common/ns-and-sa.yaml
kubectl apply -f deployments/rbac/rbac.yaml
kubectl apply -f deployments/common/nginx-config.yaml
kubectl apply -f deployments/common/ingress-class.yaml
kubectl apply -f https://raw.githubusercontent.com/nginx/kubernetes-ingress/v4.0.1/deploy/crds.yaml
kubectl apply -f deployments/daemon-set/nginx-ingress.yaml
kubectl -n nginx-ingress patch daemonset nginx-ingress \
  --type merge \
  -p '{
    "spec": {
      "template": {
        "spec": {
          "hostNetwork": true
        }
      }
    }
  }'
}

install_ingress_nginx(){
curl -s https://raw.githubusercontent.com/kubernetes/helm/master/scripts/get-helm-3 > get_helm.sh
chmod 700 get_helm.sh
./get_helm.sh

helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

echo 'controller:
  admissionWebhooks:
    enabled: true
  daemonset:
    useHostPort: true
  hostNetwork: true
  kind: DaemonSet
rbac:
  create: "true"
' > /home/vagrant/ingress.values.yaml

helm install controller --timeout 600s -n ingress-nginx ingress-nginx/ingress-nginx  --create-namespace --values /home/vagrant/ingress.values.yaml &

}

IP=$(hostname -I | cut -d " " -f2)

IP_SANS=$(awk '$2 ~ "kubm" {print $1}' /etc/hosts | tr "\n" ",")

kubeadm init --apiserver-advertise-address=$IP --apiserver-cert-extra-sans=${IP_SANS}127.0.0.1 --node-name=$HOSTNAME --pod-network-cidr=10.200.0.0/16  --service-cidr=10.201.0.0/16  --control-plane-endpoint=192.168.27.20:6666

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

install_tooling

if [[ "$1" == "nginx" ]]; then
  install_nginx_ingress
elif [[ "$1" == "community" ]]; then
  install_ingress_nginx
fi
