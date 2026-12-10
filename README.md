# SlowDNs_HC29N

## Instalación automática

Ejecuta como **root** en un VPS **Debian/Ubuntu x86_64 con systemd**:

```bash
curl -fL --retry 3 -o /root/setup-slowdns.sh https://raw.githubusercontent.com/Camila-ssh/SlowDNs_HC29N/main/setup.sh && bash /root/setup-slowdns.sh
```

**En una instalación nueva solo pregunta el dominio NS**, por ejemplo `dnshc.teamlabs.site`. Detecta la IPv4 asignada al VPS, usa **UDP 53** y reenvía las conexiones a **SSH en `127.0.0.1:22`**. Escucha en esa IP concreta para evitar el conflicto con el DNS local `127.0.0.53` de systemd-resolved.

Al finalizar muestra la IP de escucha, el puerto SlowDNS, el dominio, el destino SSH, la clave pública, la ruta de configuración y los comandos de estado, logs y desinstalación. No crea usuarios SSH ni muestra sus contraseñas: utiliza una cuenta existente del VPS.

En una instalación existente conserva dominio, claves y configuración y no vuelve a preguntar. La reinstalación reinicia el servicio e interrumpe las conexiones activas.

## Requisitos

- Linux x86_64/AMD64 con systemd activo y apt-get. No sirve para ARM/ARM64.
- Acceso root y acceso a Internet para descargar el paquete y las dependencias.
- SSH escuchando en `127.0.0.1:22` para la configuración predeterminada.
- Un dominio con delegación NS hacia el VPS.
- UDP 53 disponible en la IP elegida y permitido en el firewall local y del proveedor.
- HTTP Custom compatible. La documentación original indica actualizar si todavía usas el build 934; no especifica una versión mínima.

El instalador automático instala las herramientas necesarias y el paquete SlowDNS. No instala SSH, no modifica la zona DNS y no abre reglas de permiso del firewall. Configura reglas NOTRACK de UDP 53 en instalaciones nuevas y las retira cuando se detiene el servicio. Mantiene los ajustes de red existentes al reinstalar.

## Preparar el dominio y el firewall

Ejemplo para un dominio `teamlabs.site` y un VPS con IP pública `IP_DEL_VPS`:

| Tipo | Nombre completo | Destino |
| --- | --- | --- |
| A | `ns1.teamlabs.site` | `IP_DEL_VPS` |
| NS | `dnshc.teamlabs.site` | `ns1.teamlabs.site` |

En este ejemplo introduce **`dnshc.teamlabs.site`** cuando el instalador pregunte el dominio NS. El registro A debe resolver directamente al VPS, sin proxy HTTP.

Permite **UDP 53** en el firewall del VPS y en el panel del proveedor. Las reglas NOTRACK no sustituyen las reglas que permiten tráfico. En VPS con NAT, la IP de escucha detectada puede ser privada: utiliza en el cliente la IP pública y configura el reenvío UDP correspondiente en el proveedor.

Si otro servicio ya ocupa UDP 53 en la IP elegida, el instalador se detiene sin apagarlo. Comprueba el conflicto con:

```bash
ss -lunp 'sport = :53'
```

## Datos para HTTP Custom

| Campo | Valor |
| --- | --- |
| IP del servidor | La IP pública del VPS |
| Puerto SlowDNS | **53 / UDP** |
| Dominio NS | El dominio indicado al instalar |
| Public key | La clave pública mostrada al terminar |
| Credenciales SSH | Usuario y contraseña existentes en el VPS |
| Puerto SSH, si se solicita | **22 / TCP** con la configuración predeterminada |

La documentación original indica los tipos TXT, NULL, ST, FT, RX y VX; utiliza Automatic o un tipo compatible con tu versión de HTTP Custom.

Para consultar otra vez la clave pública:

```bash
cat /root/slowdns/server.pub
```

**No compartas `server.key`: es la clave privada.**

## Administración

```bash
# Estado
systemctl status slowdns --no-pager

# Logs (Ctrl+C para salir)
journalctl -u slowdns -f

# Reiniciar
systemctl restart slowdns

# Detener
systemctl stop slowdns

# Desinstalar
bash /root/slowdns/install.sh uninstall
```

La desinstalación detiene y elimina el servicio, pero conserva los archivos y las claves en `/root/slowdns`.

## Archivos

| Ruta | Contenido |
| --- | --- |
| `/root/slowdns/slowdns` | Ejecutable Linux x86_64 |
| `/root/slowdns/install.sh` | Instalador y hooks de red; conservar mientras el servicio esté instalado |
| `/root/slowdns/slowdns.env` | Configuración guardada |
| `/root/slowdns/server.key` | Clave privada |
| `/root/slowdns/server.pub` | Clave pública |
| `/etc/systemd/system/slowdns.service` | Servicio systemd |

El servicio se ejecuta como root. Mantén los archivos bajo propiedad de root y sin escritura para otros usuarios.

## Actualizar

Guarda una copia privada de `slowdns.env`, `server.key` y `server.pub`, y repite el comando de instalación automática. Descarga el paquete antes de detener el servicio, lo detiene usando los hooks anteriores y reemplaza solo el ejecutable y el instalador. Después reutiliza las claves y configuración existentes.

Si tu SSH usa otro puerto, ajusta `SLOWDNS_UPSTREAM_ADDR` en `/root/slowdns/slowdns.env` y reinicia el servicio.

## Validación

El ejecutable original se conserva sin cambios y fue identificado como ELF x86_64. Los scripts se revisaron con `bash -n` y se comprobaron la selección de IP y la conservación de los ajustes mediante pruebas con comandos simulados. La versión automática todavía necesita validación en un VPS real y una conexión desde HTTP Custom. El paquete no incluye el código fuente del ejecutable.
