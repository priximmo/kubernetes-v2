#!/bin/bash

apt install -y -qq haproxy


echo '
global
    log         127.0.0.1 local2
    chroot      /var/lib/haproxy
    pidfile     /var/run/haproxy.pid
    maxconn     4000
    user        haproxy
    group       haproxy
    daemon
    stats socket /var/lib/haproxy/stats

defaults
    mode                    http
    log                     global
    option                  httplog
    option                  dontlognull
    option http-server-close
    option forwardfor       except 127.0.0.0/8
    option                  redispatch
    retries                 3
    timeout http-request    10s
    timeout queue           1m
    timeout connect         10s
    timeout client          1m
    timeout server          1m
    timeout http-keep-alive 10s
    timeout check           10s
    maxconn                 3000

listen stats
  bind *:9000
  stats enable
  stats uri /stats
  stats refresh 2s
  stats auth xavki:password

listen kubernetes-apiserver-https
  bind *:2379
  mode tcp
  option log-health-checks
  timeout client 10m
  timeout server 10m
  balance roundrobin'> /etc/haproxy/haproxy.cfg

awk '$2 ~ "etcd-" && $1 ~ "^192" {print "  server "$2" "$2":2379 check"}' /etc/hosts >> /etc/haproxy/haproxy.cfg

systemctl reload haproxy

ETCD_VERSION="v3.5.0"
wget -q https://github.com/etcd-io/etcd/releases/download/${ETCD_VERSION}/etcd-${ETCD_VERSION}-linux-amd64.tar.gz
tar -xzf "etcd-${ETCD_VERSION}-linux-amd64.tar.gz"
cp "etcd-${ETCD_VERSION}-linux-amd64/etcd"* /usr/local/bin/
chmod +x /usr/local/bin/*
