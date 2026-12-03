#!/bin/bash

set -ex

# Comprobamos que el script se ejecuta como root
if [ "$EUID" -ne 0 ]; then
  echo "Este script debe ejecutarse con sudo"
  exit 1
fi

# Nos situamos en la carpeta del script para que las rutas relativas funcionen
cd "$(dirname "$0")"

# Importamos las variables de entorno
source .env

# Comprobamos que las variables necesarias tienen valor
: "${DB_NAME:?Asigne un valor a DB_NAME en .env}"
: "${DB_USER:?Asigne un valor a DB_USER en .env}"
: "${DB_PASSWORD:?Asigne un valor a DB_PASSWORD en .env}"
: "${DB_HOST:?Asigne un valor a DB_HOST en .env}"
: "${IP_CLIENTE_MYSQL:?Asigne un valor a IP_CLIENTE_MYSQL en .env}"
: "${APP_REPO:?Asigne un valor a APP_REPO en .env}"

# Clonamos la aplicación en una carpeta temporal
rm -rf /tmp/iaw-practica-lamp
git clone "$APP_REPO" /tmp/iaw-practica-lamp

# Vaciamos el directorio web y copiamos solo el código de la aplicación (src)
rm -rf /var/www/html/*
cp -r /tmp/iaw-practica-lamp/src/* /var/www/html/

# Creamos la base de datos y el usuario
mysql -u root -e "DROP DATABASE IF EXISTS $DB_NAME"
mysql -u root -e "CREATE DATABASE $DB_NAME"
mysql -u root -e "DROP USER IF EXISTS '$DB_USER'@'$IP_CLIENTE_MYSQL'"
mysql -u root -e "CREATE USER '$DB_USER'@'$IP_CLIENTE_MYSQL' IDENTIFIED BY '$DB_PASSWORD'"
mysql -u root -e "GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'$IP_CLIENTE_MYSQL'"

# Importamos las tablas y los datos iniciales de la aplicación
mysql -u root "$DB_NAME" < /tmp/iaw-practica-lamp/db/database.sql

# Configuramos la conexión a la base de datos en config.php
CONFIG=/var/www/html/config.php

set_config() {
  sed -i -E "s|define\(\s*['\"]$1['\"]\s*,\s*['\"][^'\"]*['\"]\s*\)|define('$1', '$2')|" "$CONFIG"
}

set_config DB_HOST "$DB_HOST"
set_config DB_NAME "$DB_NAME"
set_config DB_USER "$DB_USER"
set_config DB_PASSWORD "$DB_PASSWORD"

# Mostramos el resultado para comprobarlo
grep -n "define" "$CONFIG"

# Copiamos la configuración del VirtualHost
cp 000-default.conf /etc/apache2/sites-available/000-default.conf

# Asignamos el propietario y el grupo al directorio web
chown -R www-data:www-data /var/www/html

# Comprobamos la sintaxis y recargamos Apache
apache2ctl configtest
systemctl reload apache2

# Eliminamos los archivos temporales
rm -rf /tmp/iaw-practica-lamp