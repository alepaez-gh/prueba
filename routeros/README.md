# RouterOS 6.x — Balanceo, continuidad e inventario de clientes

Colección de ejemplos genéricos para MikroTik con tres enlaces WAN y una LAN. No contiene configuraciones privadas, nombres de usuarios, direcciones reales, credenciales ni identificadores de clientes. Las herramientas se pueden utilizar por separado.

## Qué hace cada archivo

| Archivo | Función |
|---|---|
| [balanceo-tres-wan.rsc](balanceo-tres-wan.rsc) | Distribuye conexiones nuevas entre tres WAN mediante clasificación por pares de direcciones. Define tres tablas marcadas con una ruta preferida y dos alternativas por tabla. |
| [monitoreo-failover.rsc](monitoreo-failover.rsc) | Comprueba alcance ICMP fuera de los gateways. Cada monitor tiene una ruta de sonda fijada a su WAN y una ruta blackhole de seguridad. Deshabilita y restaura las rutas con comentarios correspondientes a esa WAN. |
| [inventario-clientes.rsc](inventario-clientes.rsc) | Consulta concesiones DHCP en estado bound y cruza MAC con la tabla de hosts del bridge para mostrar IP, hostname, puerto y MAC. Es de solo lectura. |
| [monitoreo-consumo.rsc](monitoreo-consumo.rsc) | Crea colas por cliente DHCP, toma muestras cada minuto y registra alertas por velocidad sostenida. |
| [historial-dhcp.rsc](historial-dhcp.rsc) | Añade un registro DHCP rotativo de 1500 eventos en RAM. Sirve para revisar asignaciones y liberaciones sin escribir continuamente en la memoria flash. |

### Parámetros de referencia

| Parámetro | Valor de ejemplo | Ajustable |
|---|---|---|
| Monitoreo de WAN | 20 segundos, timeout de 3 s | Sí |
| Reparto de conexiones | 3 grupos iguales de ejemplo | Sí, por capacidad real |
| DHCP - historial en RAM | 1500 eventos rotativos | Sí |
| Medición individual | Cada 60 segundos | Sí, recalcular umbrales |
| Alerta por velocidad combinada | Más de 100 Mbps en cada una de 5 muestras | Sí |
| Equivalencia en bytes/minuto | 750.000.000 bytes/minuto | Sí |
| Notificación | Log; Telegram opcional | Sí |
| Techo de cola de ejemplo | 1 Gbps por dirección | Sí, según puerto y capacidad |

La alerta no es una cuota de volumen ni bloquea conexiones. El script cuenta los intervalos y alerta una vez por episodio; no corresponde a una tarea de espionaje de navegación.

## Requisitos y precauciones

- RouterOS 6.x; RouterOS 7 tiene diferencias en tablas y marcas de enrutamiento. Revisar antes de migrar.
- LAN, DHCP, DNS, NAT y firewall ya funcionales; las WAN deben tener conectividad y gateways válidos. Los ejemplos no crean una red completa.
- DHCP central es recomendable cuando puntos de acceso operan como bridges o relays apropiadamente configurados. La tabla del bridge permite asociar el cliente a un puerto si su MAC es visible.
- No usar FastTrack para tráfico enrutado con marcas si se requiere que esas reglas procesen cada conexión.
- Hacer un respaldo y un export de la configuración local. No publicar esos archivos ni tokens en repositorios públicos.
- Usar Safe Mode y una sesión de administración local antes de modificar enrutamiento. Si el dispositivo es remoto, preparar una vía de recuperación independiente.

## 1. Preparar el balanceo

1. Descargar el archivo de balanceo.
2. Editarlo localmente: sustituir la interfaz LAN, red LAN y las tres rutas gateway/interfaz ficticias. Las direcciones incluidas son reservadas para documentación. No utilizarlas en producción.
3. Revisar que no existan rutas ni marcas con el prefijo LAB. Ajustar los grupos según la capacidad efectiva de cada WAN. El ejemplo tiene tres grupos iguales.
4. Asegurar que las rutas de redes internas, administración de equipos y servicios locales queden excluidas de la clasificación. Agregar las excepciones en mangle antes de activar las reglas.
5. Cambiar la variable configured a true únicamente cuando los parámetros sean correctos.
6. Importar el archivo desde Files o Terminal: `/import file-name=balanceo-tres-wan.rsc`. Las rutas y reglas de ejemplo estarán deshabilitadas.
7. Revisar los resultados: `/ip route print detail where comment~"LAB-DEFAULT-"` y `/ip firewall mangle print detail where comment~"LAB-BALANCE-"`.
8. Habilitar primero las rutas y comprobar que el gateway preferido está alcanzable en cada tabla. Luego habilitar las reglas de balanceo. Revisar rutas principales de la tabla sin marca; no las crea este ejemplo.
9. Probar navegación desde la LAN y contadores de mangle. No cerrar Safe Mode hasta verificar conectividad.

El reparto es por conexiones, no suma mágicamente las velocidades de los enlaces en una sola descarga.

## 2. Añadir supervisión externa y failover

