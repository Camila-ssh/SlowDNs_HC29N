# SlowDNs_HC29N

Servidor SlowDNS para HTTP Custom, distribuido como un paquete para **Linux x86_64 (AMD64)**. Incluye el ejecutable `slowdns`, el instalador `install.sh` y documentación.

El instalador configura el servicio `slowdns.service`, genera las claves del servidor y permite enviar las conexiones al servicio SSH u otro destino configurado.

## Requisitos

- VPS Linux **x86_64**, con systemd y acceso root. Este paquete no es para ARM/ARM64.
- Bash, `tar`, `curl`, `ip`, `ss` y las herramientas habituales del sistema.
- Un dominio o subdominio con delegación DNS hacia el VPS.
- Puerto **UDP 53** disponible y permitido en el firewall del VPS y en el panel del proveedor.
- Servicio SSH disponible en el destino configurado; por defecto, `127.0.0.1:22`.
- Una versión compatible de HTTP Custom. La documentación incluida indica actualizar la aplicación si todavía se usa el build 934; no especifica la versión mínima compatible.

El instalador no instala ni configura el servidor SSH y no abre automáticamente los puertos del firewall.

## Preparar el dominio

Ejemplo: si tu dominio es `example.com` y tu VPS tiene la IP pública `IP_DEL_VPS`, crea estos registros en tu proveedor DNS:

| Tipo | Nombre completo | Destino |
| --- | --- | --- |
| A | `ns1.example.com` | `IP_DEL_VPS` |
| NS | `dns.example.com` | `ns1.example.com` |

En proveedores que completan el dominio automáticamente, los nombres pueden introducirse como `ns1` y `dns`. El registro A debe resolver directamente a la IP del VPS; si el proveedor ofrece proxy HTTP, desactívalo para ese registro.

En este ejemplo, el dominio que debes introducir en el instalador y en HTTP Custom es **`dns.example.com`**. Espera a que los registros DNS se propaguen antes de probar la conexión.

## Instalación

Inicia sesión como root en el VPS. Si usas una cuenta con sudo:

```bash
sudo -i
```

Comprueba la arquitectura:

```bash
uname -m
```

Para este paquete debe mostrar `x86_64`.

En Debian o Ubuntu, puedes instalar las herramientas necesarias con:

```bash
apt-get update
apt-get install -y ca-certificates curl tar iproute2 iptables
```

Este comando de dependencias corresponde a Debian/Ubuntu; no implica que el paquete se haya probado en todas sus versiones. El instalador también contempla reglas de red con `iptables`/`ip6tables` y requiere esas herramientas cuando dichas reglas están configuradas.

Para una instalación nueva, descarga y extrae el paquete:

```bash
install -d -m 700 /root/slowdns
cd /root/slowdns
curl -fL --retry 3 -o slowdns-linux-amd64.tar.gz https://raw.githubusercontent.com/Camila-ssh/SlowDNs_HC29N/main/slowdns-linux-amd64.tar.gz
tar -xzf slowdns-linux-amd64.tar.gz slowdns install.sh
chmod 755 slowdns
chmod 700 install.sh
bash /root/slowdns/install.sh install
```

El instalador solicita estos datos. Pulsa Enter para aceptar los valores predeterminados:

| Campo | Valor de ejemplo |
| --- | --- |
| Listener IP | `auto` para las direcciones IPv4/IPv6 disponibles, o una IP asignada al VPS |
| UDP port | `53` |
| SlowDNS domain | `dns.example.com` |
| SSH/upstream destination | `127.0.0.1:22`, si SSH escucha en el puerto 22 del mismo VPS |

Los menús y mensajes del instalador están en inglés. También puedes abrir el menú con `bash /root/slowdns/install.sh` y elegir **1. Install**.

Al terminar, el instalador habilita el inicio automático y comprueba que el servicio esté activo y tenga un listener UDP. Esto no comprueba la conexión completa desde HTTP Custom ni la delegación DNS externa.

## Conectar desde HTTP Custom

Muestra la clave pública:

```bash
cat /root/slowdns/server.pub
```

En los ajustes SlowDNS de HTTP Custom, introduce la IP pública del VPS, el dominio configurado y el contenido de `server.pub`. Configura también las credenciales SSH válidas para el destino elegido.

Según la documentación del paquete, los tipos disponibles son **TXT, NULL, ST, FT, RX y VX**. Usa **Automatic** o prueba uno de los tipos admitidos por tu versión de HTTP Custom.

**No compartas `server.key`: es la clave privada.** La clave que se copia al cliente es `server.pub`.

## Administración

```bash
# Ver el estado
systemctl status slowdns --no-pager

# Seguir los registros; Ctrl+C para salir
journalctl -u slowdns -f

# Reiniciar
systemctl restart slowdns

# Detener
systemctl stop slowdns

# Ver la ayuda del instalador
bash /root/slowdns/install.sh --help
```

Archivos generados:

| Ruta | Contenido |
| --- | --- |
| `/root/slowdns/slowdns.env` | Configuración del servicio |
| `/root/slowdns/server.key` | Clave privada |
| `/root/slowdns/server.pub` | Clave pública para el cliente |
| `/etc/systemd/system/slowdns.service` | Unidad systemd |

Conserva `install.sh` en su ubicación mientras el servicio esté instalado: puede ser utilizado por los hooks de red. El servicio se ejecuta como root; mantén la carpeta y sus archivos bajo propiedad de root y sin permisos de escritura para otros usuarios.

## Actualizar o reinstalar

Detén el servicio antes de reemplazar el ejecutable o el instalador:

```bash
systemctl stop slowdns.service
```

Guarda una copia de `slowdns.env`, `server.key` y `server.pub` en una ubicación privada. Descarga y extrae la nueva versión como en la instalación, conservando esos tres archivos, y ejecuta:

```bash
bash /root/slowdns/install.sh install
```

El instalador reutiliza la configuración y las claves existentes. Reiniciar interrumpe las conexiones activas. Si detecta una unidad systemd con cambios incompatibles, se detiene para que se revise.

## Desinstalar

```bash
bash /root/slowdns/install.sh uninstall
```

Detiene, deshabilita y elimina el servicio systemd. Conserva el ejecutable, el instalador, la configuración y las claves en `/root/slowdns`.

## Problemas frecuentes

- **Puerto ocupado:** comprueba `ss -lunp 'sport = :53'`. El instalador no detiene otros servicios DNS; selecciona una IP asignada al VPS donde el puerto esté disponible o revisa el conflicto.
- **Servicio activo sin conexión:** revisa la delegación NS, el registro A, el acceso UDP 53 en ambos firewalls, la clave pública y la compatibilidad de HTTP Custom.
- **SSH en otro puerto:** introduce ese puerto en el destino upstream en lugar de `127.0.0.1:22`.
- **Error de formato del ejecutable:** comprueba que el VPS sea Linux x86_64. Este archivo no proporciona un binario para ARM.
- **Permisos rechazados:** ejecuta como root, usa una ruta sin espacios y mantén la carpeta y los archivos bajo propiedad de root, sin escritura para grupo u otros usuarios.

## Alcance de esta documentación

Las instrucciones se basan en la lectura de `install.sh`, la documentación incluida en el archivo publicado y la identificación estática del ejecutable como ELF x86_64. No se ha validado una instalación real ni una conexión desde HTTP Custom. El paquete publicado no incluye el código fuente del ejecutable.
