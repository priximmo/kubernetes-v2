#!/bin/bash

echo "###################################################################################"
echo
echo "## Tests"
echo
echo "###################################################################################"

source /vagrant/env.sh

cd $ROOT_DIR

sleep 30s

kubectl create secret generic testsecret --from-literal="mykey=mydata"

sleep 10s

ssh root@server 'etcdctl get /registry/secrets/default/testsecret | hexdump -C'

sleep 10s

kubectl create deployment nginx --image=nginx:latest

sleep 10s

kubectl get pods -l app=nginx

POD_NAME=$(kubectl get pods -l app=nginx -o jsonpath="{.items[0].metadata.name}")

kubectl wait --for=condition=Ready pod -l app=nginx --timeout=90s

kubectl port-forward $POD_NAME 8080:80 &

sleep 10s

curl --head http://127.0.0.1:8080

sleep 10s

kubectl logs $POD_NAME

kubectl expose deployment nginx --port 80 --type NodePort

sleep 10s

NODE_PORT=$(kubectl get svc nginx --output=jsonpath='{range .spec.ports[0]}{.nodePort}')

sleep 10s

curl -I http://node-0:${NODE_PORT}
