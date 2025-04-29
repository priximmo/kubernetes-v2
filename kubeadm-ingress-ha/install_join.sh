#!/bin/bash

. /vagrant/tmp_join.sh

IP=$(hostname -I | cut -d " " -f2)


kube_config_install(){
    mkdir -p $HOME/.kube /home/vagrant/.kube
    cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
    chown $(id -u):$(id -g) $HOME/.kube/config

    cp -i /etc/kubernetes/admin.conf /home/vagrant/.kube/config
    chown vagrant:vagrant -R /home/vagrant/.kube
    chmod 700 -R /home/vagrant/.kube 
}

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

if [[ "$1" == "kube_master" ]]; then
    $JOIN_COMMAND --apiserver-advertise-address=$IP --control-plane
    kube_config_install
    install_tooling  
else
    $JOIN_COMMAND --apiserver-advertise-address=$IP
fi

if [[ "$HOSTNAME" == "kubw2" ]];then
    echo "Host *
        StrictHostKeyChecking no" > /root/.ssh/config

    ssh-keygen -b 2048 -t rsa -f /root/.ssh/id_rsa -q -N ''

    sshpass -p 'password' ssh-copy-id -i ~/.ssh/id_rsa.pub root@kubm1

    ssh -n root@${HOST} "
        helm install ingress-nginx ingress-nginx/ingress-nginx -n ingress-nginx  --create-namespace --values /home/vagrant/ingress.values.yaml
    "
fi