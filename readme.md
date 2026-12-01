# Gestor de administración Ubuntu

Script en Bash (`gestor_ubuntu_ampliado.sh`) que reúne en un menú interactivo las tareas básicas de administración: usuarios, grupos, contraseñas, permisos, propietarios, SGID, firewall, TCP/IP y DNS.

## Cómo ejecutarlo

```bash
sudo bash gestor_ubuntu_ampliado.sh
```

Se usa `bash` de forma explícita porque el archivo no empieza con `#!/bin/bash` y utiliza sintaxis propia de Bash (`[[ ]]`).

Sin `sudo`, el menú funciona y permite varias consultas, pero las opciones que modifican el sistema muestran un error.

## Estructura general

El script tiene cuatro partes:

1. **Colores:** variables con códigos ANSI. `NC` (*No Color*) devuelve el texto a su color normal.
2. **Comprobación de comandos:** un bucle `for` revisa con `command -v` los comandos de la lista. Si falta alguno, avisa y continúa.
3. **Bucle principal:** `while true` muestra el menú y lee la opción. Solo termina con la opción 10 (`break`).
4. **Submenús:** casi todos los apartados tienen su propio `while`, que se repite hasta elegir `0`. La opción 5 (Propietarios) se ejecuta una vez y vuelve al menú principal.

```text
Menú principal (while true)
 └── if / elif según la opción
      └── Submenú (while subopcion != 0)
           └── Comprobaciones → comando → mensaje de resultado
```

## Patrones que se repiten

| Código | Qué hace |
|---|---|
| `read -r -p "texto" variable` | Pide un dato; `-r` evita que `\` se interprete |
| `[ "$EUID" -ne 0 ]` | Comprueba si **no** se está ejecutando como root |
| `[ -z "$var" ]` / `[ -n "$var" ]` | La variable está vacía / no está vacía |
| `id "$usuario"` | Comprueba que el usuario existe |
| `getent group "$grupo"` | Comprueba que el grupo existe |
| `[ -e "$ruta" ]` / `[ -d "$ruta" ]` | La ruta existe / es un directorio |
| `>/dev/null 2>&1` | Oculta la salida normal y los errores |
| `$?` | Código del último comando: `0` significa éxito |
| `[[ "$x" =~ patrón ]]` | Valida el dato con una expresión regular |

## Apartados del menú

"Root" indica si la opción exige `sudo` según el script.

### 1. Usuarios

| Opción | Comandos | Root | Detalles |
|---|---|---|---|
| Crear | `useradd -m -s /bin/bash`, `passwd` | Sí | Crea la carpeta personal, asigna Bash y pide contraseña. Rechaza nombres vacíos o repetidos |
| Eliminar | `deluser` (`--remove-home`) | Sí | Impide borrar `root` y el usuario que ejecutó `sudo` |
| Consultar | `id`, `groups`, `getent passwd` | No | Muestra UID, GID, grupos y la entrada de la cuenta |

### 2. Grupos

| Opción | Comando | Root |
|---|---|---|
| Crear grupo | `groupadd` | Sí |
| Añadir usuario | `usermod -aG` | Sí |
| Quitar usuario | `gpasswd -d` | Sí |
| Consultar grupo | `getent group` | No |

En `usermod -aG`, la `a` (*append*) es importante: sin ella, `-G` sustituiría todos los grupos secundarios del usuario. El cambio se aplica al iniciar una nueva sesión.

### 3. Contraseñas

| Opción | Comando | Root |
|---|---|---|
| Generar contraseña | `openssl rand -base64` | No |
| Bloquear | `passwd -l` | Sí |
| Desbloquear | `passwd -u` | Sí |
| Estado | `passwd -S` | No lo comprueba |
| Ver caducidad | `chage -l` | No lo comprueba |
| Cambiar caducidad | `chage -m -M -W` | Sí |

- La longitud se pide en **bytes** (de 8 a 128, por defecto 18). El texto en Base64 es más largo: 18 bytes dan 24 caracteres. Con longitudes grandes puede salir en varias líneas.
- La contraseña generada solo se muestra; no se asigna a nadie.
- Estados: `P` activa, `L` bloqueada, `NP` sin contraseña.
- En la caducidad: `-m` días mínimos, `-M` días máximos, `-W` días de aviso.

### 4. Permisos

- **Consultar** (sin root): `stat` muestra permisos en letras y en octal, propietario y grupo.
- **Modificar** (root): `chmod` con 3 o 4 dígitos del 0 al 7.

Cada dígito suma lectura (4), escritura (2) y ejecución (1), en este orden: propietario, grupo y otros.

| Octal | Permisos | Uso habitual |
|---|---|---|
| `755` | `rwxr-xr-x` | Directorios y scripts |
| `644` | `rw-r--r--` | Archivos normales |

El cambio no es recursivo: solo afecta a la ruta indicada.

### 5. Propietarios

Requiere root. Muestra el propietario actual, pide un usuario y un grupo, comprueba que existen y ejecuta `chown usuario:grupo ruta`.

### 6. SGID en directorios compartidos

El SGID en un directorio hace que los archivos y subdirectorios **nuevos** hereden el grupo de esa carpeta. Los subdirectorios nuevos heredan además el propio SGID.

| Opción | Comandos | Root |
|---|---|---|
| Activar | `chgrp`, `chmod g+rwx,g+s` | Sí |
| Consultar | `stat`, `ls -ld` | No |
| Desactivar | `chmod g-s` | Sí |

Ejemplo de permisos con SGID activo:

```text
drwxrwsr-x
      ^ la "s" sustituye a la "x" del grupo