1. Adaptar los gateways del archivo de monitoreo al mismo entorno que el balanceo.
2. Elegir un destino ICMP externo diferente por WAN, estable y que responda a ping. Las sondas de ejemplo son ficticias.
3. Guardar el script con configured=true solo tras corregir los valores; importarlo en Safe Mode.
4. Verificar las rutas /32 y sus alternativas blackhole mediante `/ip route print detail where comment~"LAB-PROBE-"`.
5. Verificar que los scripts solo afectan rutas etiquetadas con el sufijo de la WAN correspondiente. Si se quiere que el monitor controle también las rutas sin marca, estas deben llevar los comentarios LAB-DEFAULT-MAIN-A/B/C, según corresponda.
6. Comprobar que las rutas de salida ya están habilitadas y que las sondas responden. Habilitar Netwatch mediante `/tool netwatch enable [find where comment~"LAB-WATCH-"]`.
7. Consultar estado con `/tool netwatch print`. Los tres destinos deben estar UP.
8. En mantenimiento controlado, deshabilitar temporalmente únicamente la ruta fija de una sonda (no la blackhole), esperar una verificación y comprobar que la tabla afectada utiliza una alternativa. Restaurar inmediatamente la ruta de sonda y comprobar que el monitor vuelve a UP y rehabilita las rutas originales.
9. Si se pierde la administración o el tráfico, revertir por Safe Mode o el respaldo.

Netwatch usa un destino por enlace: una caída de ese destino puede producir un falso positivo. No garantiza continuidad de una sesión NAT ya establecida ni de servicios particulares; las sesiones pueden necesitar reconectarse.

## 3. Inventario y seguimiento

Importar `inventario-clientes.rsc` o ejecutar su contenido en Terminal. El informe muestra IP, hostname anunciado por DHCP, puerto de bridge y MAC. Asociar el puerto a la ubicación real del punto de acceso según el cableado local. Un cliente puede usar MAC aleatoria o no anunciar nombre.

WinBox:
- **IP > DHCP Server > Leases:** concesiones, MAC, hostname y estado.
- **Bridge > Hosts:** MAC aprendidas y puerto por el que llegan.
- **Log:** asignaciones y liberaciones DHCP.

Para el historial, importar `historial-dhcp.rsc`. Revisar `/log print where topics~"dhcp"`. Las concesiones bound no equivalen a presencia actual; las ausencias de la tabla bridge tampoco prueban desconexión. No recopilar contenidos de comunicaciones.

El DHCP por sí solo no mide tráfico. El monitor de consumo de la siguiente sección agrega contadores por dirección IP. Evitar publicar IP, MAC y datos personales en GitHub.

## 4. Medición de consumo y alerta de velocidad

1. Revisar que no haya Simple Queues que se superpongan con las IP de clientes y que FastTrack no omita el tráfico a medir.
2. Importar `monitoreo-consumo.rsc` en Safe Mode. La tarea programada queda deshabilitada.
3. Ejecutar `/system script run LAB-TRAFFIC-SYNC` y revisar las colas por cliente. El ejemplo utiliza un techo de 1 Gbps por dirección para activar los contadores; adaptarlo a la capacidad física. No se aplica un límite de 100 Mbps.
4. Generar tráfico normal desde un cliente y verificar que los contadores aumenten en `/queue simple print stats where comment~"LAB-TRAFFIC-"`. WinBox > Queues > Simple Queues muestra Rate, Bytes y paquetes.
5. Ejecutar una sola vez `/system script run LAB-TRAFFIC-ALERT` para inicializar la medición. Habilitar la tarea con `/system scheduler enable [find where name="LAB-TRAFFIC-MONITOR"]`. Confirmar aumento de Run Count y ausencia de errores de script.
6. El monitor calcula subida + bajada a partir de la variación de contadores de bytes. Un minuto supera 100 Mbps si transfiere más de 750.000.000 bytes. Cinco muestras consecutivas generan una alerta en Log. El contador de muestras vuelve a cero al bajar el tráfico; no repite alertas continuamente durante el mismo episodio.
7. Las colas se incorporan para concesiones DHCP activas y se deshabilitan cuando dejan de estar activas. Una IP reasignada, una MAC aleatoria o intervalos de ejecución irregulares pueden afectar la atribución. Los contadores se reinician al reiniciar o modificarse ciertas colas; para históricos duraderos utilizar un colector externo.
8. Si se desea Telegram, seguir la [guía de creación del bot y pruebas HTTPS](TELEGRAM.md), con un chat autorizado. La función opcional puede leer la variable global LABAlertText; no incluir tokens, ID de chat, direcciones ni datos reales de clientes en el repositorio. El ejemplo por sí solo registra alertas localmente: **no envía Telegram**.
9. Para detener el monitor, deshabilitar la tarea LAB-TRAFFIC-MONITOR y las colas con el prefijo LAB-TRAFFIC-. No tocar colas existentes de otros servicios.

El tráfico que permanece dentro de un bridge y no atraviesa el router puede no verse en las colas. La medición no captura contenido de comunicaciones; registra cantidad y velocidad. Evaluar CPU y latencia antes de extenderla a muchos dispositivos.

## 5. Reversión

- Deshabilitar las sondas de ejemplo: `/tool netwatch disable [find where comment~"LAB-WATCH-"]`.
- Deshabilitar las reglas de clasificación: `/ip firewall mangle disable [find where comment~"LAB-BALANCE-"]`.
- Verificar que la tabla principal de enrutamiento funciona antes de deshabilitar rutas marcadas de ejemplo.
- Deshabilitar o retirar solo las rutas y reglas identificadas por los comentarios del ejemplo, incluidas sondas, cuando ya no sean necesarias.
- Para el historial, retirar primero la regla de logging que apunta a CLIENTEVENTS y luego la acción CLIENTEVENTS, si se desea.
- En caso de duda restaurar un respaldo válido desde una sesión local.

## Alcance

Ejemplos educativos y adaptables, no un export de una red específica. Revisar compatibilidad, capacidad del router y topología antes de usar. El inventario y el patrón de monitoreo se han comprobado en RouterOS 6.x, pero estas plantillas genéricas requieren pruebas propias después de sustituir los parámetros.
