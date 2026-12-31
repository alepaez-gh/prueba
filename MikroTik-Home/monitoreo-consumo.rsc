# RouterOS 6.x - Monitor generico de consumo por clientes DHCP.
# Antes de importar: revisar Simple Queues existentes, fasttrack, recursos y capacidad.
# No usar si otro sistema controla las mismas IP. Hacer backup y Safe Mode.
# El ejemplo crea colas con techo de 1 Gbps por direccion para activar contadores.
# Adaptar dicho techo a la capacidad fisica, no es el umbral de alerta.
# El umbral es 750000000 bytes combinados/min = 100 Mbps, por 5 muestras consecutivas.
# No contiene token de Telegram ni datos de clientes.
# Los contadores residen en RAM y pueden reiniciarse; no equivalen a una auditoria persistente.
# No mide trafico que nunca atraviesa el router.
# Las colas sin concesion activa quedan deshabilitadas. Revisar capacidad si hay muchos clientes.
:if ([:len [/system script find where name~"LAB-TRAFFIC-"]]>0) do={:error "Scripts LAB existentes: revisar antes de importar"}
/system script add name=LAB-TRAFFIC-SYNC policy=read,write,test source={:foreach q in=[/queue simple find where comment~"LAB-TRAFFIC-"] do={:local c [/queue simple get $q comment]; :local m [:pick $c 12 [:len $c]]; :if ([:len [/ip dhcp-server lease find where mac-address=$m and status=bound]]=0) do={:if (![/queue simple get $q disabled]) do={/queue simple disable $q}}}; :foreach l in=[/ip dhcp-server lease find where status=bound] do={:local m [/ip dhcp-server lease get $l mac-address]; :local a [/ip dhcp-server lease get $l address]; :local c ("LAB-TRAFFIC-".$m); :local q [/queue simple find where comment=$c]; :if ([:len $q]=0) do={/queue simple add name=("LAB-CLIENT-".$m) target=($a."/32") max-limit=1G/1G comment=$c} else={:if ([:tostr [/queue simple get $q target]]!=($a."/32")) do={/queue simple set $q target=($a."/32")}; :if ([/queue simple get $q disabled]) do={/queue simple enable $q}}}}
/system script add name=LAB-TRAFFIC-ALERT policy=read,write,test source={:global LABprev; :global LABhits; :global LABAlertText; :if ([:typeof $LABprev]!="array") do={:set LABprev [:toarray ""]}; :if ([:typeof $LABhits]!="array") do={:set LABhits [:toarray ""]}; :foreach q in=[/queue simple find where comment~"LAB-TRAFFIC-"] do={:local k [/queue simple get $q name]; :local b [/queue simple get $q bytes]; :local s [:find $b "/"]; :local t ([:tonum [:pick $b 0 $s]]+[:tonum [:pick $b ($s+1) [:len $b]]]); :local p ($LABprev->$k); :local n ($LABhits->$k); :if ([:typeof $n]!="num") do={:set n 0}; :if (([:typeof $p]="num") and (![/queue simple get $q disabled]) and ($t>=$p) and (($t-$p)>750000000)) do={:set n ($n+1)} else={:set n 0}; :set ($LABprev->$k) $t; :set ($LABhits->$k) $n; :if ($n=5) do={:set LABAlertText ("LAB-HIGH-TRAFFIC ".$k." ".[/queue simple get $q target]." >100Mbps 5min"); :log warning $LABAlertText; :if ([:len [/system script find where name="LAB-TELEGRAM"]]>0) do={:do {/system script run LAB-TELEGRAM} on-error={:log warning "LAB-TELEGRAM failed"}}}}}
/system scheduler add name=LAB-TRAFFIC-MONITOR interval=1m start-time=startup on-event="/system script run LAB-TRAFFIC-SYNC; /system script run LAB-TRAFFIC-ALERT" policy=read,write,test disabled=yes
# Ejecutar primero /system script run LAB-TRAFFIC-SYNC y verificar colas.
# Probar navegacion y contadores con /queue simple print stats where comment~"LAB-TRAFFIC-".
# Ejecutar LAB-TRAFFIC-ALERT una vez para inicializar muestras.
# Si todo funciona, habilitar la tarea LAB-TRAFFIC-MONITOR.
# No ejecutar manualmente ALERT mientras la tarea este activa (distorsiona intervalos).
# Las alertas aparecen en Log con prefijo LAB-HIGH-TRAFFIC, una por episodio sostenido.
# Opcional: implementar localmente LAB-TELEGRAM, con variables/credenciales protegidas.
# Recibe el texto mediante la global LABAlertText, no subir credenciales a GitHub.
