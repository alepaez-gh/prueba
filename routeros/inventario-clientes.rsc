# RouterOS 6.x - Inventario DHCP + bridge, solo lectura.
# Una concesion bound no garantiza que el dispositivo este conectado ahora.
# La tabla del bridge se actualiza cuando hay trafico; "sin-trafico" no prueba ausencia.
:put "IP HOST PUERTO MAC"
:foreach l in=[/ip dhcp-server lease find where status=bound] do={
    :local m [/ip dhcp-server lease get $l mac-address]
    :local p "sin-trafico"
    :foreach h in=[/interface bridge host find where mac-address=$m] do={
        :set p [/interface bridge host get $h on-interface]
    }
    :put ([/ip dhcp-server lease get $l address]." ".[/ip dhcp-server lease get $l host-name]." ".$p." ".$m)
}
