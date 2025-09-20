#!/bin/bash

# Installer pip et Ansible si nécessaire
if ! command -v ansible-playbook >/dev/null 2>&1; then
	apt-get update
	apt-get install -y python3-pip sshpass
	apt install ansible -y
	
fi

# Installer les collections Ansible requises
ansible-galaxy collection install kubernetes.core community.crypto community.general

cd /vagrant
export ANSIBLE_HOST_KEY_CHECKING=False
sshpass -p 'password' ansible-playbook -i /vagrant/inventory.yml -u root -k /vagrant/argocd/playbook-argocd.yml