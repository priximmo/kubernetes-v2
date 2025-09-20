#!/bin/bash

apt install -y haproxy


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
  bind *:6443
  mode tcp
  option log-health-checks
  timeout client 10m
  timeout server 10m
  balance roundrobin'> /etc/haproxy/haproxy.cfg

awk '$2 ~ "kubm" && $1 ~ "^192" {print "  server "$2" "$2":6443 check"}' /etc/hosts >> /etc/haproxy/haproxy.cfg

echo >> /etc/haproxy/haproxy.cfg

echo '
listen ingress_http_port
  bind *:80
  mode tcp
  option log-health-checks
  timeout client 10m
  timeout server 10m
  balance roundrobin'>> /etc/haproxy/haproxy.cfg

awk '$2 ~ "kubw" && $1 ~ "^192" {print "  server "$2" "$2":80 check"}' /etc/hosts >> /etc/haproxy/haproxy.cfg

echo >> /etc/haproxy/haproxy.cfg

echo '
listen ingress_https_port
  bind *:443
  mode tcp
  option log-health-checks
  timeout client 10m
  timeout server 10m
  balance roundrobin' >> /etc/haproxy/haproxy.cfg

awk '$2 ~ "kubw" && $1 ~ "^192" {print "  server "$2" "$2":443 check"}' /etc/hosts >> /etc/haproxy/haproxy.cfg

systemctl reload haproxy
