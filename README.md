# Práctica 1.2: Desplegar una aplicación web en AWS
 
Guía personal para repetir esta práctica sin ayuda. Está escrita con palabras sencillas: lo importante es entender **qué hace cada paso y por qué**.
 
## 1. De qué va
 
Tengo que poner en internet una aplicación web sencilla (una lista de usuarios con PHP y MySQL) en un servidor de Amazon Web Services (AWS). Todo el trabajo de instalación lo hacen unos **scripts**, es decir, archivos con una lista de órdenes que se ejecutan una detrás de otra. Así puedo repetirlo en otro servidor sin hacerlo a mano.
 
La aplicación sale de este repositorio: `https://github.com/josejuansanchez/iaw-practica-lamp`
 
## 2. Las piezas y para qué sirve cada una
 
| Pieza | Qué es, dicho fácil |
|---|---|
| **Instancia EC2** | El ordenador que alquilo a Amazon. Es otra máquina, no mi portátil |
| **Grupo de seguridad** | El portero de la instancia: solo deja pasar por los puertos que le abro |
| **IP elástica** | Una dirección fija. Sin ella, la dirección cambia cada vez que apago la instancia |
| **SSH** | La forma de entrar en la instancia desde mi portátil, con una llave (el archivo `.pem`) |
| **Apache** | El programa que recibe las peticiones del navegador y devuelve las páginas |
| **PHP** | El lenguaje en el que está escrita la aplicación. Apache se lo pasa cuando hace falta |
| **MySQL** | La base de datos donde se guardan los usuarios |
| **Scripts (Bash)** | Las listas de órdenes que instalan y configuran todo |
| **Git y GitHub** | Donde guardo mi trabajo y lo entrego |
 
**El camino de una visita:** navegador → IP → portero (grupo de seguridad) → Apache → PHP → MySQL.
 
## 3. Estructura del repositorio
 
```
practica1.2/
├── README.md
├── multimedia/          (las capturas)
├── conf/
│   └── 000-default.conf
└── scripts/
    ├── .env             (NO se sube a GitHub)
    ├── .env.example     (sí se sube, con los nombres y sin valores)
    ├── install_lamp.sh
    ├── deploy.sh
    └── main.sh
```
 
## 4. Paso a paso
 
### 4.1 Crear la instancia
 
- [ ] En la consola de AWS: EC2 → Lanzar instancia con **Ubuntu Server**
- [ ] Par de claves: `vockey`
- [ ] Grupo de seguridad con los puertos **22** (SSH), **80** (HTTP) y **443** (HTTPS)
- [ ] Opcional: permitir ICMP para poder hacer `ping`
 
El puerto 22 sirve para entrar yo; el 80 para que el navegador vea la web. Si me olvido del 80, la página se queda cargando sin dar ningún error.
 
### 4.2 Reutilizar la IP elástica
 
Una IP elástica solo puede estar asociada a **una instancia a la vez**. Para pasarla a la instancia nueva:
 
- [ ] EC2 → IP elásticas → seleccionar la IP → **Desasociar**
- [ ] **Asociar** a la instancia nueva
- [ ] Comprobar en Instancias que la nueva muestra esa IP
 
Como esa IP antes era de otra máquina, SSH puede quejarse de que "la huella ha cambiado". No es un ataque: se arregla con `ssh-keygen -R LA_IP` y volviendo a conectar.
 
### 4.3 Conectar desde mi portátil y desde VSCode
 
- [ ] Poner la clave bien protegida: `chmod 400 ~/.ssh/labsuser.pem` (SSH no usa llaves que otros puedan leer)
- [ ] Añadir un alias en `~/.ssh/config`:
 
```
Host practica-01
    HostName LA_IP_ELASTICA
    User ubuntu
    IdentityFile ~/.ssh/labsuser.pem
```
 
- [ ] Probar desde la terminal: `ssh practica-01`
- [ ] En VSCode: `Ctrl+Shift+P` → **Remote-SSH: Connect to Host...** → `practica-01`
- [ ] Comprobar que la terminal es la de la instancia: el prompt dice `ubuntu@ip-...`
 
