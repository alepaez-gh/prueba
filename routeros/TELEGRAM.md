# Alertas de tráfico por Telegram — RouterOS 6.x

Este manual complementa [monitoreo-consumo.rsc](monitoreo-consumo.rsc). La medición y las alertas locales funcionan sin Telegram. Para recibir mensajes externos se necesita un bot propio, un chat autorizado y conectividad HTTPS.

## 1. Crear el bot

1. Abrir [@BotFather](https://t.me/BotFather) en Telegram y enviar `/newbot`.
2. Elegir un nombre y un nombre de usuario disponible terminado en `bot`.
3. Guardar el token que devuelve BotFather en un gestor de contraseñas. No copiarlo a GitHub, capturas, logs ni mensajes públicos.
4. Abrir el nuevo bot desde su nombre de usuario y enviarle `/start` desde el chat individual que recibirá las alertas. Un bot no inicia un chat privado por sí solo.

## 2. Obtener el chat ID

En una consola PowerShell **local** y de confianza, ejecutar este ejemplo. Introducir el token cuando se solicite; no queda escrito literalmente en el historial de comandos.

```powershell
$secure = Read-Host "Token del bot" -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try {
    $token = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
    $updates = Invoke-RestMethod -Uri ("https://api.telegram.org/bot{0}/getUpdates" -f $token)
    $updates.result | ForEach-Object { $_.message.chat.id } | Where-Object { $_ } | Select-Object -Unique
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    Remove-Variable token,secure,updates -ErrorAction SilentlyContinue
}
```

Si no aparece ningún identificador, enviar un mensaje nuevo al bot y repetir. Si el bot usa webhook, la obtención por getUpdates no funciona mientras el webhook esté activo.

## 3. Preparar el envío en RouterOS

- Verificar fecha/hora, DNS, salida HTTPS y certificados de confianza para el servidor de Telegram.
- Crear un script local llamado `LAB-TELEGRAM` (corresponde al ejemplo genérico; adaptar el prefijo si se personalizó el monitor).
- El script de alerta deja el texto en la variable global `LABAlertText`. El script de envío debe enviar ese texto al chat autorizado con la API HTTPS `sendMessage`.
- Usar `check-certificate=yes`; si falla la validación, corregir el almacén de confianza y el reloj. No desactivar la validación para esquivar errores.
- La credencial quedará visible para administradores con acceso al script y podría aparecer en exportaciones. Guardarla solo localmente y restringir acceso. No subir copias de ese script ni respaldos a un repositorio público.

Ejemplo **para adaptar localmente**, no importar con los valores ficticios:

```routeros
:global LABAlertText
:local token "TOKEN_LOCAL_NO_PUBLICAR"
:local chatId "CHAT_ID_LOCAL"
:if ($token="TOKEN_LOCAL_NO_PUBLICAR") do={:error "Configurar token local"}
:if ($chatId="CHAT_ID_LOCAL") do={:error "Configurar chat local"}
# El texto generado por el monitor consta de caracteres ASCII controlados:
# nombres de cola, IP/MAC y el umbral. No usar este JSON simple con texto arbitrario.
:local payload ("{\"chat_id\":\"".$chatId."\",\"text\":\"".$LABAlertText."\"}")
/tool fetch url=("https://api.telegram.org/bot".$token."/sendMessage") http-method=post http-header-field="Content-Type: application/json" http-data=$payload check-certificate=yes keep-result=no
```

Ajustar las políticas de script y scheduler a las requeridas por el fetch en la versión instalada; otorgar solo las necesarias. La sintaxis y TLS deben verificarse en la versión objetivo antes de producción.

## 4. Probar y operar

- Con el monitor temporalmente deshabilitado, inicializar manualmente LABAlertText con un mensaje de prueba no sensible y ejecutar LAB-TELEGRAM.
- Confirmar que el mensaje llega solo al chat indicado.
- Habilitar el monitor y revisar que los contadores se actualicen cada minuto. Cinco muestras consecutivas por encima del umbral generan una advertencia local y llaman al script de Telegram.
- Si el envío falla, el monitor deja advertencia en el log local. No se garantiza entrega offline ni reintentos.
- Evitar mandar datos de terceros a grupos públicos; las notificaciones externas contienen metadatos de red.

## Referencias oficiales

- [Telegram Bot Features — BotFather](https://core.telegram.org/bots/features)
- [Telegram Bot API](https://core.telegram.org/bots/api)
- [RouterOS — documentación](https://manual.mikrotik.com/)
