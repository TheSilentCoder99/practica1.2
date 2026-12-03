#!/bin/bash

set -ex

# Comprobamos que el script se ejecuta como root
if [ "$EUID" -ne 0 ]; then
  echo "Este script debe ejecutarse con sudo"
  exit 1
fi

# Evitamos preguntas interactivas de apt
export DEBIAN_FRONTEND=noninteractive

# Actualizamos la lista de paquetes
apt update

# Instalamos Apache, MySQL, PHP, el conector PHP-MySQL y git
apt install -y apache2 mysql-server php libapache2-mod-php php-mysql git

# Reiniciamos Apache para cargar PHP
systemctl restart apache2