Un servidor no tiene escritorio ni carpeta `Desktop`. Mi carpeta es `/home/ubuntu`.
 
### 4.4 Preparar la carpeta y Git
 
- [ ] Crear la carpeta del proyecto y trabajar **dentro de ella**: `mkdir ~/practica-01-02`
- [ ] Antes de `git init`, comprobar con `pwd` que **no** estoy en `/home/ubuntu` (si lo hago allí, Git intentaría guardar toda mi carpeta personal, incluida la clave SSH)
- [ ] Crear el `.gitignore` con la línea `.env` **antes** del primer `git add`
- [ ] `git init -b main`
- [ ] Después de cada `git add .`, hacer `git status` y leer la lista: no debe aparecer `.env`
 
### 4.5 Los scripts
 
Los tres scripts empiezan comprobando que se ejecutan con `sudo`, porque instalar programas necesita permisos de administrador.
 
| Script | Qué hace |
|---|---|
| `install_lamp.sh` | Instala Apache, MySQL, PHP y Git, y reinicia Apache |
| `deploy.sh` | Descarga la aplicación, crea la base de datos, la configura y la deja publicada |
| `main.sh` | Ejecuta los dos anteriores en orden, para hacerlo todo con un solo comando |
 
**El archivo `.env`** guarda los datos personales (nombres y contraseña de la base de datos). Los scripts lo leen, y así el código no lleva contraseñas escritas. Lleva estas variables:
 
```
DB_NAME=lamp_db
DB_USER=lamp_user
DB_PASSWORD=(la que yo elija)
DB_HOST=localhost
IP_CLIENTE_MYSQL=localhost
APP_REPO=https://github.com/josejuansanchez/iaw-practica-lamp.git
```
 
`DB_HOST` e `IP_CLIENTE_MYSQL` valen `localhost` porque la base de datos y Apache están en la misma máquina. Tienen que coincidir entre sí: un usuario de MySQL se define por su nombre **y** por desde dónde se conecta.
 
### 4.6 Qué hace `deploy.sh`, en cristiano
 
1. Descarga la aplicación a una carpeta temporal (`/tmp`).
2. Copia los archivos de la aplicación a `/var/www/html`, la carpeta que Apache publica.
3. Crea la base de datos y el usuario con su contraseña.
4. Importa un archivo SQL que crea la tabla `users` (vacía).
5. Edita `config.php` para que la aplicación sepa cómo conectarse a la base de datos.
6. Copia la configuración de Apache (`conf/000-default.conf`).
7. Da la propiedad de los archivos al usuario de Apache (`www-data`), para que pueda leerlos.
8. Comprueba la configuración (`apache2ctl configtest`) **antes** de recargar Apache.
9. Borra los archivos temporales.
 
### 4.7 Ejecutarlo
 
- [ ] `cd ~/practica-01-02/scripts`
- [ ] Dar permiso de ejecución: `chmod +x install_lamp.sh deploy.sh main.sh`
- [ ] `sudo ./main.sh`
 
Un archivo recién creado no se puede ejecutar como programa hasta que tenga el permiso `x`. Sin él sale `Permission denied`.
 
### 4.8 Comprobar que funciona
 
Comprobar de dentro hacia fuera, porque así sé qué parte falla:
 
- [ ] En la instancia: `curl -I http://localhost` debe responder `200 OK` (Apache y la app están bien)
- [ ] En el portátil: abrir **`http://LA_IP_ELASTICA`** en el navegador (con `http://`, no `https://`: esta práctica no tiene certificado)
- [ ] Debe salir la aplicación con una tabla vacía
- [ ] Pulsar *Add New Data*, guardar un usuario de prueba y comprobar que aparece en la lista. Con eso funciona todo junto (PHP, `config.php` y MySQL)
 
## 5. Errores que me salieron y cómo se arreglaron
 
