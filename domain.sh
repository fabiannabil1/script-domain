#!/bin/bash

echo "=== Setup DNS Server BIND9 Otomatis ==="

read -p "Masukkan domain (contoh: example.com): " DOMAIN
read -p "Masukkan hostname NS (contoh: ns1): " HOSTNAME
read -p "Masukkan IP Address server DNS: " IP

# Ambil network 3 oktet terdepan untuk reverse zone
REVNET=$(echo $IP | awk -F. '{print $3"."$2"."$1}')
OCTET=$(echo $IP | awk -F. '{print $4}')

echo " "
echo "=== Ringkasan Config ==="
echo "Domain       : $DOMAIN"
echo "Hostname NS  : $HOSTNAME.$DOMAIN"
echo "IP Address   : $IP"
echo "Reverse Zone : $REVNET.in-addr.arpa"
echo " "
read -p "Lanjutkan instalasi? (y/n): " CONFIRM

if [[ "$CONFIRM" != "y" ]]; then
    echo "Instalasi dibatalkan."
    exit 1
fi

echo "=== Installing BIND9 ==="
apt update && apt install bind9 bind9utils bind9-doc -y

echo "=== Configuring Zones ==="
cat <<EOF >/etc/bind/named.conf.local
zone "$DOMAIN" {
    type master;
    file "/etc/bind/db.$DOMAIN";
};

zone "$REVNET.in-addr.arpa" {
    type master;
    file "/etc/bind/db.$REVNET";
};
EOF

echo "=== Creating Forward Zone ==="
cat <<EOF >/etc/bind/db.$DOMAIN
\$TTL 86400
@   IN  SOA $HOSTNAME.$DOMAIN. admin.$DOMAIN. (
        $(date +%Y%m%d%H) ; Serial
        3600     ; Refresh
        1800     ; Retry
        604800   ; Expire
        86400 )  ; Minimum TTL

@      IN  NS    $HOSTNAME.$DOMAIN.
$HOSTNAME    IN  A     $IP
www          IN  A     $IP
EOF

echo "=== Creating Reverse Zone ==="
cat <<EOF >/etc/bind/db.$REVNET
\$TTL 86400
@   IN  SOA $HOSTNAME.$DOMAIN. admin.$DOMAIN. (
        $(date +%Y%m%d%H)
        3600
        1800
        604800
        86400 )

@     IN  NS    $HOSTNAME.$DOMAIN.
$OCTET IN PTR   $HOSTNAME.$DOMAIN.
EOF

echo "=== Checking Config ==="
named-checkconf
named-checkzone $DOMAIN /etc/bind/db.$DOMAIN
named-checkzone $REVNET.in-addr.arpa /etc/bind/db.$REVNET

echo "=== Restarting BIND9 ==="
systemctl restart bind9
systemctl enable bind9

echo " "
echo "=== DNS Server Selesai Dibuat! ==="
echo "Domain       : $DOMAIN"
echo "NS           : $HOSTNAME.$DOMAIN"
echo "IP           : $IP"
echo "Forward File : /etc/bind/db.$DOMAIN"
echo "Reverse File : /etc/bind/db.$REVNET"
echo " "
