# COLORES
ROJO='\033[0;31m'
VERDE='\033[0;32m'
AMARILLO='\033[1;33m'
AZUL='\033[0;34m'
CIAN='\033[0;36m'
NC='\033[0m'

echo -e "${CIAN}==================================================${NC}"
echo -e "${CIAN}          GESTOR DE ADMINISTRACION UBUNTU${NC}"
echo -e "${CIAN}==================================================${NC}"
echo

# Comprobacion de algunos comandos utilizados en el script
for comando in useradd deluser id groupadd usermod gpasswd passwd chage openssl stat chmod chown chgrp ufw ip ping getent; do
    if ! command -v "$comando" >/dev/null 2>&1; then
        echo -e "${AMARILLO}Aviso: no se encuentra el comando $comando.${NC}"
    fi
done

# BUCLE PRINCIPAL
while true
do
    echo
    echo -e "${CIAN}=================== MENU PRINCIPAL ===================${NC}"
    echo "1. Usuarios"
    echo "2. Grupos"
    echo "3. Contraseñas"
    echo "4. Permisos"
    echo "5. Propietarios"
    echo "6. SGID: herencia de grupo en directorios compartidos"
    echo "7. Firewall (UFW)"
    echo "8. TCP/IP"
    echo "9. DNS"
    echo "10. Salir"
    echo -e "${CIAN}=======================================================${NC}"
    read -r -p "Selecciona una opcion: " opcion

    # 1. USUARIOS
    if [ "$opcion" = "1" ]; then
        subopcion=""
        while [ "$subopcion" != "0" ]
        do
            echo
            echo -e "${AZUL}--------------------- USUARIOS -----------------------${NC}"
            echo "1. Crear usuario"
            echo "2. Eliminar usuario"
            echo "3. Consultar usuario"
            echo "0. Volver al menu principal"
            read -r -p "Elige una opcion: " subopcion

            if [ "$subopcion" = "1" ]; then
                if [ "$EUID" -ne 0 ]; then
                    echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                else
                    read -r -p "Nombre del nuevo usuario: " usuario
                    if [ -z "$usuario" ]; then
                        echo -e "${ROJO}Error: el nombre no puede estar vacio.${NC}"
                    elif id "$usuario" >/dev/null 2>&1; then
                        echo -e "${ROJO}Error: ese usuario ya existe.${NC}"
                    else
                        useradd -m -s /bin/bash "$usuario"
                        if [ $? -eq 0 ]; then
                            echo -e "${VERDE}Usuario creado correctamente.${NC}"
                            passwd "$usuario"
                            if [ $? -eq 0 ]; then
                                echo -e "${VERDE}Contraseña establecida correctamente.${NC}"
                            else
                                echo -e "${ROJO}No se pudo establecer la contraseña.${NC}"
                            fi
                        else
                            echo -e "${ROJO}No se pudo crear el usuario.${NC}"
                        fi
                    fi
                fi
            elif [ "$subopcion" = "2" ]; then
                if [ "$EUID" -ne 0 ]; then
                    echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                else
                    read -r -p "Nombre del usuario que quieres eliminar: " usuario
                    if ! id "$usuario" >/dev/null 2>&1; then
                        echo -e "${ROJO}Error: el usuario no existe.${NC}"
                    elif [ "$usuario" = "root" ]; then
                        echo -e "${ROJO}Error: no se puede eliminar el usuario root.${NC}"
                    elif [ -n "$SUDO_USER" ] && [ "$usuario" = "$SUDO_USER" ]; then
                        echo -e "${ROJO}Error: no se permite eliminar el usuario que ejecuto sudo.${NC}"
                    else
                        read -r -p "Eliminar tambien su carpeta personal? (s/n): " confirmar
                        if [ "$confirmar" = "s" ] || [ "$confirmar" = "S" ]; then
                            deluser --remove-home "$usuario"
                        else
                            deluser "$usuario"
                        fi
                        if [ $? -eq 0 ]; then
                            echo -e "${VERDE}Usuario eliminado correctamente.${NC}"
                        else
                            echo -e "${ROJO}No se pudo eliminar el usuario.${NC}"
                        fi
                    fi
                fi
            elif [ "$subopcion" = "3" ]; then
                read -r -p "Nombre del usuario que quieres consultar: " usuario
                if id "$usuario" >/dev/null 2>&1; then
                    echo -e "${VERDE}El usuario existe. Informacion:${NC}"
                    id "$usuario"
                    groups "$usuario"
                    getent passwd "$usuario"
                else
                    echo -e "${ROJO}Error: el usuario no existe.${NC}"
                fi
            elif [ "$subopcion" != "0" ]; then
                echo -e "${ROJO}Opcion no valida.${NC}"
            fi
        done

    # 2. GRUPOS
    elif [ "$opcion" = "2" ]; then
        subopcion=""
        while [ "$subopcion" != "0" ]
        do
            echo
            echo -e "${AZUL}---------------------- GRUPOS ------------------------${NC}"
            echo "1. Crear grupo"
            echo "2. Añadir usuario a un grupo"
            echo "3. Quitar usuario de un grupo"
            echo "4. Consultar grupo"
            echo "0. Volver al menu principal"
            read -r -p "Elige una opcion: " subopcion

            if [ "$subopcion" = "1" ]; then
                if [ "$EUID" -ne 0 ]; then
                    echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                else
                    read -r -p "Nombre del grupo: " grupo
                    if [ -z "$grupo" ]; then
                        echo -e "${ROJO}Error: el nombre no puede estar vacio.${NC}"
                    elif getent group "$grupo" >/dev/null 2>&1; then
                        echo -e "${ROJO}Error: el grupo ya existe.${NC}"
                    else
                        groupadd "$grupo"
                        if [ $? -eq 0 ]; then
                            echo -e "${VERDE}Grupo creado correctamente.${NC}"
                        else
                            echo -e "${ROJO}No se pudo crear el grupo.${NC}"
                        fi
                    fi
                fi
            elif [ "$subopcion" = "2" ] || [ "$subopcion" = "3" ]; then
                if [ "$EUID" -ne 0 ]; then
                    echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                else
                    read -r -p "Nombre del usuario: " usuario
                    read -r -p "Nombre del grupo: " grupo
                    if ! id "$usuario" >/dev/null 2>&1; then
                        echo -e "${ROJO}Error: el usuario no existe.${NC}"
                    elif ! getent group "$grupo" >/dev/null 2>&1; then
                        echo -e "${ROJO}Error: el grupo no existe.${NC}"
                    elif [ "$subopcion" = "2" ]; then
                        usermod -aG "$grupo" "$usuario"
                        if [ $? -eq 0 ]; then
                            echo -e "${VERDE}Usuario añadido al grupo. Debe iniciar una nueva sesion para aplicar el cambio.${NC}"
                        else
                            echo -e "${ROJO}No se pudo añadir el usuario.${NC}"
                        fi
                    else
                        gpasswd -d "$usuario" "$grupo"
                        if [ $? -eq 0 ]; then
                            echo -e "${VERDE}Usuario eliminado del grupo.${NC}"
                        else
                            echo -e "${ROJO}No se pudo quitar el usuario del grupo.${NC}"
                        fi
                    fi
                fi
            elif [ "$subopcion" = "4" ]; then
                read -r -p "Nombre del grupo que quieres consultar: " grupo
                if getent group "$grupo"; then
                    echo -e "${VERDE}Grupo encontrado.${NC}"
                else
                    echo -e "${ROJO}Error: el grupo no existe.${NC}"
                fi
            elif [ "$subopcion" != "0" ]; then
                echo -e "${ROJO}Opcion no valida.${NC}"
            fi
        done

    # 3. CONTRASEÑAS
    elif [ "$opcion" = "3" ]; then
        subopcion=""
        while [ "$subopcion" != "0" ]
        do
            echo
            echo -e "${AZUL}------------------- CONTRASEÑAS ---------------------${NC}"
            echo "1. Generar contraseña con OpenSSL"
            echo "2. Bloquear contraseña"
            echo "3. Desbloquear contraseña"
            echo "4. Consultar estado de contraseña"
            echo "5. Consultar politica de caducidad"
            echo "6. Modificar politica de caducidad"
            echo "0. Volver al menu principal"
            read -r -p "Elige una opcion: " subopcion

            if [ "$subopcion" = "1" ]; then
                read -r -p "Longitud en bytes (minimo 8, por defecto 18): " longitud
                if [ -z "$longitud" ]; then
                    longitud=18
                fi
                if [[ "$longitud" =~ ^[0-9]+$ ]] && [ "$longitud" -ge 8 ] && [ "$longitud" -le 128 ]; then
                    openssl rand -base64 "$longitud"
                    if [ $? -eq 0 ]; then
                        echo -e "${VERDE}Contraseña generada. No se ha asignado a ningun usuario.${NC}"
                    else
                        echo -e "${ROJO}No se pudo generar la contraseña. Comprueba que OpenSSL esta instalado.${NC}"
                    fi
                else
                    echo -e "${ROJO}Longitud no valida. Introduce un numero entre 8 y 128.${NC}"
                fi
            elif [ "$subopcion" = "2" ] || [ "$subopcion" = "3" ] || [ "$subopcion" = "4" ] || [ "$subopcion" = "5" ] || [ "$subopcion" = "6" ]; then
                read -r -p "Nombre del usuario: " usuario
                if ! id "$usuario" >/dev/null 2>&1; then
                    echo -e "${ROJO}Error: el usuario no existe.${NC}"
                elif [ "$subopcion" = "2" ]; then
                    if [ "$EUID" -ne 0 ]; then
                        echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                    else
                        passwd -l "$usuario"
                        if [ $? -eq 0 ]; then
                            echo -e "${VERDE}Contraseña bloqueada.${NC}"
                        else
                            echo -e "${ROJO}No se pudo bloquear la contraseña.${NC}"
                        fi
                    fi
                elif [ "$subopcion" = "3" ]; then
                    if [ "$EUID" -ne 0 ]; then
                        echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                    else
                        passwd -u "$usuario"
                        if [ $? -eq 0 ]; then
                            echo -e "${VERDE}Contraseña desbloqueada.${NC}"
                        else
                            echo -e "${ROJO}No se pudo desbloquear la contraseña.${NC}"
                        fi
                    fi
                elif [ "$subopcion" = "4" ]; then
                    passwd -S "$usuario"
                    echo -e "${CIAN}P = contraseña activa; L = bloqueada; NP = sin contraseña.${NC}"
                elif [ "$subopcion" = "5" ]; then
                    chage -l "$usuario"
                    echo -e "${VERDE}Consulta de caducidad completada.${NC}"
                elif [ "$subopcion" = "6" ]; then
                    if [ "$EUID" -ne 0 ]; then
                        echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                    else
                        read -r -p "Dias minimos entre cambios (-1 = sin minimo): " minimo
                        read -r -p "Dias maximos entre cambios (-1 = sin caducidad): " maximo
                        read -r -p "Dias de aviso antes de caducar: " aviso
                        if [[ "$minimo" =~ ^-?[0-9]+$ ]] && [[ "$maximo" =~ ^-?[0-9]+$ ]] && [[ "$aviso" =~ ^[0-9]+$ ]]; then
                            chage -m "$minimo" -M "$maximo" -W "$aviso" "$usuario"
                            if [ $? -eq 0 ]; then
                                echo -e "${VERDE}Politica de caducidad modificada.${NC}"
                                chage -l "$usuario"
                            else
                                echo -e "${ROJO}No se pudo modificar la politica.${NC}"
                            fi
                        else
                            echo -e "${ROJO}Error: introduce valores numericos validos.${NC}"
                        fi
                    fi
                fi
            elif [ "$subopcion" != "0" ]; then
                echo -e "${ROJO}Opcion no valida.${NC}"
            fi
        done

    # 4. PERMISOS
    elif [ "$opcion" = "4" ]; then
        subopcion=""
        while [ "$subopcion" != "0" ]
        do
            echo
            echo -e "${AZUL}--------------------- PERMISOS ----------------------${NC}"
            echo "1. Consultar permisos"
            echo "2. Modificar permisos"
            echo "0. Volver al menu principal"
            read -r -p "Elige una opcion: " subopcion

            if [ "$subopcion" = "1" ] || [ "$subopcion" = "2" ]; then
                read -r -p "Ruta del archivo o directorio: " ruta
                if [ ! -e "$ruta" ]; then
                    echo -e "${ROJO}Error: la ruta no existe.${NC}"
                elif [ "$subopcion" = "1" ]; then
                    stat -c 'Archivo: %n | Permisos: %A (%a) | Propietario: %U | Grupo: %G' "$ruta"
                    echo -e "${VERDE}Consulta realizada.${NC}"
                else
                    if [ "$EUID" -ne 0 ]; then
                        echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                    else
                        read -r -p "Nuevo permiso en octal (por ejemplo 755 o 644): " permisos
                        if [[ "$permisos" =~ ^[0-7]{3,4}$ ]]; then
                            chmod "$permisos" "$ruta"
                            if [ $? -eq 0 ]; then
                                echo -e "${VERDE}Permisos modificados correctamente.${NC}"
                                stat -c 'Permisos actuales: %A (%a)' "$ruta"
                            else
                                echo -e "${ROJO}No se pudieron modificar los permisos.${NC}"
                            fi
                        else
                            echo -e "${ROJO}Formato no valido. Usa tres o cuatro digitos octales.${NC}"
                        fi
                    fi
                fi
            elif [ "$subopcion" != "0" ]; then
                echo -e "${ROJO}Opcion no valida.${NC}"
            fi
        done

    # 5. PROPIETARIOS
    elif [ "$opcion" = "5" ]; then
        if [ "$EUID" -ne 0 ]; then
            echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
        else
            read -r -p "Ruta del archivo o directorio: " ruta
            if [ ! -e "$ruta" ]; then
                echo -e "${ROJO}Error: la ruta no existe.${NC}"
            else
                echo "Propietario actual:"
                stat -c '%U:%G' "$ruta"
                read -r -p "Nuevo usuario propietario: " usuario
                read -r -p "Nuevo grupo propietario: " grupo
                if ! id "$usuario" >/dev/null 2>&1; then
                    echo -e "${ROJO}Error: el usuario indicado no existe.${NC}"
                elif ! getent group "$grupo" >/dev/null 2>&1; then
                    echo -e "${ROJO}Error: el grupo indicado no existe.${NC}"
                else
                    chown "$usuario:$grupo" "$ruta"
                    if [ $? -eq 0 ]; then
                        echo -e "${VERDE}Propietario y grupo modificados correctamente.${NC}"
                        stat -c 'Nuevo propietario: %U:%G' "$ruta"
                    else
                        echo -e "${ROJO}No se pudo cambiar el propietario.${NC}"
                    fi
                fi
            fi
        fi

    # 6. SGID: HERENCIA DE GRUPO EN DIRECTORIOS COMPARTIDOS
    elif [ "$opcion" = "6" ]; then
        subopcion=""
        while [ "$subopcion" != "0" ]
        do
            echo
            echo -e "${AZUL}----------------------- SGID -------------------------${NC}"
            echo -e "${CIAN}TEORIA:${NC}"
            echo "SGID aplicado a un directorio hace que los archivos y"
            echo "subdirectorios nuevos hereden el grupo propietario de esa carpeta."
            echo "Se representa con una 's' en los permisos del grupo."
            echo "No cambia el grupo de los archivos que ya existian."
            echo
            echo "1. Activar SGID en un directorio compartido"
            echo "2. Consultar permisos y estado SGID"
            echo "3. Desactivar SGID en un directorio"
            echo "0. Volver al menu principal"
            read -r -p "Elige una opcion: " subopcion

            if [ "$subopcion" = "1" ]; then
                if [ "$EUID" -ne 0 ]; then
                    echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                else
                    read -r -p "Ruta del directorio compartido: " ruta
                    if [ ! -d "$ruta" ]; then
                        echo -e "${ROJO}Error: la ruta no existe o no es un directorio.${NC}"
                    else
                        read -r -p "Grupo que sera propietario del directorio: " grupo
                        if ! getent group "$grupo" >/dev/null 2>&1; then
                            echo -e "${ROJO}Error: el grupo no existe. Crealo primero en el apartado 2.${NC}"
                        else
                            chgrp "$grupo" "$ruta"
                            if [ $? -eq 0 ]; then
                                chmod g+rwx,g+s "$ruta"
                                if [ $? -eq 0 ]; then
                                    echo -e "${VERDE}SGID activado correctamente.${NC}"
                                    echo -e "${VERDE}Los nuevos archivos heredaran el grupo $grupo.${NC}"
                                    echo "Permisos y grupo actuales:"
                                    stat -c '%A (%a) | Propietario: %U | Grupo: %G' "$ruta"
                                    echo -e "${AMARILLO}Aviso: los usuarios deben pertenecer al grupo y tener permisos adecuados.${NC}"
                                else
                                    echo -e "${ROJO}El grupo se cambio, pero no se pudo activar SGID o los permisos de grupo.${NC}"
                                fi
                            else
                                echo -e "${ROJO}No se pudo cambiar el grupo propietario del directorio.${NC}"
                            fi
                        fi
                    fi
                fi
            elif [ "$subopcion" = "2" ]; then
                read -r -p "Ruta del directorio que quieres consultar: " ruta
                if [ ! -d "$ruta" ]; then
                    echo -e "${ROJO}Error: la ruta no existe o no es un directorio.${NC}"
                else
                    stat -c 'Permisos: %A (%a) | Propietario: %U | Grupo: %G' "$ruta"
                    ls -ld "$ruta"
                    echo -e "${CIAN}Busca una 's' en la posicion de permisos del grupo para identificar SGID activo.${NC}"
                fi
            elif [ "$subopcion" = "3" ]; then
                if [ "$EUID" -ne 0 ]; then
                    echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                else
                    read -r -p "Ruta del directorio al que quieres quitar SGID: " ruta
                    if [ ! -d "$ruta" ]; then
                        echo -e "${ROJO}Error: la ruta no existe o no es un directorio.${NC}"
                    else
                        chmod g-s "$ruta"
                        if [ $? -eq 0 ]; then
                            echo -e "${VERDE}Permiso SGID desactivado.${NC}"
                            stat -c 'Permisos actuales: %A (%a) | Grupo: %G' "$ruta"
                        else
                            echo -e "${ROJO}No se pudo desactivar SGID.${NC}"
                        fi
                    fi
                fi
            elif [ "$subopcion" != "0" ]; then
                echo -e "${ROJO}Opcion no valida.${NC}"
            fi
        done

    # 7. FIREWALL
    elif [ "$opcion" = "7" ]; then
        subopcion=""
        while [ "$subopcion" != "0" ]
        do
            echo
            echo -e "${AZUL}--------------------- FIREWALL -----------------------${NC}"
            echo "1. Consultar estado de UFW"
            echo "2. Activar UFW"
            echo "3. Desactivar UFW"
            echo "4. Permitir puerto TCP/UDP"
            echo "5. Bloquear puerto TCP/UDP"
            echo "0. Volver al menu principal"
            read -r -p "Elige una opcion: " subopcion

            if [ "$subopcion" = "1" ]; then
                ufw status verbose
                if [ $? -eq 0 ]; then
                    echo -e "${VERDE}Consulta del firewall completada.${NC}"
                else
                    echo -e "${ROJO}No se pudo consultar UFW. Comprueba que esta instalado.${NC}"
                fi
            elif [ "$subopcion" = "2" ]; then
                if [ "$EUID" -ne 0 ]; then
                    echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                else
                    echo -e "${AMARILLO}Asegurate de permitir SSH antes de activar UFW si administras el equipo a distancia.${NC}"
                    read -r -p "Confirmas la activacion? (s/n): " confirmar
                    if [ "$confirmar" = "s" ] || [ "$confirmar" = "S" ]; then
                        ufw enable
                        if [ $? -eq 0 ]; then
                            echo -e "${VERDE}Firewall activado.${NC}"
                        else
                            echo -e "${ROJO}No se pudo activar UFW.${NC}"
                        fi
                    else
                        echo -e "${AMARILLO}Operacion cancelada.${NC}"
                    fi
                fi
            elif [ "$subopcion" = "3" ]; then
                if [ "$EUID" -ne 0 ]; then
                    echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                else
                    read -r -p "Confirmas que quieres desactivar UFW? (s/n): " confirmar
                    if [ "$confirmar" = "s" ] || [ "$confirmar" = "S" ]; then
                        ufw disable
                        if [ $? -eq 0 ]; then
                            echo -e "${VERDE}Firewall desactivado.${NC}"
                        else
                            echo -e "${ROJO}No se pudo desactivar UFW.${NC}"
                        fi
                    else
                        echo -e "${AMARILLO}Operacion cancelada.${NC}"
                    fi
                fi
            elif [ "$subopcion" = "4" ] || [ "$subopcion" = "5" ]; then
                if [ "$EUID" -ne 0 ]; then
                    echo -e "${ROJO}Error: ejecuta el script con sudo.${NC}"
                else
                    read -r -p "Numero de puerto (1-65535): " puerto
                    read -r -p "Protocolo (tcp/udp): " protocolo
                    if [[ "$puerto" =~ ^[0-9]+$ ]] && [ "$puerto" -ge 1 ] && [ "$puerto" -le 65535 ]; then
                        if [ "$protocolo" = "tcp" ] || [ "$protocolo" = "udp" ]; then
                            if [ "$subopcion" = "4" ]; then
                                ufw allow "$puerto/$protocolo"
                            else
                                ufw deny "$puerto/$protocolo"
                            fi
                            if [ $? -eq 0 ]; then
                                echo -e "${VERDE}Regla de firewall aplicada correctamente.${NC}"
                            else
                                echo -e "${ROJO}No se pudo aplicar la regla. Comprueba UFW.${NC}"
                            fi
                        else
                            echo -e "${ROJO}Protocolo no valido. Escribe tcp o udp.${NC}"
                        fi
                    else
                        echo -e "${ROJO}Puerto no valido. Debe estar entre 1 y 65535.${NC}"
                    fi
                fi
            elif [ "$subopcion" != "0" ]; then
                echo -e "${ROJO}Opcion no valida.${NC}"
            fi
        done

    # 8. TCP/IP
    elif [ "$opcion" = "8" ]; then
        subopcion=""
        while [ "$subopcion" != "0" ]
        do
            echo
            echo -e "${AZUL}---------------------- TCP/IP ------------------------${NC}"
            echo "1. Consultar interfaces e IP"
            echo "2. Consultar tabla de rutas"
            echo "3. Comprobar conectividad con ping"
            echo "0. Volver al menu principal"
            read -r -p "Elige una opcion: " subopcion

            if [ "$subopcion" = "1" ]; then
                ip -brief address
                if [ $? -eq 0 ]; then
                    echo -e "${VERDE}Consulta de interfaces completada.${NC}"
                else
                    echo -e "${ROJO}No se pudieron consultar las interfaces.${NC}"
                fi
            elif [ "$subopcion" = "2" ]; then
                ip route
                if [ $? -eq 0 ]; then
                    echo -e "${VERDE}Consulta de rutas completada.${NC}"
                else
                    echo -e "${ROJO}No se pudo consultar la tabla de rutas.${NC}"
                fi
            elif [ "$subopcion" = "3" ]; then
                read -r -p "Introduce una IP o nombre de dominio: " destino
                ping -c 4 -W 2 "$destino"
                if [ $? -eq 0 ]; then
                    echo -e "${VERDE}Hay conectividad con el destino.${NC}"
                else
                    echo -e "${ROJO}No se ha recibido respuesta del destino.${NC}"
                fi
            elif [ "$subopcion" != "0" ]; then
                echo -e "${ROJO}Opcion no valida.${NC}"
            fi
        done

    # 9. DNS
    elif [ "$opcion" = "9" ]; then
        subopcion=""
        while [ "$subopcion" != "0" ]
        do
            echo
            echo -e "${AZUL}------------------------ DNS --------------------------${NC}"
            echo "1. Consultar servidores DNS"
            echo "2. Comprobar resolucion de nombres"
            echo "0. Volver al menu principal"
            read -r -p "Elige una opcion: " subopcion

            if [ "$subopcion" = "1" ]; then
                if command -v resolvectl >/dev/null 2>&1; then
                    resolvectl status
                else
                    cat /etc/resolv.conf
                fi
                echo -e "${VERDE}Consulta de DNS completada.${NC}"
            elif [ "$subopcion" = "2" ]; then
                read -r -p "Introduce un dominio (por ejemplo ubuntu.com): " dominio
                getent ahosts "$dominio"
                if [ $? -eq 0 ]; then
                    echo -e "${VERDE}El nombre se ha resuelto correctamente.${NC}"
                else
                    echo -e "${ROJO}No se ha podido resolver el nombre.${NC}"
                fi
            elif [ "$subopcion" != "0" ]; then
                echo -e "${ROJO}Opcion no valida.${NC}"
            fi
        done

    # 10. SALIR
    elif [ "$opcion" = "10" ]; then
        echo -e "${VERDE}Saliendo del gestor de Ubuntu. Hasta pronto.${NC}"
        break

    else
        echo -e "${ROJO}Opcion no valida. Selecciona una opcion del menu.${NC}"
    fi
done