| Error | Por qué ocurría | Solución |
|---|---|---|
| `Permission denied` al ejecutar un script | Faltaba el permiso de ejecución | `chmod +x` |
| `Este script debe ejecutarse con sudo` | Lo lancé sin `sudo` | `sudo ./main.sh` |
| `cp: cannot stat '../conf/000-default.conf'` | El archivo no estaba en `conf/` | Dejar cada archivo donde dice la ruta del script |
| `git status` mostraba miles de archivos (`.vscode-server`...) | Había hecho `git init` en `/home/ubuntu` | `rm -rf ~/.git` y crear el repositorio dentro de la carpeta del proyecto |
| `.env` seguía apareciendo en Git | `.gitignore` solo evita archivos **nuevos**; si Git ya lo vigilaba, hay que quitarlo | `git rm --cached scripts/.env` |
| `Missing or invalid credentials` y `ECONNREFUSED ...vscode-git...sock` | El terminal de VSCode delegaba las credenciales en una sesión que ya no existía | Quitar esas variables del comando (`env -u GIT_ASKPASS ... git push`) o usar un terminal fuera de VSCode |
| `No anonymous write access` | Git subía sin identificarse | Usar un **token** de GitHub como contraseña |
| `Everything up-to-date` / `nothing to commit` | No había cambios nuevos que subir | Es normal: significa que ya estaba todo guardado |
| El navegador dice "No se puede conectar" | Lo más probable: puerto 80 cerrado, IP equivocada, o Firefox probando `https://` | Revisar el grupo de seguridad y abrir `http://LA_IP` |
 
### Cómo leer los errores de red
 
| Síntoma | Qué falla |
|---|---|
| El nombre no se traduce a una IP | DNS |
| Se queda cargando y acaba en *timeout* | Firewall: puerto cerrado o IP equivocada |
| *Connection refused* | Llego a la máquina, pero no hay ningún programa escuchando en ese puerto |
| 403 o 404 | Apache responde, pero falla un permiso o falta el archivo |
 
## 6. Cosas que no debo olvidar
 
- **El `.env` nunca se sube.** Lleva contraseñas. Lo que se sube es el `.env.example`.
- **Los scripts muestran la contraseña en pantalla** (por la opción `set -x`). Taparla en las capturas.
- **El token de GitHub** es como una contraseña: no se pega en chats ni se guarda en el repositorio. Caduca y se puede revocar.
- **Al terminar, parar la instancia** desde la consola de AWS para no gastar crédito del laboratorio.
- **Una IP elástica sin asociar gasta crédito** igual que una en uso: liberarla si ya no se necesita.
 
## 7. Repetirlo desde cero
 
- [ ] Instancia Ubuntu + grupo de seguridad (22, 80, 443)
- [ ] IP elástica asociada
- [ ] Alias en `~/.ssh/config` y conexión desde VSCode
- [ ] Carpeta del proyecto + `.gitignore` con `.env` + `git init`
- [ ] Crear `.env` a partir de `.env.example`
- [ ] `chmod +x` a los scripts y `sudo ./main.sh`
- [ ] Probar `http://LA_IP` y guardar un usuario de prueba
- [ ] `git add .`, mirar `git status`, `git commit`, `git push`
- [ ] Parar la instancia
 
## 8. Capturas
 
**Instancia creada**
 
![Instancia creada](multimedia/instancia%20creada.png)
 
**IP elástica reutilizada**
 
![IP elástica reutilizada](multimedia/ip%20el%C3%A1stica%20reutilizada.png)
 
**Conectado desde VSCode**
 
![Conectado desde VSCode](multimedia/conectado%20desde%20vs%20code.png)
 
**Script de instalación de LAMP**
 
![Script lamp](multimedia/script%20lamp.png)
 
**Script de despliegue**
 
![Script deploy](multimedia/script%20deploy.png)
 
**Web funcionando**
 
![Web funcionando](multimedia/web%20funcionando.png)
 
