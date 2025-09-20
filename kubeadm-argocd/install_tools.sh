#!/usr/bin/bash

###############################################################
#  TITRE: 
#
#  AUTEUR:   Xavier
#  VERSION: 
#  CREATION:  
#  MODIFIE: 
#
#  DESCRIPTION: 
###############################################################


curl -s https://raw.githubusercontent.com/kubernetes/helm/master/scripts/get-helm-3 > get_helm.sh
chmod 700 get_helm.sh
./get_helm.sh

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

helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update