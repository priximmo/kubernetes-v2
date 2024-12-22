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

echo $1

if [[ "$1" == "kube_master" ]]; then
    $JOIN_COMMAND --apiserver-advertise-address=$IP --control-plane
    kube_config_install    
else
    $JOIN_COMMAND --apiserver-advertise-address=$IP
fi

