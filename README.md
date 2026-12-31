# prueba

Repositorio de ejemplos y pruebas.

## MikroTik RouterOS 6.x

Proyecto de referencia para administrar una red con múltiples conexiones a Internet y clientes DHCP, sin publicar configuraciones reales.

- [Manual de instalación y uso](MikroTik-Home/README.md)
- [Balanceo de tres WAN](MikroTik-Home/balanceo-tres-wan.rsc)
- [Monitoreo externo y failover](MikroTik-Home/monitoreo-failover.rsc)
- [Inventario de clientes](MikroTik-Home/inventario-clientes.rsc)
- [Historial DHCP](MikroTik-Home/historial-dhcp.rsc)
- [Consumo por cliente y alertas](MikroTik-Home/monitoreo-consumo.rsc)
- [Configuración local de alertas Telegram](MikroTik-Home/TELEGRAM.md)

**Parámetros del ejemplo:** medición cada minuto, alerta por 100 Mbps combinados durante cinco muestras consecutivas y chequeo WAN cada 20 segundos. Todos son adaptables.

Las plantillas requieren revisión y pruebas antes de importar. No contienen tokens, configuraciones privadas ni datos de clientes. No reemplazan una copia de seguridad del dispositivo.

La carpeta `routeros/` se conserva como copia de referencia anterior para no romper enlaces existentes. La carpeta principal del proyecto es `MikroTik-Home/`.
