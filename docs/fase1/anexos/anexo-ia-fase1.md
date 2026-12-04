# Anexo de necesidades de IA — Fase 1

Grupo 7: Berta Sipek y Alex Gutierrez · CiberNova Solutions · Actualizado a 03/12/2026

En este anexo contamos qué información genera nuestra infraestructura, qué tareas hacemos una y otra vez y qué ideas de automatización o de IA nos gustaría probar en la Fase 2.

## 1. Qué datos genera la infraestructura

- **Checkmk** vigila 16 equipos y guarda el historial de cuánto procesador, memoria y disco usa cada uno, cuánto tiempo espera al disco y cuánto tráfico de red entra y sale. Hoy avisa solo cuando una cifra pasa un límite fijo (por ejemplo, entre el 80 % y el 95 % de procesador), y también cuando un servicio o la hora de un equipo se desvía.
- **Los servidores Windows** guardan un registro de lo que pasa, con los problemas de los controladores de dominio y los accesos a las carpetas que auditamos.
- **El DHCP** apunta qué equipo tiene cada dirección y si los dos servidores están sincronizados.
- **Proxmox** sabe en qué estado está cada máquina virtual, los discos y las copias.
- **Los servidores de ficheros** registran cuánto espacio se usa en las carpetas y quién entra en ellas.
- **Las copias de seguridad** dejan constancia de si la copia de FILES01 se ha hecho bien.
- **Los cortafuegos** guardan el tráfico que pasa entre las redes y lo que bloquean.

## 2. Tareas repetitivas

1. Encender y apagar los servidores en orden y comprobar que todo vuelve a funcionar.
2. Revisar los avisos de Checkmk y distinguir los que importan de los que ya conocemos.
3. Mirar a mano si la carga o el tráfico de un servidor es normal para esa hora, algo que ningún límite fijo nos dice.
4. Dar de alta a los usuarios desde el fichero CSV y estar pendientes de cuándo caducan las cuentas de los becarios y la de auditoría externa.
5. Comprobar que las copias de seguridad se hacen y probar que se pueden recuperar.
6. Repetir las 15 pruebas de permisos cada vez que se cambia algo.
7. Contestar siempre las mismas preguntas de operación (cómo se arranca, qué hacer si algo falla) buscando en la documentación.
8. Mantener la documentación al día.

## 3. Ideas para la Fase 2

- **Detectar comportamientos raros.** Un modelo que aprenda lo normal de cada servidor (procesador, memoria, disco, espera de disco, tráfico de red, hora y día de la semana) y marque los momentos que se salen de ello, aunque no pasen ningún límite. Por ejemplo, mucho tráfico de salida de madrugada con el procesador tranquilo, que podría ser una fuga de datos, o un controlador de dominio trabajando a media carga cuando suele estar parado. Es la idea en la que ya trabajamos: tenemos una prueba de concepto con datos de demostración y falta probarla con datos reales.
- **Avisos que lleguen a Checkmk.** Que lo que detecte el modelo aparezca como un aviso más en Checkmk, diciendo qué cifra se ha desviado más, para no tener que mirar otro sitio.
- **Menos ruido.** Que un sistema lea los avisos y los registros (de los controladores de dominio y de los cortafuegos) y nos deje solo lo que hay que atender.
- **Un asistente que conozca la documentación.** Poder preguntarle cosas como «¿cómo se arranca todo?» o «¿qué hago si cae un controlador de dominio?» y que conteste con lo que ya tenemos escrito.
- **Ver el espacio venir.** Prever cuándo se llenarán los discos, las carpetas o el sitio donde se guardan las copias.

Son ideas para elegir: en la Fase 2 decidiremos cuáles hacemos y cómo medimos si funcionan.

## 4. Qué necesitaríamos y qué hay que cuidar

- Una máquina virtual pequeña para la IA, en la misma red de servidores y sin salida a Internet.
- Un usuario de solo lectura en Checkmk, con su contraseña guardada en Ansible Vault, para sacar las métricas.
- La IA solo avisa: nunca apaga ni bloquea nada por su cuenta. Siempre decide una persona del grupo de administradores de sistemas.
- Todavía hay poco historial: Checkmk lleva poco tiempo y los servidores solo se encienden en horas de clase, así que casi todos los datos son de martes y jueves.
- Es un laboratorio sin usuarios reales, así que lo «normal» todavía no es lo de una empresa de verdad.
- Un arranque, una copia de seguridad o una ejecución de Ansible pueden parecer raros sin serlo: por eso el modelo tiene en cuenta la hora, el día y las tareas programadas o lanzadas a mano.
- Las métricas son datos técnicos, sin datos personales. Si se usan registros de inicio de sesión aparecerán nombres de usuario y habrá que protegerlos.