```

A tener en cuenta:

- Los archivos que ya existían no cambian de grupo.
- Heredar el grupo no garantiza que sus miembros puedan editar los archivos: eso depende de los permisos de cada archivo y de la `umask`.
- Al desactivar SGID, el grupo propietario y los permisos `rwx` del grupo se mantienen.

### 7. Firewall (UFW)

| Opción | Comando | Root |
|---|---|---|
| Estado | `ufw status verbose` | No lo comprueba (UFW lo necesita) |
| Activar | `ufw enable` | Sí, con confirmación |
| Desactivar | `ufw disable` | Sí, con confirmación |
| Permitir puerto | `ufw allow puerto/protocolo` | Sí |
| Bloquear puerto | `ufw deny puerto/protocolo` | Sí |

Valida que el puerto esté entre 1 y 65535 y que el protocolo sea `tcp` o `udp` en minúsculas. Si administras el equipo por SSH, permite antes su puerto (normalmente `22/tcp`).

### 8. TCP/IP

| Opción | Comando | Qué muestra |
|---|---|---|
| Interfaces | `ip -brief address` | Interfaces, estado y direcciones IP |
| Rutas | `ip route` | Tabla de rutas y puerta de enlace |
| Ping | `ping -c 4 -W 2` | Envía 4 paquetes y espera hasta 2 s la respuesta |

Que no haya respuesta al ping no siempre indica que el destino esté caído: algunos equipos lo bloquean.

### 9. DNS

- **Servidores DNS:** usa `resolvectl status`; si no existe, lee `/etc/resolv.conf`.
- **Resolución de nombres:** `getent ahosts dominio` devuelve las IP asociadas.

### 10. Salir

Muestra un mensaje de despedida y rompe el bucle principal con `break`.

## Limitaciones y posibles mejoras

- Añadir `#!/bin/bash` como primera línea.
- `passwd -S`, `chage -l` y `ufw status` pueden fallar sin `sudo` al consultar datos protegidos. Conviene ejecutar todo el script con `sudo`.
- Las opciones de estado y caducidad de contraseña, y la consulta de DNS, muestran sus mensajes sin comprobar `$?`, aunque el comando haya fallado.
- La caducidad acepta números negativos distintos de `-1`; la validación podría ser más estricta.
- El menú usa cadenas de `if / elif`; con `case` sería más corto y legible.

## Precaución

El script modifica usuarios, permisos y firewall de verdad. Pruébalo primero en una máquina virtual.