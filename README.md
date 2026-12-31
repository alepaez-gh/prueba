# prueba

Repositorio de ejemplos y pruebas.

## MikroTik RouterOS 6.x

Proyecto de referencia para administrar una red con múltiples conexiones a Internet y clientes DHCP, sin publicar configuraciones reales.

- [Manual de instalación y uso](routeros/README.md)
- [Balanceo de tres WAN](routeros/balanceo-tres-wan.rsc)
- [Monitoreo externo y failover](routeros/monitoreo-failover.rsc)
- [Inventario de clientes](routeros/inventario-clientes.rsc)
- [Historial DHCP](routeros/historial-dhcp.rsc)
- [Consumo por cliente y alertas](routeros/monitoreo-consumo.rsc)
- [Configuración local de alertas Telegram](routeros/TELEGRAM.md)

**Parámetros del ejemplo:** medición cada minuto, alerta por 100 Mbps combinados durante cinco muestras consecutivas y chequeo WAN cada 20 segundos. Todos son adaptables.

Las plantillas requieren revisión y pruebas antes de importar. No contienen tokens, configuraciones privadas ni datos de clientes. No reemplazan una copia de seguridad del dispositivo.
