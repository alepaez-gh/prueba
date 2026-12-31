# RouterOS 6.x - Ejemplo generico de balanceo 3 WAN y conmutacion.
# NO importar sin adaptar y verificar, hacer backup y usar Safe Mode.
# Este ejemplo usa direcciones reservadas para documentacion y nombres ficticios.
# Requiere LAN, NAT, DHCP/estaticas WAN y firewall existentes; sin FastTrack
# para el trafico marcado. No configura esos componentes ni rutas principales.
# Elegir prefijo LAN real y gateways/interface reales.
# Las reglas se crean DESHABILITADAS hasta revisar las rutas y el resultado.
{
    :local lan "LAN-EXAMPLE"
    :local subnet "10.0.50.0/24"
    :local gwA "198.51.100.1%WAN-A"
    :local gwB "203.0.113.1%WAN-B"
    :local gwC "192.0.2.1%WAN-C"
    # Cambiar a true solo despues de parametrizar y respaldar.
    :local configured false
    :if (!$configured) do={:error "Configurar parametros antes de ejecutar"}
    :if ([:len [/ip route find where comment~"LAB-DEFAULT-"]]>0) do={:error "Ya existen rutas LAB"}
    :if ([:len [/ip firewall mangle find where comment~"LAB-BALANCE-"]]>0) do={:error "Ya existen reglas LAB"}
    # Cada tabla tiene salida preferida y dos alternativas.
    /ip route add dst-address=0.0.0.0/0 gateway=$gwA distance=1 check-gateway=ping routing-mark=LAB-A comment=LAB-DEFAULT-A-A disabled=yes
    /ip route add dst-address=0.0.0.0/0 gateway=$gwB distance=2 check-gateway=ping routing-mark=LAB-A comment=LAB-DEFAULT-A-B disabled=yes
    /ip route add dst-address=0.0.0.0/0 gateway=$gwC distance=3 check-gateway=ping routing-mark=LAB-A comment=LAB-DEFAULT-A-C disabled=yes
    /ip route add dst-address=0.0.0.0/0 gateway=$gwB distance=1 check-gateway=ping routing-mark=LAB-B comment=LAB-DEFAULT-B-B disabled=yes
    /ip route add dst-address=0.0.0.0/0 gateway=$gwC distance=2 check-gateway=ping routing-mark=LAB-B comment=LAB-DEFAULT-B-C disabled=yes
    /ip route add dst-address=0.0.0.0/0 gateway=$gwA distance=3 check-gateway=ping routing-mark=LAB-B comment=LAB-DEFAULT-B-A disabled=yes
    /ip route add dst-address=0.0.0.0/0 gateway=$gwC distance=1 check-gateway=ping routing-mark=LAB-C comment=LAB-DEFAULT-C-C disabled=yes
    /ip route add dst-address=0.0.0.0/0 gateway=$gwA distance=2 check-gateway=ping routing-mark=LAB-C comment=LAB-DEFAULT-C-A disabled=yes
    /ip route add dst-address=0.0.0.0/0 gateway=$gwB distance=3 check-gateway=ping routing-mark=LAB-C comment=LAB-DEFAULT-C-B disabled=yes
    # Tres grupos iguales, ajustables a velocidades efectivas.
    # Agregar excepciones de redes internas y de gestion ANTES de activar.
    /ip firewall mangle add chain=prerouting in-interface=$lan src-address=$subnet dst-address-type=!local connection-state=new connection-mark=no-mark per-connection-classifier=both-addresses:3/0 action=mark-connection new-connection-mark=LAB-A passthrough=yes comment=LAB-BALANCE-GROUP-A disabled=yes
    /ip firewall mangle add chain=prerouting in-interface=$lan src-address=$subnet dst-address-type=!local connection-state=new connection-mark=no-mark per-connection-classifier=both-addresses:3/1 action=mark-connection new-connection-mark=LAB-B passthrough=yes comment=LAB-BALANCE-GROUP-B disabled=yes
    /ip firewall mangle add chain=prerouting in-interface=$lan src-address=$subnet dst-address-type=!local connection-state=new connection-mark=no-mark per-connection-classifier=both-addresses:3/2 action=mark-connection new-connection-mark=LAB-C passthrough=yes comment=LAB-BALANCE-GROUP-C disabled=yes
    /ip firewall mangle add chain=prerouting in-interface=$lan src-address=$subnet connection-mark=LAB-A action=mark-routing new-routing-mark=LAB-A passthrough=no comment=LAB-BALANCE-ROUTE-A disabled=yes
    /ip firewall mangle add chain=prerouting in-interface=$lan src-address=$subnet connection-mark=LAB-B action=mark-routing new-routing-mark=LAB-B passthrough=no comment=LAB-BALANCE-ROUTE-B disabled=yes
    /ip firewall mangle add chain=prerouting in-interface=$lan src-address=$subnet connection-mark=LAB-C action=mark-routing new-routing-mark=LAB-C passthrough=no comment=LAB-BALANCE-ROUTE-C disabled=yes
}
# Verificar primero todas las rutas; luego habilitar manualmente las reglas.
# Para desactivar solo el ejemplo: /ip firewall mangle disable [find where comment~"LAB-BALANCE-"]
# El chequeo de gateway detecta caidas del gateway, no necesariamente del ISP.
