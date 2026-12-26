# CtrlRueditas 1.0

Mantené **Control** y girá la rueda sobre la pantalla que querés cambiar. Hacia abajo avanzás un escritorio. Hacia arriba volvés. No hace falta hacer clic en el monitor antes de girar.

## Compilar y abrir

Se necesita macOS 26 y Xcode 26 con Swift 6. Desde la raíz del proyecto, ejecutá `make check`. El comando prueba el código, genera el icono y crea `.build/CtrlRueditas.app` para la arquitectura local. No instala ni abre la app. También podés ejecutar `make test` o `make app` por separado.

1. Cerrá cualquier otra copia. Antes de autorizarla, dejá la app en una ubicación estable. No reemplaces una instalación anterior sin conservar una copia.
2. Comprobá que Control + ← y Control + → funcionan. Para usar varios monitores, activá los espacios independientes de macOS y creá al menos dos escritorios en cada uno.
3. Abrí el paquete desde Finder. En Privacidad y seguridad, concedé Accesibilidad a la copia correcta. Si se cierra, volvé a abrirla. Cuando se solicite, autorizá a CtrlRueditas a controlar System Events en Automatización. Si la captura sigue fallando, revisá Monitorización de entrada y el zoom con Control + rueda.
4. Buscá **⇆** en la barra de menú. En Configuración podés cambiar el sentido, el umbral y el intervalo. Con el umbral inicial de 4 alcanza una unidad de rueda o 32 puntos de desplazamiento continuo. La espera de 90 ms entre giros en el mismo sentido se puede ajustar entre 40 y 240 ms. La inversión tiene prioridad.

**Abrir al iniciar sesión** es opcional y usa el servicio de macOS. Puede requerir aprobación en Ajustes. El icono de la barra permite pausar el cambio de escritorio sin cerrar la app.

## Privacidad y diagnóstico

El indicador y el registro arrancan apagados. Se activan por separado en **Diagnóstico**. El registro guarda hasta 5000 filas en memoria. Incluye tiempos relativos, identificador de pantalla, desplazamiento, umbral, sentido, envío y resultado. No registra texto escrito, clics ni coordenadas. Solo se escribe un CSV al elegir exportarlo. Al salir se pierde el registro en memoria.

El indicador al 100 % señala que terminó el envío del atajo. El resultado de una ráfaga describe el destino final observado. Si volvés al inicio, la app no puede confirmar cada paso. Si detecta que cambió una pantalla no solicitada, se pausa. No revierte cambios por su cuenta.

## Límites y desinstalación

El sistema decide a qué pantalla enviar el atajo. La lectura de escritorios usa funciones internas de WindowServer y puede cambiar entre versiones de macOS. Si no se obtiene la lista, el cambio se omite. La firma local puede requerir nuevas autorizaciones después de recompilar.

Para desinstalar, desactivá el inicio de sesión, cerrá CtrlRueditas, revocá los permisos de esa copia y movela a la Papelera. Las preferencias usan el dominio `org.ctrlrueditas.app`. Los CSV exportados permanecen donde los guardaste.
