# Project Remote
Proyecto SwiftUI para iOS 16+. Sin servidor. Escanea anuncios Bonjour y Bluetooth LE; no identifica todos los aparatos encendidos. Control implementado únicamente para Roku mediante ECP en la red local, con confirmación de permiso e IP privada manual. Activa el control por aplicaciones móviles en tu Roku si corresponde. No modifica la seguridad del dispositivo. Los controles de energía, canal y volumen dependen del modelo. No incluye control Samsung/LG, IR, RF, Zigbee ni Matter. No captura ni reproduce señales. 

## Compilar
Sube el contenido (incluida .github) a un repositorio GitHub. En Actions ejecuta Build unsigned IPA. Descarga el artefacto. La IPA no está firmada y requiere firma válida para instalarse. En Mac: instala XcodeGen, ejecuta `xcodegen generate`, abre el proyecto y selecciona tu equipo de firma. Permite acceso a red local y Bluetooth al iniciar el escáner. 

No se ha compilado ni probado en hardware en este entorno. No se garantiza compatibilidad con todos los modelos Roku. Usa solo dispositivos propios o autorizados.
