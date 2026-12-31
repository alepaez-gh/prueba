# RouterOS 6.x - Registro DHCP en RAM, rotativo.
# No guarda contenido de comunicaciones; los eventos incluyen IP y MAC.
# Los registros se pierden al reiniciar. Para archivo permanente, configurar
# syslog local protegido y politica de retencion adecuada.
/system logging action
:if ([:len [find where name="CLIENTEVENTS"]]=0) do={
    add name=CLIENTEVENTS target=memory memory-lines=1500
}
/system logging
:if ([:len [find where action="CLIENTEVENTS"]]=0) do={
    add topics=dhcp,info action=CLIENTEVENTS prefix=CLIENT-EVENT
}
# Consultar: /log print where topics~"dhcp"
