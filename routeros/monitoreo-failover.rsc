# RouterOS 6.x - Supervisar acceso real a Internet por WAN.
# Complemento opcional de balanceo-tres-wan.rsc.
# Usar 3 destinos ICMP externos distintos que respondan regularmente.
# Los valores siguientes son direcciones de documentacion, NO sondas reales.
# Usar Safe Mode, comprobar rutas /32 y revisar comentarios de las rutas.
{
  :local gwA "198.51.100.1%WAN-A"
  :local gwB "203.0.113.1%WAN-B"
  :local gwC "192.0.2.1%WAN-C"
  :local probeA "198.51.100.20"
  :local probeB "203.0.113.20"
  :local probeC "192.0.2.20"
  :local configured false
  :if (!$configured) do={:error "Adaptar sondas y gateways antes de ejecutar"}
  :if ([:len [/ip route find where comment~"LAB-PROBE-"]]>0) do={:error "Ya existen rutas de sonda LAB"}
  :if ([:len [/tool netwatch find where comment~"LAB-WATCH-"]]>0) do={:error "Ya existen sondas LAB"}
  # Fijar cada sonda a su WAN. La blackhole evita que una sonda
  # acabe respondiendo por otro ISP si desaparece la ruta fijada.
  /ip route add dst-address=($probeA."/32") gateway=$gwA distance=1 scope=10 comment=LAB-PROBE-A
  /ip route add dst-address=($probeB."/32") gateway=$gwB distance=1 scope=10 comment=LAB-PROBE-B
  /ip route add dst-address=($probeC."/32") gateway=$gwC distance=1 scope=10 comment=LAB-PROBE-C
  /ip route add dst-address=($probeA."/32") type=blackhole distance=254 comment=LAB-PROBE-BLACKHOLE-A
  /ip route add dst-address=($probeB."/32") type=blackhole distance=254 comment=LAB-PROBE-BLACKHOLE-B
  /ip route add dst-address=($probeC."/32") type=blackhole distance=254 comment=LAB-PROBE-BLACKHOLE-C
  # Las sondas quedan deshabilitadas hasta verificar manualmente los destinos.
  # El sufijo de cada comentario identifica la WAN fisica. Incluye defaults
  # de tabla principal solo si se nombran LAB-DEFAULT-MAIN-A/B/C.
  /tool netwatch add host=$probeA interval=20s timeout=3s down-script="/ip route disable [find where comment~\"LAB-DEFAULT-.*-A\"]" up-script="/ip route enable [find where comment~\"LAB-DEFAULT-.*-A\"]" comment=LAB-WATCH-A disabled=yes
  /tool netwatch add host=$probeB interval=20s timeout=3s down-script="/ip route disable [find where comment~\"LAB-DEFAULT-.*-B\"]" up-script="/ip route enable [find where comment~\"LAB-DEFAULT-.*-B\"]" comment=LAB-WATCH-B disabled=yes
  /tool netwatch add host=$probeC interval=20s timeout=3s down-script="/ip route disable [find where comment~\"LAB-DEFAULT-.*-C\"]" up-script="/ip route enable [find where comment~\"LAB-DEFAULT-.*-C\"]" comment=LAB-WATCH-C disabled=yes
}
# Habilitar las sondas solo cuando todas las rutas LAB esten operativas.
# Simular una caida deshabilitando temporalmente SOLO una ruta de sonda
# (no la blackhole), verificar la ruta alternativa y restaurar inmediatamente.
# Un destino ICMP por WAN puede dar falsos positivos si el destino cae.
# Las sesiones NAT existentes pueden necesitar reconectarse tras el failover.
