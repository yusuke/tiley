# Registro de cambios

## [Unreleased]

## [5.3.4] - 2026-12-19

### Corregido

- Al hacer clic en el icono de la barra de menús, la ventana de Tiley podía abrirse junto al Dock en lugar de debajo del icono.

## [5.3.3] - 2026-12-19

### Añadido

- Interruptor «Permitir áreas superpuestas» en Ajustes → Cuadrícula, debajo de Espacio. Si está activado, las áreas que se arrastran en la cuadrícula al editar un diseño pueden superponerse a las ya existentes. Está desactivado de forma predeterminada. Desactivarlo después no modifica los diseños ya guardados con áreas superpuestas.

## [5.3.2] - 2026-09-15

### Corregido

- Los atajos globales de disposición podían mover la última ventana que Tiley había colocado en lugar de la ventana activa. Desde la versión 5.3.0, la búsqueda de la ventana de destino reutilizaba la lista de ventanas de la última vez que se abrió la ventana de Tiley, y esa lista deja de actualizarse al cerrarla. Ahora los atajos globales comprueban la lista de ventanas actual.

## [5.3.1] - 2026-09-12

### Corregido

- El atajo global «Mostrar Tiley» no se podía borrar ni cambiar de forma fiable. Al borrarlo se registraba el valor interno «sin atajo» (cuyo código de tecla coincide con el de `A`) como una `A` sin modificadores, por lo que escribir normalmente abría Tiley. Además, salir de la ventana de ajustes por cualquier vía distinta del botón Atrás —hacer clic en el icono de la barra de menús, cambiar a otra app, cerrar la ventana o pulsar «Salir de Tiley»— descartaba en silencio todos los cambios no guardados, de modo que el atajo anterior seguía activo y en UserDefaults. Ahora un atajo borrado no se registra, y los cambios se guardan por cualquier vía de salida de los ajustes.

## [5.3.0] - 2026-09-11

### Corregido

- Al iniciar Tiley como elemento de inicio de sesión con «Mostrar icono en el Dock» desactivado, el icono podía seguir registrándose en el Dock. El paquete de la app ahora se declara como aplicación de barra de menús (`LSUIElement`), de modo que el proceso arranca sin mosaico en el Dock y solo se promueve a app normal cuando el icono del Dock está activado. Antes arrancaba como app normal y cambiaba a la política accesoria un instante después, lo que era demasiado tarde durante el inicio de sesión mientras el Dock aún registraba apps. El mosaico del Dock también se elimina ahora cuando la app sigue ejecutándose fuera de la carpeta Aplicaciones tras rechazar el aviso de traslado.
- Al editar un preajuste de distribución que ya tenía ranuras con apps asignadas, el número mostrado dentro del rectángulo que se arrastraba (y su color) era uno más de lo debido: se contaban las ranuras asignadas aunque estas muestran un icono en lugar de un número. Las vistas previas de arrastre y de hover ahora usan la misma numeración que los rectángulos confirmados.
- Tiley realizaba un barrido completo de Accesibilidad sobre todas las ventanas abiertas (más una consulta de la lista de ventanas al WindowServer) en cada cambio de foco o de ventana en cualquier aplicación, incluso cuando la función de agrupación de ventanas no se estaba usando en absoluto. La actualización de los badges ahora retorna de inmediato cuando no hay grupos vinculados ni candidatos de grupo pendientes, y los eventos de cambio de foco se agrupan de modo que un único cambio de ventana (que dispara tanto la notificación de Accesibilidad de ventana enfocada como la de ventana principal) provoca como máximo una actualización en lugar de dos. Esto elimina la carga constante de CPU/IPC al cambiar de aplicación con normalidad.
- La superposición de Tiley releía desde el disco los metadatos del fondo de pantalla y la configuración del Dock en cada pasada de renderizado de SwiftUI: la plist del Store de fondos se reanalizaba hasta cuatro veces por pasada (y el archivo del fondo se reabría para leer sus dimensiones en píxeles), y cuando un borde del Dock era visible también se recargaban la plist del Dock y todos los iconos de sus aplicaciones — E/S de disco síncrona en el hilo principal a la frecuencia del movimiento del ratón. La información del fondo de pantalla ahora se guarda en caché por pantalla y se invalida cuando cambia el fondo o la configuración de pantallas, y el contenido del Dock se lee una sola vez cada vez que se abre la ventana.
- Arrastrar una selección por la cuadrícula reconstruía la superposición de vista previa de pantalla en cada evento del ratón: cada movimiento recreaba por completo la hosting view de SwiftUI de la superposición aunque las celdas resaltadas no hubieran cambiado. Ahora la vista previa solo se actualiza cuando la selección se mueve realmente a otra celda, y la superposición reutiliza una única hosting view en lugar de reconstruirla — eliminando el pico de CPU al arrastrar (la misma reutilización se aplica a las vistas previas de presets, de cambio de tamaño y de la cuadrícula de ajustes).
- Mover o redimensionar un grupo de ventanas vinculado sondeaba a 120 Hz con llamadas síncronas de Accesibilidad, incluyendo hasta tres idas y vueltas de verificación y corrección por ventana seguidora en cada tick al redimensionar, y buscaba ventanas con recorridos lineales cientos de veces por segundo. El sondeo ahora funciona a 60 Hz con una sola pasada de verificación por tick (la corrección al soltar sigue fijando las posiciones finales), las búsquedas de ventanas usan un índice O(1), y las apps seguidoras reciben un tiempo de espera corto de mensajería de Accesibilidad durante el arrastre, de modo que una app ocupada ya no puede bloquear a Tiley a mitad del arrastre.
- Con grupos vinculados o insignias de agrupación activos, las operaciones de grupo releían las posiciones de las ventanas con mucha más frecuencia de la necesaria: formar, disolver o revalidar un grupo barría la posición de todas las ventanas abiertas mediante lecturas síncronas de Accesibilidad varias veces por evento (un solo clic en una ventana emparejada podía desencadenar de seis a ocho barridos completos), y las actualizaciones de insignias barrían todas las ventanas en cada cambio de foco. Todas estas rutas ahora leen solo las ventanas realmente implicadas (miembros del grupo y candidatas a insignia), por lo que el tráfico de Accesibilidad por evento ya no crece con el número total de ventanas abiertas.
- Aplicar un diseño ya no bloquea la aplicación. La secuencia de movimiento de ventanas (que espera deliberadamente entre pasos de Accesibilidad para vencer a las apps que revierten posiciones) se ejecutaba en serie en el hilo principal: un preset de cuatro ventanas bloqueaba Tiley 200 ms o más, además de unos 100 ms por app para la secuencia de traer al frente. Los movimientos ahora se ejecutan en hilos en segundo plano con las ventanas independientes movidas en paralelo, las esperas de la secuencia de traer al frente ya no bloquean el hilo principal, y las aplicaciones repetidas rápidas se encolan conservando su orden. La temporización de los pasos de Accesibilidad por ventana no cambia.
- La consulta ventana→Space emitía una petición al WindowServer por ventana en cada actualización de la lista de ventanas (es decir, tras cada cambio de app). Las asignaciones de Space ahora tienen una caché de corta vida (máximo cinco segundos, descartada al cambiar de Space), y el monitor de grupos divididos entre Spaces — que omite la caché a propósito — comprueba cada dos segundos en lugar de cada segundo.
- Las filas de la barra lateral resolvían sus parejas de enlace de grupo con recorridos lineales y consultas de bundle por fila en cada pasada de renderizado, y un error de caché hacía que la consulta del nombre de la app usada por el campo de búsqueda releyera el Info.plist del disco en cada uso para la mayoría de las apps (el resultado negativo nunca se guardaba). La resolución de parejas ahora termina de inmediato para ventanas sin enlaces y usa consultas indexadas, y ambas cachés de nombres guardan también los resultados negativos.
- La primera pulsación de cambio de ventana tras abrir la superposición, y la resolución del objetivo en varios recorridos, seguían ejecutando una enumeración de Accesibilidad completa y síncrona de todas las ventanas abiertas en el hilo principal — una pausa de más de 100 ms con muchas ventanas. Ambos reutilizan ahora la lista ya alineada con el orden real de ventanas al abrir, recurriendo a una captura síncrona solo cuando no existe lista alguna (primer arranque); la actualización autoritativa en segundo plano lo concilia instantes después.
- En configuraciones con varias pantallas, cada pantalla que no aloja el icono de estado de la barra de menús volvía a muestrear su fondo de pantalla en cada pasada de renderizado para elegir el color del texto de la barra de menús en miniatura — rasterizando la imagen y calculando un histograma de unos 50.000 píxeles por pasada. El color muestreado ahora se guarda en caché por pantalla y solo se recalcula cuando cambia el fondo o la configuración de pantallas.
- Con enlaces satélite registrados, cada evento de movimiento o cambio de tamaño de cualquier ventana consultaba Launch Services una vez por cada bundle de app registrado antes de comprobar siquiera si la ventana movida formaba parte de un par — repetido muchas veces por segundo durante cualquier arrastre de ventana. La comprobación de relevancia ahora se ejecuta primero con comparaciones de ID baratas, y la consulta del bundle solo ocurre en eventos que realmente involucran un par enlazado.
- Los botones desplegables de la barra de acciones (mover a pantalla / redimensionar) forzaban un redibujado completo de AppKit en cada pasada de actualización de SwiftUI — a frecuencia de hover o pulsación — y cada redibujado volvía a teñir sus imágenes de SF Symbol copiando y re-renderizando los mapas de bits. Ahora los botones solo se redibujan cuando cambia una entrada que el dibujo realmente usa, y las imágenes de símbolos teñidas se guardan en caché por símbolo, tamaño, tinte y apariencia (los cambios de tema siguen renderizando colores frescos).
- Los paneles de insignias de agrupación se volvían a renderizar por completo en cada actualización de insignias — cada actualización reconstruía el árbol de vistas SwiftUI de cada insignia y reestablecía la posición de su panel aunque nada hubiera cambiado. Las insignias ahora se comparan con su estado anterior y omiten el renderizado cuando la posición, el estado y los indicadores de hover no han cambiado.
- Las acciones de ventana en bloque (mover todas las ventanas de una app o de una pantalla entera a otro monitor, cerrar varias ventanas, ocultar apps) programaban una actualización completa de la lista de ventanas por cada ventana afectada. Ahora se agrupan en una única actualización diferida, de modo que el coste posterior a la acción se mantiene constante sin importar cuántas ventanas estuvieran implicadas.
- Cada arranque desde la carpeta Aplicaciones lanzaba de forma síncrona `hdiutil info` (que puede tardar cientos de milisegundos) en el hilo principal para comprobar si una imagen de disco de Tiley seguía montada — y, al encontrarla, ejecutaba un segundo `hdiutil` solo para resolver una ruta que la primera consulta ya había devuelto. La detección ahora se ejecuta en segundo plano y solo vuelve al hilo principal cuando realmente se encuentra una imagen montada; la segunda consulta redundante desapareció, y la limpieza de expulsar/enviar a la papelera tras el relanzamiento tampoco bloquea ya el arranque.
- La ventana de ajustes volvía a resolver las huellas de identidad de las pantallas conectadas y reconstruía el conjunto de presets por defecto en cada pasada de renderizado — cada tick al arrastrar los deslizadores de la cuadrícula. Ambos están ahora memoizados y solo se recalculan cuando la configuración de pantallas o el tamaño de la cuadrícula cambia realmente.
- Editar un preset (renombrar, asignar apps, editar rectángulos) daba de baja y volvía a registrar todos los atajos globales de presets en cada cambio, y reordenarlos también. Ahora los atajos solo se vuelven a registrar cuando una edición toca realmente los atajos de un preset; reordenar y crear presets nuevos lo omiten por completo.
- Con el registro de depuración activado, cada línea abría, añadía y cerraba el archivo de registro — volviendo las rutas de alta frecuencia dependientes de E/S justo mientras se medían. El identificador del archivo ahora se abre una vez y se reutiliza.
- El botón de redimensionar de la barra lateral leía la posición de la ventana mediante una llamada síncrona de Accesibilidad a la app de destino —y consultaba su icono— en cada pase de renderizado de SwiftUI (cada hover, pulsación o hover sobre un preset, una vez por pantalla). Una app de destino ocupada podía bloquear la superposición en cada pase. Ahora la posición se lee una sola vez al abrir realmente el menú de redimensionar, el icono proviene de la caché por ventana y la lista de presets de tamaño que caben en la pantalla se guarda en caché por tamaño de pantalla.
- Cada inicio de arrastre en la cuadrícula —y cada salida y regreso del puntero— destruía la ventana de previsualización de disposición a pantalla completa y creaba otra nueva (un NSWindow nuevo con su vista anfitriona y un almacén de respaldo del tamaño de la pantalla); además, al arrastrar fuera de la cuadrícula, cada evento del ratón reescribía el estado del preset seleccionado y volvía a renderizar la superposición en todas las pantallas a la frecuencia de los eventos del ratón. La ventana de previsualización ahora se mantiene viva mientras la interfaz de Tiley está abierta y solo se libera al cerrar la superposición o al cambiar la configuración de pantallas; el arrastre fuera de la cuadrícula notifica la transición una sola vez y se omiten las escrituras de selección de preset sin cambios.
- La capa de modelo consultaba los iconos de app y los identificadores de bundle a través de Launch Services en cada pase de renderizado de SwiftUI y en cada cambio de celda (previsualización de ventanas del mini escritorio, previsualización de disposición en vivo y hover sobre presets, que recorría dos veces todas las ventanas abiertas), y como cada consulta devolvía un objeto de icono nuevo, las vistas de previsualización nunca podían reconocerse como sin cambios. Estas consultas pasan ahora por una caché por proceso (descartada al terminar el proceso), de modo que entradas idénticas producen valores idénticos y las vistas omiten el re-renderizado; la ventana de previsualización tampoco vuelve a solicitar traerse al frente en cada cambio de celda.
- Tiley observa todas las ventanas para detectar movimientos y cambios de tamaño y así ofrecer las insignias de «formar grupo», y en cada evento leía de vuelta la posición y el tamaño de la ventana con dos llamadas síncronas de Accesibilidad a la app… para luego descartar el resultado. Arrastrar cualquier ventana en cualquier app costaba por tanto dos viajes de ida y vuelta por evento a la app arrastrada. Esa lectura ha desaparecido; las notificaciones de cambio de ventana con foco y de ventana principal (ambas se disparan con un solo clic) ahora ejecutan el enlace de elevación una vez en lugar de dos, y las notificaciones a nivel de app se registran una vez por app en lugar de una vez por ventana.
- Cada cambio de aplicación (Cmd-Tab o clic en otra app) ejecutaba una consulta de la lista de ventanas al WindowServer más una reordenación completa de la lista de ventanas en caché de Tiley cuyo resultado nunca se mostraba (la superposición vuelve a alinear la caché al abrirse), y 200 ms después lanzaba una consulta síncrona de Accesibilidad a la app recién activada aunque no existiera ningún grupo de ventanas, de modo que una app sin respuesta podía bloquear Tiley durante los seis segundos del tiempo de espera predeterminado. Se eliminó la realineación redundante, la comprobación de grupos se hace ahora antes de cualquier llamada de Accesibilidad, el indicador de permiso de accesibilidad solo se escribe cuando cambia realmente, y Tiley establece ahora un tiempo de espera de Accesibilidad de un segundo para todo el proceso, de modo que una app colgada ya no puede bloquearlo durante segundos.
- Al soltar una ventana tras moverla o redimensionarla —en cualquier app—, Tiley releía la posición y el tamaño de todas las ventanas abiertas mediante llamadas síncronas de Accesibilidad (dos por ventana, en el hilo principal) para comprobar si la ventana movida ahora toca otra. Con 30–40 ventanas eran 60–80 viajes de ida y vuelta por arrastre, y la misma pasada podía ejecutarse dos veces por gesto. La detección ahora lee solo las ventanas movidas más las ventanas en pantalla cuyos límites actuales están cerca de ellas (obtenidas con una única consulta de la lista de ventanas), y el temporizador de asentamiento se rearma en lugar de recrearse en cada evento de movimiento.
- Tras aplicar una disposición, las ventanas que Tiley acababa de colocar a veces se trataban como si el usuario las hubiera arrastrado a mano: las notificaciones de movimiento de Accesibilidad que las apps envían con retraso llegaban después de que terminara la supresión de los movimientos propios de Tiley, lo que ejecutaba la comprobación de adyacencia de movimiento manual sobre todas las ventanas en pantalla y mostraba distintivos de «formar grupo» entre una ventana colocada y otra no relacionada situada detrás cuyo borde coincidía por casualidad, de modo que un borde recién agrupado podía mostrar un distintivo de enlace adicional. Tiley ahora registra los marcos de las ventanas que coloca para reconocer esas notificaciones tardías como ecos de sus propios movimientos.
- Varias pequeñas tareas por pase de renderizado de la ventana superpuesta se repetían en cada hover, pulsación o arrastre, una vez por pantalla: el nombre de cada pantalla se volvía a consultar al controlador de pantalla para las cabeceras de la barra lateral, los metadatos del fondo de pantalla y la pantalla previsualizada se resolvían de tres a cuatro veces, el preset en edición y el preset bajo el cursor se buscaban hasta nueve veces cada uno para alimentar la cuadrícula, cada miniatura de preset volvía a recorrer todos sus rectángulos por cada celda y, en cuanto existía algún grupo de ventanas o par satélite, cada fila de la barra lateral reconstruía sus propias tablas de búsqueda para los distintivos de enlace. Ahora los nombres de pantalla se guardan en caché, las entradas de pantalla, fondo y preset se resuelven una vez por pase, la barra lateral construye sus tablas de enlace una sola vez y las comparte entre filas, y las miniaturas de preset comparan sus entradas y omiten el redibujado cuando nada ha cambiado.
- La superposición podía permanecer en pantalla tras hacer clic en la ventana de otra app. En macOS 14 y posteriores, el sistema puede negarse a convertir Tiley en la app activa cuando el atajo se pulsa justo después de interactuar con otra app (por ejemplo, inmediatamente después de hacer clic en otra ventana para cerrar la superposición anterior); la superposición quedaba visible sin que Tiley estuviera activo, así que hacer clic en otro lugar nunca producía la desactivación que la oculta. Ahora Tiley verifica la activación poco después de mostrar la superposición y la reintenta, y —si sigue siendo rechazada— un clic fuera de las ventanas de Tiley oculta la superposición directamente.
- Cada captura de la lista de ventanas (ejecutada en segundo plano tras cada cambio de app y en cada apertura de la superposición) realizaba tres o cuatro viajes de ida y vuelta de Accesibilidad separados por ventana —subrol, posición, tamaño y después el título— y, por cada ventana, volvía a obtener la lista de apps en ejecución, creaba un nuevo elemento de aplicación de Accesibilidad y volvía a enumerar las pantallas. También copiaba dos veces la lista de ventanas en pantalla solo para comprobar Show Desktop / Mission Control. Ahora los atributos de cada ventana se obtienen en un solo viaje, la lista de apps, los elementos de aplicación y la lista de pantallas se recopilan una vez por captura, y las dos comprobaciones comparten una única copia de la lista de ventanas.
- Las operaciones de grupos de ventanas repetían el mismo trabajo varias veces por acción del usuario: disolver un grupo desencadenaba una revalidación completa de todos los demás grupos (releyendo el marco de cada miembro mediante Accesibilidad) más una actualización de distintivos, y volver a enlazar satélites o una división de Space disolvía dos o más grupos seguidos, de modo que un solo clic en una ventana emparejada podía ejecutar cuatro o cinco actualizaciones de distintivos y siete u ocho consultas de la lista de ventanas; enlazar, desenlazar, la expiración de candidatos y las ventanas destruidas ejecutaban cada uno su propia actualización inmediata; aplicar una disposición desenlazaba las adyacencias de borde de pantalla una por una con una actualización completa cada vez; y un solo clic llegaba hasta tres veces al gestor de elevación de grupos. Ahora las disoluciones múltiples revalidan una vez al final, las actualizaciones finales se agrupan en el siguiente ciclo del bucle de ejecución, la revalidación pasa a la actualización los marcos que ya leyó, el desenlace previo a la disposición divide el grupo una sola vez sin actualización intermedia, y los envíos de elevación repetidos para la misma ventana en 100 ms se descartan.
- Un único contador de versión gobernaba todas las vistas de la superposición que dependen de la lista de ventanas, y se incrementaba tanto por cambios de selección como de lista: una sola apertura de la superposición lo avanzaba cuatro o cinco veces, cada clic en la barra lateral dos veces, y cada incremento además borraba la caché por app de la barra lateral (icono, ID de bundle, nombre original), de modo que el siguiente renderizado volvía a resolver la app de cada fila mediante Launch Services y a leer su Info.plist. La actualización en segundo plano que llega tras abrir también volvía a publicar la lista aunque fuera idéntica a la ya mostrada. Ahora los cambios de selección avanzan un contador separado que solo observan las vistas dependientes de la selección, la caché por app se invalida solo cuando el conjunto de apps cambia realmente, y una actualización que produce la misma lista ya no la vuelve a publicar.
- Varias acciones de grupo seguían bloqueando el hilo principal con la secuencia síncrona de movimiento de ventanas (que espera deliberadamente entre pasos de Accesibilidad): rellenar un grupo hasta el borde de la pantalla esperaba al menos 50 ms por miembro, intercambiar dos ventanas e igualar sus extensiones igualmente, y cada cambio de satélite restauraba la posición del ancla —más hasta cuatro comprobaciones de deriva— del mismo modo, por lo que un clic en un distintivo o un cambio de satélite podía congelar Tiley durante 100–250 ms (hasta un segundo si una app rechaza el marco). Confirmar una sola ventana con Intro también bombeaba el bucle de ejecución durante 50 ms, y confirmar sobre una app oculta mantenía la superposición en pantalla durante su espera de 150 ms para mostrarla. Ahora estos movimientos se ejecutan en hilos en segundo plano con el estado del grupo actualizado cuando aterrizan (y la supresión de la vinculación de grupo mantenida hasta entonces en lugar de 0,1 s fijos), la confirmación de una sola ventana suspende en lugar de bombear, y las ventanas de Tiley salen de la pantalla antes de la espera de mostrar.
- Tras igualar las alturas (o anchuras) de dos ventanas enlazadas, arrastrar una de ellas podía dejar el par desalineado cuando la app informaba del arrastre como un movimiento y un cambio de tamaño simultáneos (como hace macOS al deshacer el mosaico de una ventana que llenaba la pantalla): se pide a la compañera que siga la traslación perpendicular, pero algunas apps la ignoran, y el ajuste al soltar que debería realinear los bordes compartidos decidía si estaban «compartidos» a partir de cachés que la resolución previa de huecos/solapamientos acababa de sobrescribir con el marco real de la compañera, por lo que concluía que no lo estaban y dejaba el desajuste. Ahora los bordes compartidos se registran al iniciar el arrastre y el ajuste al soltar usa ese registro.
- Pasar el puntero sobre una fila de la barra lateral de ventanas de la superposición volvía a evaluar todo el cuerpo de la superposición en esa pantalla —la composición de pantalla, la cuadrícula con sus ventanas en miniatura, cada fila de preset y la barra de pistas— porque el estado de hover de las filas vivía en la vista de nivel superior. La lista de filas de la barra lateral es ahora su propia vista y posee ese estado de hover, de modo que mover el puntero por la lista solo vuelve a renderizar las filas.
- Dos costes más por renderizado en la superposición: mover el puntero por la cuadrícula volvía a comparar todas las celdas base (hasta 144, cada una recorriendo las selecciones) porque la celda bajo el cursor era una entrada de toda la cuadrícula de celdas, y cada reevaluación del cuerpo de la superposición —un hover sobre un preset, un cambio de selección, una pulsación— reconstruía desde cero la lista de filas de la barra lateral y sus tablas de búsqueda de enlaces aunque sus entradas no hubieran cambiado. Las celdas base son ahora una vista separada comparada por valor con el relleno de hover dibujado como una única superposición, y las filas de la barra lateral y las tablas de búsqueda se memorizan según la lista de ventanas, el texto de búsqueda, los Spaces, la configuración de pantallas y el estado de los grupos.
- La ruta del atajo arrastraba varios pequeños costes en cada pulsación o cierre: las compilaciones de lanzamiento preguntaban a Launch Services en cada pulsación si había una compilación de depuración en ejecución (el indicador ya lo mantienen los observadores de inicio/terminación), el gestor pasaba por una tarea antes de abrir la superposición, cada cierre desmontaba y volvía a registrar el atajo principal sin cambios y reconstruía el resolutor de huellas de pantallas (que lee el fabricante/modelo/serie de cada pantalla), y el paso posterior a la apertura copiaba la lista de ventanas en pantalla en el hilo principal para detectar Show Desktop / Mission Control y luego leía la posición de la ventana objetivo mediante una llamada síncrona de Accesibilidad que la actualización autoritativa hacía redundante. Ahora la pulsación abre la superposición directamente, el atajo principal permanece registrado entre cierres, el resolutor se memoriza según la configuración de pantallas, la comprobación de Exposé se ejecuta fuera del hilo principal y la lectura de Accesibilidad redundante ha desaparecido.
- Recorrer la ventana objetivo (Tab, teclas de flecha o un clic en la barra lateral) creaba una nueva ventana de vista previa a pantalla completa en cada paso aunque el objetivo siguiera en la misma pantalla, forzaba dos confirmaciones síncronas de Core Animation por paso y leía la posición de cada ventana que la tapaba dos veces mediante Accesibilidad. Ahora la ventana de vista previa se reutiliza cuando la pantalla coincide, la animación de desplazamiento simplemente empieza un fotograma más tarde en lugar de forzar una confirmación, y cada ventana que tapa se lee una sola vez.
- El primer fotograma de la superposición tras un cambio de fondo de pantalla, un cambio claro/oscuro (fondos dinámicos), un cambio de pantalla o el arranque decodificaba la miniatura del fondo de cada pantalla —30–150 ms por pantalla con un HEIC grande— y leía los metadatos del Store de fondos en el hilo principal dentro de ese mismo fotograma. Ahora ambas cosas se preparan en segundo plano en cuanto cambia el fondo o la configuración de pantallas (y al arrancar), de modo que el primer fotograma de la superposición las encuentra listas.
- Un fondo de pantalla elegido en Ajustes del Sistema no aparecía en las pantallas en miniatura de la superposición hasta cerrar el panel de Fondo de pantalla. macOS envía la notificación de cambio de imagen de escritorio antes de que Ajustes del Sistema haya escrito la nueva elección en el Store de fondos, así que Tiley leía —y almacenaba en caché— el fondo anterior; y con una imagen personalizada dejaba que la miniatura (obsoleta) del Store anulara la ruta real de la imagen. Ahora Tiley prefiere la ruta real para imágenes personalizadas, vigila el archivo del Store de fondos y vuelve a resolver cuando cambia, y vuelve a comprobar dos segundos después de cada notificación.
- Nueve indicadores de estado de la superposición —entre ellos el de permiso de accesibilidad, los de superposición visible y edición de ajustes, el preset seleccionado, la posición de la flecha de burbuja, el indicador de carga, el texto de búsqueda y los títulos de menú de la app objetivo— se reescribían con valores sin cambios en rutas frecuentes (cada cambio de app, cada apertura de la superposición, cada actualización de la lista de ventanas, la configuración de ventanas de cada pantalla), y cada escritura obligaba a todas las vistas que leían el indicador a reevaluarse en todas las pantallas. Ahora solo publican un cambio cuando el valor realmente difiere.
- Leer la posición y el tamaño de una ventana —la lectura de Accesibilidad más frecuente de Tiley (cada 16 ms al arrastrar un grupo enlazado, cada corrección al soltar, cada desplazamiento)— costaba dos viajes de ida y vuelta; ahora cuesta uno, y la resolución del objetivo lee posición, tamaño y título de una vez. Al soltar un arrastre de grupo también se revalidaban todos los grupos en lugar del arrastrado, se releían dos veces los marcos de los miembros para la actualización de distintivos y se releían los marcos del par antes de decidir si hacía falta una corrección; al redimensionar, cada seguidora se verificaba con una lectura extra aunque la app hubiera aceptado el tamaño. Ahora la pasada al soltar recalcula solo el grupo arrastrado y reutiliza los marcos ya leídos, y la verificación por tic se ejecuta solo cuando la app rechazó el tamaño solicitado.
- El inicio y el guardado de ajustes ahora omiten trabajo cuyo resultado no podía cambiar. Al iniciar, cada ajuste persistido se volvía a escribir en UserDefaults nada más leerlo (hasta nueve escrituras), las insignias de la barra de estado y del Dock se componían tres veces antes de que apareciera la primera ventana, el estado del elemento de inicio de sesión se consultaba dos veces por XPC, el actualizador de Sparkle se instanciaba antes de la primera ventana y la lista de ventanas se enumeraba dos veces, descartando el primer resultado. Al cerrar la hoja de ajustes se aplicaba cada ajuste incondicionalmente, lo que suponía un viaje de registro/anulación de `SMAppService` y, con el icono del Dock oculto, una transición de política que ocultaba todas las ventanas durante un fotograma aunque no se hubiera cambiado nada. Ahora los ajustes solo se aplican cuando difieren, el estado del elemento de inicio de sesión se consulta una vez, el actualizador arranca un ciclo del run loop después de mostrar la cuadrícula y la enumeración inicial se ejecuta una sola vez.
- Conectar una pantalla, despertar del reposo o cambiar la resolución dispara la notificación de parámetros de pantalla varias veces seguidas, y con la superposición abierta cada evento destruía y reconstruía todas las ventanas de la superposición; cada controlador de ventana además repetía su propia redistribución en tres pasos por cada evento acumulado. Ahora la ráfaga se agrupa en una sola pasada unos 150 ms después del último evento, la pasada se omite por completo si la geometría por pantalla no ha cambiado, y cada controlador reinicia una única secuencia de redistribución en lugar de encolar una por evento. Las ventanas de la superposición ya no fuerzan una disposición y dibujado síncronos al fijar su marco justo antes de mostrarse, y al reabrir la superposición con la misma configuración de pantallas las ventanas de las pantallas secundarias se muestran en el siguiente ciclo para que la ventana de la pantalla objetivo aparezca antes.
- Las insignias de enlace de grupo ya no crean y liberan un panel flotante y su vista de alojamiento SwiftUI cada vez que cambia el conjunto de insignias (lo que ocurre en cada cambio de foco entre ventanas agrupadas o candidatas); los paneles desvanecidos se conservan en una pequeña reserva y se reutilizan, con el estado de hover reiniciado para la nueva insignia, y una insignia solo se trae al frente cuando no está ya en pantalla en lugar de tres o cuatro veces por ciclo de hover. En el modo de edición de preajustes, la insignia "asignar aplicación" de los rectángulos sin asignar reconstruía su imagen de símbolo en cada actualización del padre; ahora solo lo hace cuando cambia su tamaño.
- Al soltar un grupo enlazado que se había empujado más allá del borde de la pantalla, las ventanas saltaban violentamente. La corrección al soltar intentaba encoger la ventana arrastrada fuera del territorio de su pareja; cuando la aplicación lo rechazaba (su ancho mínimo), el ajustador de marco completo hacía rebotar la ventana hasta la esquina de la pantalla y de vuelta en cada intento —nueve veces en medio segundo— y luego la arrastraba dentro del área visible de la pantalla, a cientos de puntos de donde se soltó. Ahora la corrección empieza con un movimiento/redimensionado simple, se detiene en cuanto la aplicación lo rechaza, nunca reubica una ventana en el área visible y resuelve el solapamiento moviendo ventanas: la pareja se empuja hacia fuera o, si no puede ir ahí, la ventana arrastrada se retrae para que el par vuelva a tocarse. Tampoco se conserva ya el marco en caché de una corrección rechazada, lo que hacía que el siguiente arrastre se comportara mal como un redimensionado.

### Eliminado

- Se eliminó un mensaje de estado interno que se escribía en cada acción de diseño pero nunca se mostraba en la interfaz (un resto de una interfaz anterior), junto con sus once claves de localización ya innecesarias en todos los idiomas. Sin cambios visibles de comportamiento.

## [5.2.1] - 2026-07-31

### Corregido

- Corregido: las imágenes de fondo en caché ahora se reducen a la resolución de vista previa del overlay en lugar de mantenerse a resolución completa de foto de escritorio. Esto reduce notablemente la memoria residente y el pico de memoria al abrir Tiley con fondos personalizados grandes, sin cambiar la colocación del fondo ni la detección del color de la barra de menús.

## [5.2.0] - 2026-07-31

### Corregido

- Corregido: el icono de la app de Tiley se parecía demasiado al icono del sistema operativo de escritorio con mayor cuota de uso.
- Corregido: las imágenes de fondo almacenadas en caché para pantallas desconectadas o reconfiguradas podían seguir en memoria hasta que cambiara la versión de la imagen del escritorio. Ahora Tiley invalida de inmediato la caché de fondos cuando cambia la configuración de pantallas, reduciendo el uso innecesario de memoria tras conectar, desconectar o reordenar monitores.
- Corregido: tras descargar una actualización, el diálogo "Instalar y reiniciar" de Sparkle podía quedar oculto detrás de la ventana de ajustes. El código que restauraba la ventana de ajustes se ejecutaba en el callback `didFinishUpdateCycleFor` de Sparkle, pero ese callback se dispara cuando termina el ciclo de comprobación del appcast — justo después de que el usuario pulsa "Instalar actualización" en el primer diálogo, mucho antes de que termine la descarga y aparezca el diálogo de instalación/reinicio. La ventana de ajustes volvía a colocarse delante de esos diálogos aún activos. Ahora la restauración espera a `standardUserDriverWillFinishUpdateSession` siempre que Sparkle haya mostrado UI al usuario; `didFinishUpdateCycleFor` solo restaura la ventana de ajustes en comprobaciones realmente silenciosas en segundo plano, sin ningún diálogo de Sparkle.
- Corregido: aplicar un diseño justo después de abrir Tiley podía seleccionar las ventanas en el orden anterior a la actualización. La lista de ventanas de la barra lateral se rellena primero desde la caché y solo se sustituye cuando llega la captura autoritativa en segundo plano, así que un atajo de preajuste o un clic en la vista previa del diseño lanzado en ese intervalo elegía los objetivos con el orden obsoleto. Ahora la aplicación del diseño espera a la lista de ventanas actualizada y se ejecuta con ella; las ventanas propias de Tiley se ocultan de inmediato para que la interacción siga sintiéndose ágil.
- Al abrirse Tiley, las miniventanas de la vista previa del miniescritorio podían dibujarse brevemente en posiciones desactualizadas y saltar a las correctas uno o dos segundos después, cuando terminaba la captura asíncrona de ventanas. El primer fotograma se dibuja a partir de la lista de ventanas en caché, que solo guarda las coordenadas del momento en que se creó, por lo que las ventanas movidas o redimensionadas mientras la interfaz de Tiley estaba cerrada aparecían en su posición antigua. La realineación de la caché previa a la presentación ahora también actualiza las coordenadas (y la pantalla correspondiente) de cada ventana a partir de la misma instantánea rápida de CGWindowList que ya se usa para el orden Z, de modo que las miniventanas aparecen en sus posiciones actuales desde el primer fotograma.

## [5.1.9] - 2026-05-12

### Corregido

- Corregido un problema por el que aparecía un icono de Tiley en el Dock al iniciar (sin el punto indicador de ejecución) aunque la opción "Mostrar icono en el Dock" estuviera desactivada. La causa era una escena oculta de `Window` de SwiftUI que registraba brevemente una ventana de 0×32 pt en macOS durante el arranque, el tiempo suficiente para añadir una entrada al Dock antes de que la política `.accessory` surtiera efecto. Se ha eliminado la escena ancla; la política de activación ahora se gestiona íntegramente desde `applicationWillFinishLaunching` y la lógica existente de `applyDockIconVisibility`.

## [5.1.8] - 2026-05-09

### Corregido

- En las ventanas agrupadas con bordes superior e inferior alineados, las alturas ahora se mantienen alineadas también al crecer, no solo al reducir. El asignador de frame de la ventana seguidora aplicaba antes el tamaño y luego la posición, por lo que un crecimiento que empujaba el borde superior por encima de la barra de menús o del borde de pantalla provocaba que la app capara silenciosamente el tamaño: la base seguía al arrastre, pero el borde superior se desplazaba hacia abajo. Ahora el asignador preposiciona la seguidora en su sitio final previsto antes de aplicar el nuevo tamaño; un ajuste final de posición basado en el tamaño que la app realmente aceptó conserva el borde de contacto aun cuando entren en juego los límites mínimo/máximo. Al soltar el arrastre, un paso de "snap" final fuerza a los bordes superior/inferior (o izquierdo/derecho) que la caché marcaba como alineados a coincidir exactamente con la fuente, eliminando los desfases residuales de unos pocos píxeles.

## [5.1.7] - 2026-05-08

### Eliminado

- Se eliminó el camino de respaldo que rellenaba el fondo de las mini pantallas de la cuadrícula de diseño con el caché BMP del agente de fondos para los tipos de fondo sin miniatura dedicada (biblioteca de Fotos, Aerial, etc.), que se leía desde `~/Library/Containers/com.apple.wallpaper.agent/Data/Library/Caches/`. Esa caché está dentro del contenedor de `com.apple.wallpaper.agent` y, en macOS Sequoia, acceder a ella desencadena el nuevo diálogo de permiso "Datos de apps", una exigencia demasiado fuerte para una imagen de fondo puramente decorativa. Tiley ahora se apoya solo en la URL pública del fondo de escritorio y en `/System/Library/Desktop Pictures/.thumbnails/`; cuando ninguna de las dos fuentes resuelve el fondo, se omite la imagen y solo se dibujan la cuadrícula, el color de relleno y la disposición de la pantalla.

## [5.1.6] - 2026-05-08

### Corregido

- En la primera ejecución sobre un Mac nuevo ya no aparece un diálogo de permiso espurio de "Recepción de pulsaciones de teclas" (Monitoreo de entradas). El diálogo se debía a que Tiley creaba un `CGEventTap` para vigilar los clics del ratón antes de que se concediera el permiso de Accesibilidad; ahora el tap se crea de forma diferida en el mismo instante en que Accesibilidad pasa a estar concedido, de modo que macOS considera la creación del tap cubierta por la aprobación de Accesibilidad y omite por completo la solicitud de Monitoreo de entradas.
- Tras conceder Accesibilidad por primera vez y regresar a Tiley, la lista de ventanas de la barra lateral y la cuadrícula de diseño ahora se rellenan de inmediato en lugar de quedarse atascadas en "Sin ventanas". La caché de la lista de ventanas se llenaba con un resultado vacío mientras Accesibilidad faltaba y luego se trataba como autorizada al obtener el permiso; ahora la actualización de la caché se omite sin Accesibilidad y, en el camino de regreso tras la concesión, se activa explícitamente la cuadrícula de diseño y se dispara una captura nueva.

## [5.1.5] - 2026-05-08

### Corregido

- La insignia de agrupación de ventanas (el círculo flotante mostrado entre las ventanas enlazadas) ya no se superpone a las hojas ni a los diálogos modales presentados por la misma aplicación. La detección abarca los subroles de la ventana enfocada `AXDialog` / `AXSystemDialog`, el rol `AXSheet` y las ventanas padre con una hoja adjunta; mientras cualquiera de ellos esté visible, la insignia se oculta y vuelve a aparecer cuando el modal se cierra.

## [5.1.4] - 2026-05-03

### Corregido

- Tras desagrupar explícitamente un par de ventanas, separarlas y volver a juntar sus bordes hasta que se toquen, vuelve a aparecer la insignia candidata de "formar grupo". Antes, la desagrupación detenía la observación de Accesibilidad sobre las ventanas ya aisladas, de modo que sus movimientos manuales posteriores ya no disparaban los eventos que impulsan la detección de adyacencia — la insignia dejaba de reaparecer en silencio hasta que algún otro evento (cambio de Space, activación de una app, etc.) volvía a disparar el refresco de la caché de la lista de ventanas.

## [5.1.3] - 2026-04-27

### Corregido

- La ventana de Ajustes ahora se abre centrada en toda la pantalla en lugar de centrada en el área visible sin el Dock, por lo que aparece en el centro real de la pantalla independientemente de la posición del Dock.

## [5.1.2] - 2026-04-26

### Corregido

- Ya no aparece la insignia candidata «Crear grupo» entre ventanas que ya están enlazadas — ni entre pares que tras aplicar un preset quedan adyacentes por casualidad, ni entre pares que pertenecen a dos grupos distintos, ni entre pares ya conectados mediante el mecanismo de satélites de los presets con apps asignadas.
- Las insignias de grupos enlazados ahora se muestran solo para el grupo que contiene la ventana frontal (o que está conectado a ella mediante satélites). Las insignias de grupos de fondo no relacionados que solo compartían la app de la ventana enfocada han desaparecido.
- Llevar una ventana agrupada al frente — haciendo clic, seleccionándola en la barra lateral de Tiley y pulsando Enter, o mediante el click-to-activate de macOS — ahora trae al grupo entero de manera fiable. Se han corregido varios casos en los que una ventana hermana del grupo quedaba detrás de otra ventana (ventanas de otra app intercaladas entre miembros del grupo, la app reascendía la ventana principal anterior por encima de la seleccionada, y la animación de restauración del desplazamiento fuera de pantalla del propio Tiley se confundía con un arrastre manual).

### Cambiado

- Al aplicar una preselección de diseño cuyo par agrupado afecta a una ventana que ya forma parte de un grupo existente, ya no se fusiona todo en un único grupo más grande. La ventana compartida se convierte en un «anclaje de ventana» y cada uno de sus compañeros (los demás miembros del grupo preexistente y el compañero recién añadido) se registra como satélite, reflejando el modelo que ya se usa para las ranuras de preselección asignadas a apps. Cada pareja conserva su propio diseño recordado: al hacer clic en un satélite, el anclaje pasa al frente y se restauran las posiciones guardadas de esa pareja; al hacer clic en el anclaje, el satélite que esté más al frente se convierte en la pareja activa. Ejemplo: con un grupo A↔B existente, aplicar una preselección que empareje C↔A deja A↔B intacto — al hacer clic en B, A vuelve junto a B en el diseño original A↔B; al hacer clic en C, A se coloca junto a C en el diseño C↔A de la preselección. La pareja activa muestra la insignia de enlace como antes; al cambiar entre satélites, el grupo espacial se reconstruye dinámicamente

## [5.1.1] - 2026-04-25

### Añadido

- El menú al pasar el cursor sobre la insignia de un grupo de ventanas tiene ahora un tercer botón junto al de intercambio: **Igualar altura de las ventanas** (para pares izquierda/derecha, icono con flechas arriba/abajo) o **Igualar ancho de las ventanas** (para pares superior/inferior, icono con flechas izquierda/derecha). Iguala los dos lados de la insignia (todos los miembros del grupo según la línea de contacto) en el eje perpendicular. "Ambos lados" no se refiere solo a las dos ventanas que la insignia conecta directamente, sino a **todos los miembros del grupo del mismo lado de la línea de contacto** — incluidos los "hermanos" que no están enlazados entre sí pero comparten un borde padre (ejemplo: arriba `[A]`, abajo `[B]` y `[C]` ambos tocando el borde inferior de A pero no entre sí → al pulsar "Igualar ancho" en la insignia A↔B se trata `{B, C}` como un solo lado y B+C juntos pasan a tener el mismo ancho que A). Dentro de cada lado las ventanas se ordenan y se redistribuyen borde con borde: los bordes más exteriores se anclan a la envolvente exterior y las ventanas adyacentes se encuentran en el punto medio de sus bordes originales, así que los bordes compartidos limpios se mantienen y un hueco o solape se reparte por igual entre las dos. El botón se oculta cuando ambos lados ya están alineados y no hay hueco ni solape interno que limpiar
- Las insignias candidatas para "formar grupo" ahora aparecen también cuando mueves o cambias el tamaño de una ventana manualmente y su borde queda en contacto con el borde de otra ventana — no solo al aplicar un layout de Tiley. La insignia aparece en el momento en que sueltas el ratón (permanece oculta durante el arrastre o redimensionado), y al hacer clic enlaza el par en un grupo de ventanas igual que la insignia tras aplicar un layout
- Al hacer clic en una insignia candidata para "formar grupo", el menú al pasar el cursor (Desagrupar / Intercambiar / Igualar altura o ancho) se muestra de inmediato, en el mismo instante en que se crea el grupo — ya no es necesario mover el cursor fuera de la insignia y volver a colocarlo encima
- El menú al pasar el cursor (la cápsula de acciones) ahora aparece y desaparece con un fundido en/fundido salida en lugar de mostrarse u ocultarse de golpe. Durante el fundido de salida el panel de la insignia conserva su tamaño expandido para que la cápsula no se recorte; si vuelves a pasar el cursor mientras se desvanece, el colapso se cancela
- Dos botones nuevos en el menú al pasar el cursor de la insignia enlazada: **Ocupar el ancho de la pantalla** (icono `rectangle.portrait.arrowtriangle.2.outward`) y **Ocupar el alto de la pantalla** (icono `rectangle.arrowtriangle.2.outward`). Escalan proporcionalmente todas las ventanas del grupo de modo que su rectángulo envolvente se ajuste con precisión al ancho o alto del área visible de la pantalla (excluyendo el Dock y la barra de menús), conservando el espaciado relativo entre los miembros. Cada botón se oculta cuando el grupo ya ocupa la pantalla en ese eje
- Al pasar el cursor sobre la insignia de enlace entre dos ventanas reales agrupadas, ahora aparece un pequeño menú de acciones debajo de la insignia (o encima, si abajo se saliera de la pantalla): un botón **Desagrupar** y un botón para intercambiar las ventanas — **Intercambiar ventanas izquierda/derecha** o **Intercambiar ventanas superior/inferior**, según la disposición del par. La propia insignia ya no se transforma en botón para desagrupar; solo señala que las ventanas están enlazadas. Al intercambiarlas, también se eliminan los demás enlaces que esas dos ventanas mantengan con terceras ventanas, dejando solo el grupo limpio formado por las dos ventanas intercambiadas

### Corregido

- Al aplicar un preset de diseño con varios rectángulos, si una ventana no puede reducirse hasta su rectángulo objetivo debido al tamaño mínimo de la app, ahora se ajusta automáticamente el ancho o alto de la ventana adyacente para que el borde compartido permanezca alineado (manteniendo el espacio del preset). Antes se producían superposiciones o huecos desalineados
- El indicador de agrupación de la barra lateral ahora muestra también los enlaces satélite de las ranuras de aplicación que no forman parte del grupo espacial actualmente activo. Cuando se aplica un preset con rectángulos asignados a aplicaciones y pares agrupados, la ventana del lado sin asignar queda registrada como satélite del bundle ID de la aplicación asignada. Si se vuelve a aplicar el preset (o cualquier otro con la misma aplicación ancla) usando una ventana distinta, el par anterior deja de pertenecer al `WindowGroup` espacial, pero su enlace satélite (el comportamiento de elevación al hacer clic) se conserva. Hasta ahora estos enlaces "en segundo plano pero todavía activos" no aparecían en la barra lateral; ahora se muestran junto a los partners espaciales activos como iconos de aplicación compañera, y cada uno puede desvincularse de forma individual con la misma interacción de hover → clic. Esto incluye los casos en que una sola ventana es satélite de varias aplicaciones ancla, o en que un mismo bundle de ventana ancla tiene varios satélites registrados

### Cambiado

- Al aplicar un preajuste de diseño que ajusta una ventana al borde de la pantalla, ahora solo se rompen las adyacencias de grupo en el lado de la ventana redimensionada que queda pegado al borde de la pantalla — las adyacencias en los demás lados se conservan. Por ejemplo, con un par horizontal A↔B y un par vertical A↔C, aplicar "Llenar ancho de pantalla" a A rompe el enlace A↔B (porque el borde derecho de A pasa a coincidir con el borde derecho de la pantalla), pero el enlace A↔C se mantiene si el borde inferior de A no llega al borde inferior de la pantalla. Anteriormente, cualquier redimensionamiento de Tiley que afectara solo a parte de un grupo disolvía el grupo completo, independientemente de los bordes implicados
- Se rediseñó el indicador de agrupación de la barra lateral. En lugar de una insignia de enlace flotando entre las filas, ahora cada fila de ventana agrupada muestra a la derecha — justo antes de la insignia de índice — los iconos de las aplicaciones de todas sus ventanas compañeras vinculadas, uno al lado del otro. Al pasar el cursor sobre un icono compañero, se resalta en la barra lateral la fila de la ventana compañera y, al mismo tiempo, ese icono (así como el icono correspondiente en la fila de la compañera) pasa a un estado rojo `x`, dejando claro de un vistazo qué dos ventanas se verían afectadas. Un clic en el estado `x` desvincula únicamente esa conexión; así, cuando una ventana está enlazada con varias, cada enlace puede deshacerse uno a uno. El espacio de la insignia de índice siempre se reserva, por lo que las filas permanecen alineadas aunque no se muestre ningún índice

## [5.1.0] - 2026-04-25

### Añadido

- Nuevo preajuste de diseño predeterminado "Centro": una cuadrícula 4×4 con la región central 2×2 seleccionada, asignado al atajo `C`
- Nueva fila "+" al final de la lista de preajustes de diseño. Al hacer clic se crea un preajuste llamado "Nuevo preajuste de diseño" y se entra inmediatamente en modo de edición
- Ahora se puede definir el agrupamiento directamente al editar un preajuste de diseño: aparece una insignia `link.badge.plus` en cada borde compartido entre regiones del preajuste; haz clic para marcar el par como agrupado (la insignia pasa al estado enlazado; al pasar el puntero por encima muestra la opción de eliminar). Al pasar el puntero sobre un preajuste en la barra lateral, la vista previa también muestra las insignias enlazadas para que se vea de un vistazo qué regiones quedarán agrupadas. Al aplicar el preajuste, las ventanas correspondientes quedan agrupadas desde el principio, sin clics adicionales
- Ahora cada rectángulo de un preajuste de diseño puede vincularse a una aplicación específica. En el editor de preajustes, cada rectángulo muestra una insignia `macwindow.badge.plus`: haz clic para elegir una aplicación en ejecución (o explora el sistema de archivos con "Otra aplicación…"). Los rectángulos asignados se muestran como una ventana en miniatura con el icono de la aplicación en lugar de un número; pasa el puntero y haz clic en el icono para desasignarla. Al aplicar el preajuste, el rectángulo asignado siempre recibe la ventana más al frente de la aplicación vinculada (lanzándola y esperando hasta 30 s si es necesario). Si la aplicación está en ejecución pero no tiene ventanas, se muestra una notificación del sistema. Cuando un par agrupado tiene exactamente un lado asignado, la ventana que aterriza en el lado no asignado se enlaza como "satélite" con la ventana de la aplicación asignada durante la sesión: hacer clic en cualquiera de las dos también trae la otra al frente

### Cambiado

- Se marcó `debugLog` con `@autoclosure` para que, cuando el registro de depuración esté desactivado, no se incurra en ningún coste de interpolación de cadenas de los mensajes de registro

### Corregido

- Las insignias de enlace para agrupar ventanas ya no aparecen sobre ventanas que están totalmente ocultas detrás de otra ventana. Tras aplicar un diseño a muchas ventanas, las insignias solo se muestran entre las ventanas visibles (frontales); las ventanas ocluidas quedan excluidas de los candidatos a agrupación hasta que se traen al frente

### Eliminado

- Se eliminó el preajuste temporal "Última selección" que se añadía automáticamente después de aplicar un diseño. Los nuevos preajustes ahora se crean de forma explícita mediante la fila "+"

## [5.0.1] - 2026-04-23

### Corregido

- Corregido el parpadeo de ventanas agrupadas al volver a su app con Cmd+Tab. El enlace de orden Z podía activarse antes de que macOS terminara de elevar las ventanas de la app, haciendo que un miembro del grupo sin foco apareciera brevemente delante del que tenía el foco

## [5.0.0] - 2026-04-22

### Añadido

- Se añadió el agrupamiento de ventanas. Al aplicar una configuración predefinida de diseño con varias ventanas, aparece una insignia de enlace (`link.badge.plus`) en el punto medio de cualquier borde en contacto. Al hacer clic en la insignia, las ventanas se agrupan: arrastrar una ventana mueve a todas las miembros a la vez, redimensionar el borde compartido redimensiona la ventana vecina en sentido opuesto, y llevar un miembro al frente eleva a los demás justo debajo. Al pasar el cursor sobre la insignia aparece un icono para disolver el grupo; al hacer clic sobre él se deshace la agrupación. Si se cierra una ventana del grupo, este también se disuelve automáticamente
- Insignia de enlace en la barra lateral: en la barra lateral de la ventana principal ahora se muestra un pequeño indicador de enlace entre las filas consecutivas de ventanas agrupadas, para ver de un vistazo qué ventanas están vinculadas. Si una ventana agrupada quedaría separada de su compañera por el bloque de encabezado de una app, se extrae de ese bloque y se coloca justo debajo de su compañera para que el enlace siga siendo visible

### Corregido

- Se corrigió que las vistas previas al pasar el cursor y al arrastrar en la cuadrícula de la ventana principal usaran el estilo de rectángulo de la edición de configuración predefinida (relleno tintado, sin barra de título) también durante la aplicación normal de un diseño; fuera de la edición de una configuración predefinida, ahora se muestra correctamente la ventana en miniatura con icono de la aplicación, nombre de la aplicación y título de la ventana
- Se corrigió que, al aplicar un diseño en paralelo a una selección múltiple, una de las dos ventanas aterrizara ocasionalmente en la posición incorrecta. La animación que aparta temporalmente las ventanas que ocultan la seleccionada seguía ejecutándose después de aplicar el diseño y sobrescribía las posiciones finales
- Se corrigió que, tras aplicar un diseño en paralelo, una ventana colocada pudiera desplazarse lentamente hacia la esquina inferior derecha. La limpieza diferida posterior a ocultar la ventana principal podía iniciar una animación de restauración mientras la ventana recién colocada aún figuraba en la lista de ventanas apartadas, arrastrándola de vuelta hacia su posición previa al desplazamiento

## [4.4.3] - 2026-04-20

### Cambiado

- Al editar una configuración predefinida de diseño, las vistas previas de paso del cursor y de arrastre en la cuadrícula ahora usan el mismo estilo de rectángulo que las selecciones confirmadas: tintadas con el color del siguiente índice y mostrando centrado el número de índice que se asignará, sin barra de título ni botón de eliminación. Además, al pasar el cursor sobre una celda vacía se muestra una vista previa de rectángulo de una celda aunque ya haya otros diseños registrados
- Durante la edición de una configuración predefinida, tanto el rectángulo al pasar el cursor como el rectángulo de arrastre muestran ahora centrado el número de índice que se asignará al confirmar (con el mismo aspecto que el rectángulo confirmado), incluida la vista previa de una sola celda al pasar el cursor. Las vistas previas de configuraciones predefinidas de diseño (paso del cursor sobre una configuración predefinida en la barra lateral y la superposición de vista previa a pantalla completa al aplicar configuraciones predefinidas de selección múltiple) también siguen mostrando los números de índice

### Corregido

- Se corrigió el salto de la ventana principal al centro de la pantalla al añadir o editar una cuadrícula en una configuración predefinida de diseño cuando "Mostrar cerca del icono al hacer clic" estaba activado; ahora la ventana permanece anclada cerca del icono de la barra de menús
- Se corrigió que los rectángulos de selección confirmados se mostraran ocasionalmente sin relleno ni borde (con solo el botón de cerrar y la etiqueta de índice visibles) cuando una configuración predefinida de diseño contenía varias selecciones

## [4.4.2] - 2026-04-19

### Corregido

- Se corrigió el orden de apilamiento invertido al aplicar un diseño a varias ventanas seleccionadas; la primera ventana seleccionada (principal) ahora queda al frente como se espera

## [4.4.1] - 2026-04-18

### Cambiado

- Al abrir la ventana principal con el atajo de teclado, ahora la vista previa de la pantalla en miniatura —y no toda la ventana— queda centrada en la pantalla. La referencia es el marco completo de la pantalla (con barra de menús y Dock), por lo que la miniatura permanece centrada aunque el Dock esté a la izquierda o a la derecha
- Cuando "Mostrar cerca del icono al hacer clic" está activado, al hacer clic en el icono de la barra de menús se alinea el centro de la pantalla en miniatura (y no el de toda la ventana) con el icono; el triángulo del globo sigue apuntando directamente al icono

## [4.4.0] - 2026-04-17

### Cambiado

- Mejora de las vistas previas de ventanas en miniatura en la cuadrícula: al pasar el ratón y arrastrar se muestran ventanas en miniatura con color en lugar de rectángulos de color sólido, las pantallas secundarias muestran el mismo estilo de ventana en miniatura que la pantalla principal, y las celdas de la cuadrícula permanecen visibles durante el arrastre
- Simplificación de la superposición en pantallas no objetivo: se eliminó el icono de disposición de pantallas en miniatura y solo se muestra una flecha direccional grande centrada
- Las interacciones de cuadrícula en ventanas de pantallas secundarias ahora responden al primer clic sin requerir un clic adicional para enfocar la ventana

### Corregido

- Corregido que el triángulo del globo de diálogo desaparecía y la ventana se desplazaba hacia arriba antes de la animación de desvanecimiento al cerrar Tiley haciendo clic en el icono de la barra de menús. Ahora el triángulo permanece visible durante el desvanecimiento, igual que al cerrar haciendo clic en otra ventana
- Corregido que el triángulo del globo de diálogo aparecía incorrectamente en las ventanas de pantallas secundarias al abrir Tiley desde el icono de la barra de menús
- Corregido que los botones de la barra de herramientas estaban deshabilitados al inicio cuando la lista de ventanas ya estaba disponible antes de que apareciera la vista de la barra lateral

## [4.3.9] - 2026-04-14

### Añadido

- Añadido un puntero triangular tipo bocadillo en el borde de la ventana principal orientado hacia el icono de la barra de menús o del Dock cuando "Mostrar cerca del icono al hacer clic" está habilitado

### Corregido

- Corregido un problema por el que, al abrir Tiley inmediatamente después de cambiar de app y antes de que se refrescara la caché de la lista de ventanas, la barra lateral mostraba brevemente la app anteriormente en primer plano en la parte superior o, en ocasiones, seleccionaba una ventana que no era la más frontal

## [4.3.8] - 2026-04-13

### Añadido

- Animación suave de aparición/desaparición gradual al mostrar y ocultar la ventana superpuesta mediante Core Animation acelerada por GPU

### Corregido

- Los botones de la barra de herramientas estaban desactivados en el primer inicio hasta que se cambiaba la selección de ventana en la barra lateral

## [4.3.7] - 2026-04-10

### Cambiado

- Mejora significativa en la velocidad de apertura de la ventana superpuesta. Las operaciones pesadas (consultas de Accessibility/CoreGraphics, construcción de vista previa de diseño) se ejecutan de forma diferida tras mostrar la ventana, y la lista de ventanas precacheada se mantiene entre sesiones

## [4.3.6] - 2026-04-10

### Añadido

- Añadida opción para mostrar la ventana de Tiley cerca del icono de la barra de menús o del Dock al hacer clic (activada por defecto)

## [4.3.5] - 2026-04-09

### Corregido

- Corregida la inconsistencia del radio de esquina de la ventana en miniatura en la mini pantalla durante las vistas previas de hover y arrastre para que coincida con la ventana seleccionada

## [4.3.4] - 2026-04-09

### Corregido

- Se cierra la ventana de ajustes antes de la comprobación de actualizaciones de Sparkle para evitar que la previsualización de la cuadrícula al pasar el cursor la traiga al frente y oculte los diálogos de Sparkle. La ventana de ajustes se restaura tras finalizar el ciclo de actualización

## [4.3.3] - 2026-04-09

### Añadido

- Ahora se puede arrastrar la ventana desde la barra de atajos de teclado, las áreas de barra de menú/Dock de la minipantalla, zonas vacías de la barra lateral y los espacios entre botones de la barra de herramientas

### Corregido

- Arrastrar en la parte superior de la cuadrícula movía la ventana en lugar de seleccionar celdas

## [4.3.2] - 2026-04-08

### Corregido

- Se corrigió un error por el cual se podían seleccionar dos ventanas al invocar Tiley inmediatamente después de cambiar de ventana

## [4.3.1] - 2026-04-07

### Corregido

- Se oculta la ventana de ajustes cuando Sparkle muestra el diálogo de actualización, evitando que la previsualización de la cuadrícula al pasar el cursor traiga la ventana de ajustes al frente y bloquee el botón "Instalar y reiniciar"

## [4.3.0] - 2026-04-07

### Cambiado

- La búsqueda en la barra lateral ahora utiliza coincidencia de subsecuencia: escribir "f1" coincide con "Finder Users1" incluso con caracteres no consecutivos
- La búsqueda en la barra lateral también busca en el nombre original (no localizado) de la app, por lo que "ai" coincide con "Mail" aunque se muestre con un nombre localizado

### Corregido

- Corregido un problema donde al cerrar una ventana se seleccionaban involuntariamente varias ventanas posteriores en la barra lateral
- Corregido un problema donde la ventana en miniatura de la cuadrícula no se actualizaba al nuevo objetivo tras cerrar una ventana

## [4.2.3] - 2026-04-05

### Añadido

- El menú contextual ahora incluye "Cerrar N ventanas" cuando hay varias ventanas seleccionadas; las apps con una sola ventana se cierran completamente en lugar de solo cerrar la ventana, y la selección se restablece a una sola ventana después

### Cambiado

- Al pasar el cursor sobre una celda de la cuadrícula, ahora se muestra una vista previa de ventana en miniatura con el icono de la app y la barra de título, en lugar de un simple rectángulo azul, unificando la apariencia con la selección por arrastre
- Al cerrar una ventana mediante el menú contextual o la tecla "/", la barra lateral ahora selecciona el elemento debajo de la ventana cerrada; si no hay ninguno debajo, selecciona el de arriba

### Corregido

- Las ventanas desplazadas (no objetivo) ahora vuelven correctamente a su posición original tras aplicar un diseño de múltiples ventanas
- "Última selección" ahora se muestra correctamente incluso cuando su diseño principal coincide con un preset que tiene diseños secundarios (por ejemplo, seleccionar manualmente la mitad superior ya no queda oculto por el preset "Mitad superior" que también incluye un diseño secundario de la mitad inferior)
- La superposición de vista previa de la cuadrícula no se mostraba al pasar el cursor sobre la sección de cuadrícula en Ajustes
- La superposición de vista previa de la cuadrícula no se actualizaba en tiempo real al cambiar los valores de filas, columnas o espaciado en Ajustes
- Se sale automáticamente de Mostrar Escritorio y Mission Control al invocar Tiley mediante el atajo global o el icono de la barra de menús
- La ventana de superposición de Tiley ya no aparece en Mission Control / Exposé

## [4.2.2] - 2026-04-04

### Cambiado

- Las ventanas de superposición ahora se pre-renderizan con opacidad cero y se mantienen en pantalla, por lo que mostrar la cuadrícula de diseño solo requiere un cambio de alfa, reduciendo significativamente la latencia percibida
- La ventana de configuración ahora se cierra automáticamente al hacer clic en otra aplicación; Tiley permanece oculto hasta que se presione el atajo global nuevamente

### Corregido

- Corregido que al hacer clic en el icono del Dock con la ventana de configuración abierta se mostraba "Sin ventanas" en lugar de la configuración
- Corregido que la ventana de configuración desaparecía permanentemente al desactivar "Mostrar icono del Dock"
- Corregido que el atajo global dejaba de funcionar después de que la ventana de configuración perdía el foco hacia otra aplicación

## [4.2.1] - 2026-04-04

### Cambiado

- Se añadió un indicador de chevron al botón de redimensionar para dejar claro que abre un menú desplegable
- Se mejoró el timing de la acción de redimensionar para que la ventana de Tiley desaparezca antes de redimensionar la ventana objetivo, haciendo la interacción más intuitiva

## [4.2.0] - 2026-04-04

### Añadido

- Redimensionar ventanas a tamaños predefinidos (16:9, 16:10, 4:3, 9:16) desde el botón de la barra de herramientas o el menú contextual; los tamaños que excedan la pantalla actual se excluyen automáticamente
- Vista previa en vivo al pasar sobre los elementos del menú de redimensionado: superposición a tamaño real en la pantalla destino y vista previa en miniatura en la cuadrícula (mismo estilo que la vista previa de diseños predefinidos)
- Vista previa de ventana en miniatura (con barra de título e icono de la app) durante la selección por arrastre en la cuadrícula

## [4.1.2] - 2026-04-03

### Añadido

- Insignias de índice de orden de selección en el lado derecho de los elementos de ventana de la barra lateral cuando se seleccionan dos o más ventanas

### Cambiado

- La lista de ventanas en la barra lateral ahora se precarga en segundo plano mediante listeners de eventos del espacio de trabajo (activación, inicio y cierre de aplicaciones), por lo que aparece instantáneamente al abrir la superposición
- Mejorado el comportamiento de resaltado de los elementos agrupados por aplicación en la barra lateral. El encabezado de la aplicación solo se muestra como seleccionado cuando todas sus ventanas están seleccionadas, y al pasar el cursor sobre el encabezado se resaltan tanto el encabezado como todas sus ventanas secundarias
- Mejora del comportamiento de salida de pantalla completa: ahora establece el atributo AXFullScreen directamente (con pulsación de botón como respaldo), esperando hasta 2 segundos para que se complete la animación

### Corregido

- Corregido el problema de que la superposición no se abría cuando la aplicación en primer plano no tiene ventanas. Ahora se muestra un mensaje "Sin ventanas" y se desactiva el arrastre
- Corregido que el escritorio del Finder se tratara como una ventana redimensionable. Cuando el escritorio está enfocado, ahora se selecciona la ventana real del Finder más al frente, o se muestra "Sin ventanas" si no existe ninguna
- Corregido el problema de que la superposición no se abría cuando la aplicación en primer plano no tiene ventanas (por ejemplo, Finder sin ventanas abiertas, aplicaciones solo de barra de menú); ahora se recurre a la ventana visible más al frente en la pantalla
- Corregido el problema de que la posición de la ventana no se aplicaba correctamente en pantallas no principales para algunas aplicaciones (p. ej., Notion). Se añadió verificación de posición con reintento tras el redimensionamiento para gestionar aplicaciones que revierten la posición de forma asíncrona

## [4.1.1] - 2026-03-31

### Cambiado

- El atajo predeterminado para seleccionar la siguiente ventana cambió de Tab a Space; la ventana anterior cambió de Shift+Tab a Shift+Space
- Las ventanas desplazadas ahora siempre regresan a su posición original con animación al cerrar la superposición

## [4.1.0] - 2026-03-31

### Añadido

- Cambio de ventana manteniendo teclas modificadoras (estilo Cmd+Tab): tras abrir la superposición, mantenga las teclas modificadoras de alternancia y pulse la tecla de activación repetidamente para recorrer las ventanas; al soltar las teclas modificadoras, la ventana seleccionada pasa al frente; pulse atajos locales de diseño mientras mantiene las teclas modificadoras para aplicar el diseño correspondiente
- Sección de reconocimientos de licencias de terceros en Ajustes (Sparkle, TelemetryDeck)

### Cambiado

- Los paneles de Ajustes y Permisos son ahora ventanas independientes a nivel normal (no flotante), para que los diálogos de actualización de Sparkle y otras ventanas del sistema puedan mostrarse encima
- La barra lateral ahora está siempre visible; se ha eliminado el botón de mostrar/ocultar
- El botón de ajustes se ha movido de la barra inferior al extremo izquierdo de la barra de acciones de la barra lateral
- La vista previa de mini pantalla ahora tiene esquinas redondeadas en los cuatro lados independientemente del tipo de pantalla
- La barra de título de la ventana en miniatura ahora muestra el nombre de la aplicación junto al título de la ventana
- La insignia "Actualización disponible" se ha reemplazado por un punto rojo en el botón de ajustes y un tooltip; en el panel de ajustes se muestra un popover en el botón "Buscar actualizaciones"

## [4.0.9] - 2026-03-30

### Corregido

- El redimensionamiento de ventanas fallaba y la posición se desplazaba en ciertas aplicaciones: la posición de rebote cuando el redimensionamiento inicial era rechazado estaba en la parte inferior de la pantalla (sin espacio para expandir), dejando la ventana en una posición incorrecta. Ahora rebota a la parte superior del área visible y restaura explícitamente la posición si el redimensionamiento sigue fallando
- Las ventanas desplazadas a veces no se restauraban a su posición original después de seleccionar una ventana de fondo: la restauración buscaba ventanas en una lista que podía estar desactualizada, causando fallos. Ahora se almacenan las referencias de ventana directamente en los datos de seguimiento de desplazamiento y se aplaza la limpieza hasta que la animación de restauración se complete
- Los botones "Añadir atajo" / "Añadir atajo global" solo respondían a clics cerca del centro: se movieron el relleno y el fondo dentro de la etiqueta del botón para que toda el área visible sea clicable

## [4.0.8] - 2026-03-30

### Corregido

- El panel de permisos ya no flota sobre otras aplicaciones y diálogos del sistema al solicitar acceso de accesibilidad
- La vista previa del fondo de pantalla no se mostraba en macOS Tahoe 26.4: adaptación al cambio de estructura del plist del Store de fondos de pantalla (`Desktop` → clave `Linked`), los fondos de Fotos se cargan desde la caché BMP del agente de fondos de pantalla, se añadió el valor de colocación `FillScreen` (reemplazo de `Stretch` en Tahoe), y se habilitó la configuración del modo de visualización para proveedores de fondos no del sistema
- Los modos de visualización centrado y en mosaico renderizaban las imágenes demasiado pequeñas cuando los metadatos DPI de la imagen no eran 72 (p. ej., capturas de pantalla Retina a 144 DPI); ahora siempre se utilizan las dimensiones reales en píxeles

## [4.0.7] - 2026-03-29

### Corregido

- El modo de visualización de fondo de pantalla en mosaico no se reflejaba en la vista previa de la mini pantalla (el valor de colocación "Tiled" del plist del Store de fondos de pantalla de macOS no se correspondía correctamente)
- Se añadió registro de depuración para la canalización de resolución de fondos de pantalla para ayudar a diagnosticar problemas de visualización

## [4.0.6] - 2026-03-29

### Añadido

- Al pasar el cursor sobre un preset de múltiples diseños, se muestran números de índice de diseño en la cuadrícula de mini pantalla, la vista previa a tamaño real y la lista de ventanas de la barra lateral, permitiendo identificar intuitivamente qué diseño se aplica a cada ventana independientemente de la percepción del color

### Cambiado

- Ajustada la interfaz de la ventana de ajustes para adaptarse al aspecto visual de macOS Tahoe: botones de la barra de herramientas y de acción unificados con forma de cápsula y fondos de hover/pulsación adaptativos al sistema, tarjetas de sección de ajustes con fondo gris claro sin borde, interruptores redimensionados al tamaño de Preferencias del Sistema, y lista de atajos reestructurada con una sección independiente "Atajos para mover a pantalla"

### Corregido

- Las ventanas de la barra lateral que exceden el número de diseños del preset ahora muestran correctamente el color del último diseño en lugar del color de selección principal

## [4.0.5] - 2026-03-29

### Corregido

- Las ventanas desplazadas para mostrar la ventana de destino seleccionada ahora se restauran correctamente a su posición original incluso al ciclar rápidamente
- La vista previa de redimensionamiento de una sola ventana era demasiado tenue en comparación con las vistas previas de diseño de múltiples ventanas; ahora usa la misma opacidad

## [4.0.4] - 2026-03-29

### Añadido

- Al pasar el cursor sobre un preset, la vista previa del mini-pantalla muestra barras de título de ventana (icono de app, nombre de app, título de ventana)

### Cambiado

- La barra de título de la vista previa de diseño a tamaño real ahora muestra el nombre de la app junto con el título de la ventana (formato: "Nombre de App — Título de Ventana")

## [4.0.3] - 2026-03-29

### Añadido

- Los presets con múltiples diseños ahora redimensionan varias ventanas incluso con una sola ventana seleccionada, usando el orden Z real (la ventana más al frente primero)
- Cuando las ventanas seleccionadas son menos que las definiciones de diseño, la ventana seleccionada siempre se trata como primaria y los espacios restantes se llenan por orden Z
- Al pasar el cursor sobre un preset con múltiples diseños, las filas de ventanas afectadas en la barra lateral se resaltan con los colores del diseño (azul, verde, naranja, púrpura)

## [4.0.2] - 2026-03-29

### Cambiado

- La vista previa de diseño a tamaño real ahora solo muestra vistas previas para el número de selecciones definidas en el preajuste (las ventanas seleccionadas adicionales más allá del número de selecciones del preajuste ya no se previsualizan)

## [4.0.1] - 2026-03-29

### Cambiado

- La paleta de colores de selección ahora cicla entre azul, verde, naranja y púrpura (4 colores), de modo que la 5ª selección coincide con la 1ª
- Los preajustes predeterminados (Mitad izquierda/derecha/superior/inferior) ahora incluyen la mitad opuesta como selección secundaria

## [4.0.0] - 2026-03-29

### Añadido

- Preajustes de diseño con selección múltiple: define múltiples regiones de cuadrícula por preajuste para colocar diferentes ventanas en diferentes posiciones
  - Cada arrastre en el editor de preajustes añade una nueva selección (1ª, 2ª, 3ª, ...)
  - Cada selección muestra su número de índice y un botón de eliminar
  - Se previene la superposición de selecciones (con retroalimentación visual)
  - Al aplicar un preajuste con selección múltiple, las ventanas se asignan por orden de selección: la primera ventana seleccionada obtiene la selección 1, la siguiente la selección 2, etc.
  - Las miniaturas y las vistas previas a tamaño real muestran todas las selecciones con colores indexados
  - Las selecciones de cuadrícula tienen un margen de 1pt desde los bordes de pantalla para mejor visibilidad

### Cambiado

- El orden de múltiples ventanas ahora sigue el orden de selección en lugar del orden Z de la barra lateral
  - La primera ventana seleccionada siempre es la principal; las ventanas añadidas con Cmd+clic se agregan en orden
  - La selección por rango con Shift+clic mantiene la ventana ancla como principal
  - Afecta la aplicación de preajustes, traer al frente (Enter) y la vista previa

## [3.4.0] - 2026-03-28

### Añadido

- Selección múltiple de ventanas en la barra lateral con acciones por lotes
    - Clic en el encabezado de la app para seleccionar todas sus ventanas
    - Cmd+clic para añadir/quitar ventanas individuales
    - Shift+clic para seleccionar un rango continuo de ventanas
- Acciones por lotes en selección múltiple: traer al frente (manteniendo el orden Z de la barra lateral), redimensionar/mover a la cuadrícula, mover a otra pantalla, cerrar/salir
- Al cerrar múltiples ventanas seleccionadas, las apps con todas sus ventanas seleccionadas se cierran completamente (excepto Finder)

### Cambiado

- Hacer clic en el encabezado de una app en la barra lateral ahora selecciona todas las ventanas de esa app (antes solo seleccionaba la ventana del frente)
- Al seleccionar una ventana dentro de un grupo de app, el encabezado de la aplicación permanece resaltado
- Para apps que no son Finder con múltiples ventanas, se muestra un botón "Salir de la app" junto al botón "Cerrar ventana" en la barra de acciones
- El tooltip "Cerrar ventana" ahora muestra el nombre de la ventana (ej.: Cerrar "Documento")

## [3.3.2] - 2026-03-28

### Añadido

- Los atajos de teclado para "Seleccionar siguiente ventana", "Seleccionar ventana anterior", "Traer al frente" y "Cerrar/Salir" ahora se pueden configurar en la sección de atajos de las preferencias
- Nuevo elemento de menú contextual "Cerrar otras ventanas de [App]" al hacer clic derecho en una ventana de la barra lateral (solo visible cuando la app tiene varias ventanas)

### Cambiado

- La sección de configuración de atajos ha sido reorganizada en dos grupos: atajos de acción de ventana y atajos de movimiento de pantalla
- Los atajos de movimiento de pantalla ahora son solo globales; se eliminó el soporte de atajos locales y sus opciones de configuración
- En macOS 26 (Tahoe), los botones de la barra de herramientas, el botón de salir, los botones de la barra de acciones y el botón de menú desplegable usan el efecto interactivo de Liquid Glass, siguiendo las Human Interface Guidelines
- El color de fondo de la ventana ahora usa el color del sistema para mayor compatibilidad con los cambios de apariencia de macOS
- Las ventanas desplazadas ahora regresan a su posición original con animación al confirmar una selección, aplicar un diseño o cancelar con Escape

## [3.3.1] - 2026-03-28

### Añadido

- Al seleccionar una ventana en la barra lateral, las ventanas superpuestas se desplazan hacia abajo con una animación suave para hacer visible la ventana seleccionada sin cambiar el foco
- Se muestra un borde resaltado alrededor de la ventana actualmente seleccionada en la barra lateral

### Corregido

- Corregido el orden de ciclo de Tab/flechas para coincidir con el orden de la barra lateral (agrupado por espacio, pantalla y aplicación)
- Las ventanas desplazadas se restauran a su posición original al cancelar (Esc) o cerrar Tiley

## [3.3.0] - 2026-03-27

### Corregido

- Corrección preventiva del uso excesivo de CPU que podía ocurrir en entornos con múltiples pantallas
- Corrección de un bucle de redibujo del icono de la barra de estado que podía causar un uso del 100 % de CPU cuando se mostraba una insignia superpuesta (notificación de actualización o indicador de depuración)
- Las ventanas de Tiley ahora flotan siempre sobre las ventanas normales para no quedar ocultas durante el cambio con Tab

## [3.2.9] - 2026-03-27

### Corregido

- Corregido el orden de ciclo de Tab/flechas para coincidir con el orden de la barra lateral (agrupado por espacio, pantalla y aplicación)

## [3.2.8] - 2026-03-26

### Corregido

- Corregido el problema en la barra lateral donde Tab/flechas alternaban solo entre dos ventanas en lugar de recorrer todas

## [3.2.7] - 2026-03-26

### Corregido

- Corregido un fallo que ocurría al iniciar la app como elemento de inicio de sesión (corrección incompleta en 3.2.6)

## [3.2.6] - 2026-03-26

### Corregido

- Corregido un fallo que ocurría al iniciar la app como elemento de inicio de sesión

## [3.2.5] - 2026-03-26

### Cambiado

- Secciones de atajos y atajos globales unificadas en una sola sección
- Interfaz de configuración de atajos unificada para todos los tipos

### Corregido

- Se corrigió un problema en el que la ventana principal podía permanecer visible cuando la app pasaba a segundo plano
- Corregido el borde de resaltado que se recortaba por las esquinas redondeadas y el notch en pantallas integradas (ahora se dibuja debajo del área de la barra de menús)

## [3.2.4] - 2026-03-26

### Añadido

- Añadidos atajos para mover ventanas entre pantallas (principal, siguiente, anterior, elegir del menú, pantalla específica)

## [3.2.3] - 2026-03-25

### Añadido

- Se añadieron indicadores de flechas direccionales al botón y los elementos de menú "Mover a pantalla", mostrando visualmente la dirección de la pantalla de destino según la disposición física de las pantallas
- Cuando la ventana seleccionada se encuentra en otra pantalla, la superposición de cuadrícula muestra una flecha direccional y un icono de disposición de pantallas en el centro, guiando al usuario hacia la ubicación de su ventana

### Cambiado

- Ajustada la apariencia cuando hay una actualización disponible

## [3.2.2] - 2026-03-25

### Añadido

- Al seleccionar una ventana en la barra lateral, se muestra temporalmente en primer plano para facilitar su identificación; al cambiar a otra ventana o cancelar, se restaura el orden original
- La vista previa de redimensionamiento ahora muestra una barra de título con el icono de la aplicación y el título de la ventana, facilitando la identificación de la ventana que se está organizando

## [3.2.1] - 2026-03-25

### Corregido

- Corregido el problema donde la barra lateral no mostraba ventanas en entornos de múltiples pantallas porque el filtrado de espacios solo consideraba el espacio activo de una única pantalla

## [3.2.0] - 2026-03-25

### Añadido

- Cuando hay varios espacios de Mission Control, la barra lateral muestra solo las ventanas del espacio actual
- La superposición de cuadrícula ahora muestra una vista previa de ventana en miniatura con botones de semáforo, icono de la app y título de la ventana en la posición actual de la ventana de destino

### Cambiado

- La ocultación de la superposición es ahora más responsiva al aplicar diseños o traer ventanas al frente
- Las ventanas en modo de pantalla completa nativo de macOS ahora salen automáticamente de la pantalla completa antes de redimensionarse

## [3.1.1] - 2026-03-24

### Corregido

- Corregido que las miniaturas de fondos de pantalla del sistema se mostraran en mosaico en lugar de relleno
- Corregida la imagen incorrecta en fondos de pantalla dinámicos; añadido soporte de miniaturas para fondos de pantalla basados en proveedores Sequoia, Sonoma, Ventura, Monterey y Macintosh
- El texto de la barra de menú en la vista previa de la cuadrícula ahora se adapta al brillo del fondo de pantalla (negro en fondos claros, blanco en oscuros, como en macOS)

## [3.1.0] - 2026-03-24

### Cambiado

- Reemplazados los menús kebab (…) al pasar el ratón en la lista de ventanas por menús contextuales nativos de macOS (clic derecho)
- Añadidos botones de acción (Mover a pantalla, Cerrar/Salir, Ocultar otras apps) junto al campo de búsqueda de la barra lateral
- Las miniaturas de cuadrícula de los ajustes de diseño ahora reflejan la relación de aspecto del área utilizable de la pantalla (excluyendo la barra de menú y el Dock), adaptándose a la orientación vertical u horizontal.

### Corregido

- Corregido un problema donde el redimensionamiento de ventanas fallaba a veces al mover una ventana a otra pantalla (especialmente a un monitor vertical más alto), mediante la introducción de un mecanismo de reintento en movimientos entre pantallas

### Eliminado

- Eliminados los botones de menú kebab y de cierre que aparecían al pasar el ratón en las filas de la barra lateral (reemplazados por menús contextuales y barra de acciones)

## [3.0.1] - 2026-03-23

### Añadido

- Al traer una ventana al frente con Enter o doble clic, la ventana se mueve a la pantalla donde se encuentra el puntero del ratón si es diferente. Se reposiciona para ajustarse a la pantalla y solo se redimensiona si es necesario.

### Cambiado

- Rendimiento de visualización de la superposición mejorado en ~80% mediante agrupación/reutilización de controladores, carga diferida de la lista de ventanas y renderizado prioritario de la pantalla objetivo
- Se renombró la configuración interna de registro de depuración de `useAppleScriptResize` a `enableDebugLog` para reflejar mejor su propósito

### Corregido

- Se corrigió el redimensionamiento de ventanas que fallaba silenciosamente en la pantalla principal para algunas aplicaciones (p. ej., Chrome). Se aplica el mecanismo de reintento con rebote de las pantallas secundarias también a la pantalla principal
- Se corrigió que al hacer clic en el icono de la barra de menú con la superposición visible se abría la ventana principal en lugar de cerrar la superposición (mismo comportamiento que ESC)

## [3.0.0] - 2026-03-23

### Añadido

- Integración del SDK TelemetryDeck para análisis de uso respetuoso con la privacidad (apertura de superposición, aplicación de diseño, aplicación de preajuste, cambio de ajustes)
- Las ventanas de la barra lateral ahora se agrupan por pantalla y por aplicación; las apps con múltiples ventanas muestran un encabezado con las ventanas indentadas
- Los encabezados de pantalla en la barra lateral ahora tienen un menú con acciones para "Reunir ventanas" y "Mover ventanas a" para gestionar ventanas entre pantallas
- Menú del encabezado de aplicación con "Mover todas las ventanas a otra pantalla", "Ocultar otras" y "Salir"
- Menú de apps con una sola ventana con "Mover a otra pantalla", "Ocultar otras" y "Salir"
- Las pantallas vacías (sin ventanas) ahora se muestran en la barra lateral con su encabezado

### Cambiado

- El fondo de la cuadrícula ahora refleja con precisión la configuración de visualización del fondo de pantalla de macOS (rellenar, ajustar, estirar, centrar y mosaico), incluyendo la escala correcta del mosaico, la proporción de píxeles físicos para el modo centrado y el color de relleno para las áreas de letterbox
- La vista previa de la cuadrícula de diseño ahora muestra la barra de menú, el Dock y la muesca, ofreciendo una representación más precisa de la pantalla real

### Corregido

- Corregido un problema donde la ventana se movía a una posición inesperada después de redimensionar cuando ya estaba en la posición de destino. Evasión de la deduplicación AX mediante pre-desplazamiento
- Reducido el parpadeo al redimensionar en pantallas no principales. Primero se intenta redimensionar en el lugar; solo se recurre a la pantalla principal si falla completamente
- Al recurrir a la pantalla principal, la ventana ahora se coloca en el borde inferior (casi fuera de pantalla) en lugar de en la esquina superior izquierda, minimizando el parpadeo

## [2.2.0] - 2026-03-21

### Cambiado

- Las celdas de la cuadrícula no seleccionadas ahora son transparentes
- La relación de aspecto de la cuadrícula ahora coincide con el área visible de la pantalla (sin barra de menú ni Dock); si la cuadrícula sería demasiado alta, su ancho se reduce proporcionalmente para garantizar que al menos 4 presets sean visibles
- El fondo de la cuadrícula de diseño ahora muestra la imagen de escritorio (semitransparente, esquinas redondeadas)
- Las celdas seleccionadas con arrastre ahora son semitransparentes, mostrando la imagen de escritorio por debajo
- El resaltado al pasar el cursor sobre un preset en la cuadrícula ahora usa el mismo estilo que la selección con arrastre

### Añadido

- La barra lateral de lista de ventanas ahora se muestra en todas las pantallas en configuraciones de múltiples monitores, no solo en la pantalla objetivo
- El estado de la barra lateral (visibilidad, elemento seleccionado, texto de búsqueda) se sincroniza entre todas las ventanas de pantalla
- Registro de depuración de redimensionamiento opcional (`~/tiley.log`) (Ajustes > Depuración)

### Corregido

- Corregido un problema donde la colocación de ventanas usaba geometría de pantalla obsoleta cuando el Dock o la barra de menús se mostraban/ocultaban automáticamente mientras la superposición estaba abierta
- Corregido el redimensionamiento de ventanas fallando en pantallas no primarias en configuraciones de DPI mixto; la ventana se mueve temporalmente a la pantalla primaria para redimensionar y luego se coloca en la posición objetivo
- Corregida la posición no aplicada después del redimensionamiento cuando algunas apps revierten silenciosamente los cambios de posición (solución alternativa de deduplicación AX)
- Cuando el tamaño mínimo de ventana de una app impide el tamaño solicitado, la posición se recalcula para que la ventana permanezca dentro del área visible de la pantalla
- Eliminado el parpadeo visible de ventanas al cambiar ventanas objetivo entre pantallas; las ventanas ya no se recrean al cambiar de pantalla

## [2.1.0] - 2026-03-20

### Añadido

- Doble clic en una ventana de la barra lateral para traerla al frente y cerrar la cuadrícula de diseño
- Menú contextual (botón de puntos suspensivos) en las filas de ventanas de la barra lateral con tres acciones:
  - "Cerrar otras ventanas de [App]" — cierra otras ventanas de la misma app (solo se muestra cuando la app tiene múltiples ventanas)
  - "Salir de [App]" — cierra la aplicación
  - "Ocultar ventanas excepto [App]" — oculta todas las demás aplicaciones (equivalente a Cmd-H), muestra la app seleccionada si estaba oculta
- Las aplicaciones ocultas (Cmd-H) ahora aparecen en la barra lateral como entradas de marcador (solo nombre de la app) y se muestran con 50 % de opacidad
- Al seleccionar una app oculta (Enter, doble clic, redimensionar con cuadrícula/diseño) se muestra automáticamente y se opera sobre su ventana principal

## [2.0.3] - 2026-03-19

### Añadido

- Recordatorios suaves de actualización de Sparkle: cuando una comprobación en segundo plano encuentra una nueva versión, aparece un punto rojo en el icono de la barra de menús y etiquetas "Actualización disponible" junto al botón de engranaje y el botón "Buscar actualizaciones" en los ajustes
- Si el icono de la barra de menús está oculto, se muestra temporalmente con la insignia al detectar una actualización y se oculta de nuevo al finalizar la sesión

### Cambiado

- La ventana de ajustes se oculta cuando Sparkle encuentra una actualización (antes solo al iniciar la descarga) y se restaura al cancelar
- El título de la ventana de ajustes está ahora localizado en todos los idiomas soportados
- El número de versión se movió del título de ajustes a la sección de actualizaciones, junto al botón "Buscar actualizaciones"

## [2.0.2] - 2026-03-19

### Añadido

- Botón de cierre en las filas de la barra lateral de ventanas: al pasar el cursor sobre el nombre de una ventana aparece un botón × para cerrarla
- Ajuste "Cerrar la app al cerrar la última ventana" (Ajustes > Ventanas): cuando está activado (por defecto), cerrar la última ventana de una app cierra la app; cuando está desactivado, solo se cierra la ventana
- El tooltip del botón de cierre muestra el nombre de la ventana; cuando la acción cerrará la app, muestra el nombre de la app
- Atajo de teclado "/" para cerrar la ventana seleccionada (o cerrar la app si es la última ventana y el ajuste está activado)

## [2.0.1] - 2026-03-19

### Cambiado

- Panel de ajustes rediseñado con estilo Tahoe: secciones con fondo de cristal (Liquid Glass en macOS 26+), barra de herramientas compacta con botones de volver/salir, y filas agrupadas estilo iOS con controles en línea

## [2.0.0] - 2026-03-19

### Cambiado

- Se reemplazó el menú desplegable de ventana objetivo por un panel lateral con Liquid Glass (macOS Tahoe); incluye un campo de búsqueda con soporte completo de IME, navegación con teclas de flecha y Tab/Mayús+Tab, y Cmd+F para alternar la visibilidad

### Mejorado

- Las ventanas en el panel lateral se listan en orden Z (de adelante hacia atrás) en lugar de agruparse por aplicación
- Se filtraron las ventanas no estándar (paletas, barras de herramientas, etc.) de la lista de ventanas objetivo para mostrar solo ventanas de documento redimensionables

## [1.2.7] - 2026-03-18

### Mejorado

- La ventana principal se cierra automáticamente cuando Sparkle comienza a descargar una actualización

### Corregido

- Se eliminaron las costuras visibles en la vista previa de restricciones de redimensionamiento cuando se muestran simultáneamente regiones de desbordamiento (rojo) o insuficiencia (amarillo) en ambas direcciones

## [1.2.6] - 2026-03-18

### Corregido

- Al redimensionar una ventana en segundo plano de la misma aplicación mediante el ciclo con Tab, la ventana ahora se trae al frente si quedaría oculta detrás de otras ventanas de esa aplicación

## [1.2.5] - 2026-03-18

### Añadido

- Detección de restricciones de redimensionamiento de ventanas: detecta automáticamente la capacidad de redimensionamiento por eje mediante una verificación rápida de 3 niveles (no redimensionable → botón de pantalla completa → prueba de 1px como respaldo)
- La vista previa de diseño ahora muestra regiones rojas donde la ventana no puede expandirse y regiones amarillas donde no puede reducirse, proporcionando retroalimentación visual sobre las restricciones de tamaño antes de aplicar

## [1.2.4] - 2026-03-17

### Mejorado

- Interfaz de edición de preajustes de diseño refinada: botón de eliminar movido junto al botón de confirmar, botones de edición/acción colocados en una columna dedicada para evitar superposición con los atajos
- La selección de cuadrícula ahora es editable en modo de edición: arrastra sobre la cuadrícula para actualizar la posición del preajuste con vista previa en vivo y resaltado

## [1.2.3] - 2026-03-17

### Mejorado

- Ajuste de la interfaz de edición de preajustes de diseño: el botón de eliminar se muestra como superposición en la vista previa de la cuadrícula, con diálogo de confirmación, fondo opaco al pasar el ratón y estilo de botón uniforme

## [1.2.2] - 2026-03-17

### Cambiado

- Rediseño de la edición de preajustes de diseño para una experiencia de configuración más intuitiva

## [1.2.1] - 2026-03-17

### Correcciones

- Se corrigió el diálogo "Mover a Aplicaciones" que se mostraba incorrectamente en lugar de "Copiar" al iniciar desde un DMG descargado (Gatekeeper App Translocation impedía reconocer la ruta de la imagen de disco)

## [1.2.0] - 2026-03-17

### Añadido

- Cambio de ventana objetivo: pulsa Tab / Mayús+Tab mientras la cuadrícula esté visible para alternar entre las ventanas disponibles
- Menú desplegable de ventana objetivo: haz clic en el área de información del objetivo para seleccionar una ventana desde un menú emergente
- Tab y Mayús+Tab son ahora teclas reservadas y no se pueden asignar como atajos de diseño

## [1.1.8] - 2026-03-16

### Añadido

- Tras copiar desde un DMG, se ofrece expulsar la imagen de disco y mover el archivo DMG a la Papelera
- Detección de un DMG de Tiley montado al iniciar desde /Aplicaciones (por ejemplo, tras copiar manualmente en Finder) con opción de expulsar y mover a la Papelera

## [1.1.7] - 2026-03-16

### Cambiado

- Formato de distribución cambiado de zip a DMG con acceso directo a Aplicaciones y diseño de Finder personalizado (iconos grandes, ventana cuadrada)

### Correcciones

- Se corrigió que "Mover a Aplicaciones" fallaba con un error de volumen de solo lectura al iniciar la app desde un zip descargado sin moverla primero (Gatekeeper App Translocation)
- Se muestra el diálogo "Copiar a Aplicaciones" en lugar de "Mover" cuando la app se inicia desde una imagen de disco (DMG)

## [1.1.6] - 2026-03-16

### Correcciones

- Se corrigió que la ventana de ajustes requería dos activaciones para abrirse en configuraciones multipantalla (icono de barra de menú, Cmd+, y menú Tiley → Ajustes afectados)

## [1.1.5] - 2026-03-16

### Añadido

- Superposición multipantalla: la ventana de cuadrícula de diseño ahora aparece en todas las pantallas conectadas simultáneamente
- Mosaico entre pantallas: arrastra la cuadrícula o haz clic en un preset en una pantalla secundaria para colocar la ventana objetivo en esa pantalla
- La superposición de vista previa aparece en la pantalla donde se muestra la ventana del preset

### Correcciones

- Se corrigió que el diseño maximizado no llenaba toda la pantalla al hacer mosaico entre pantallas de diferentes tamaños
- Se corrigió que los atajos de teclado locales (teclas de flecha, teclas de acceso rápido de presets) no funcionaban tras la segunda activación de la superposición
- Se corrigió que solo algunas ventanas de superposición se cerraban al hacer clic en una ventana de app en segundo plano; ahora todas se cierran juntas
- Se corrigió que el resaltado de hover/selección de presets aparecía en todas las pantallas; ahora solo aparece en la pantalla donde está el cursor del ratón

## [1.1.4] - 2026-03-15

### Correcciones

- Se corrigió que el interruptor "Mostrar icono en Dock" no funcionaba: el icono del Dock no aparecía al activarlo, y al desactivarlo la ventana desaparecía
- Se evita que la app se cierre inesperadamente cuando se cierran todas las ventanas
- Se corrigió que el objetivo de ventana era Tiley al iniciar la app con doble clic; ahora se dirige correctamente a la ventana de la app activa anterior
- Se corrigió que la ventana principal aparecía al iniciar como elemento de inicio de sesión: la ventana ya no se abre en el arranque automático del sistema

## [1.1.3] - 2026-03-15

### Correcciones

- Se corrigió que la superposición de vista previa de cuadrícula a veces permanecía visible en pantalla, causando superposiciones duplicadas apiladas

## [1.1.2] - 2026-03-15

### Añadido

- Localización: español, alemán, francés, portugués (Brasil), ruso, italiano

## [1.1.1] - 2026-03-15

## [1.1.0] - 2026-03-15

### Añadido

- Soporte de modo oscuro: todos los elementos de la interfaz se adaptan automáticamente a la configuración de apariencia del sistema

### Cambiado

- La visualización de atajos ahora usa símbolos (⌃ ⌥ ⇧ ⌘ ← → ↑ ↓) en lugar de nombres de teclas en inglés

### Correcciones

- La ventana principal ahora se oculta automáticamente cuando Sparkle muestra el diálogo de actualización

## [1.0.1] - 2026-03-15

### Correcciones

- Se añadió la localización faltante para los tooltips de botones de añadir atajo ("Añadir atajo" / "Añadir atajo global")

## [1.0.0] - 2026-03-14

### Añadido

- Solicitud para mover la app a /Aplicaciones cuando se inicia desde otra ubicación
- Indicador global por atajo: cada atajo dentro de un preset de diseño ahora puede configurarse individualmente como global o local
- Botones de añadir separados para atajos regulares y globales, con tooltips popover instantáneos

### Cambiado

- Configuración de atajo global movida de nivel de preset a nivel de atajo
- Los presets existentes con el indicador global legacy a nivel de preset se migran automáticamente

## [0.9.0] - 2026-03-14

- Lanzamiento inicial

### Añadido

- Superposición de cuadrícula para mosaico de ventanas con tamaño de cuadrícula personalizable
- Atajo de teclado global (Mayús + Comando + Espacio) para activar la superposición
- Arrastrar sobre celdas de cuadrícula para definir la región de ventana objetivo
- Presets de diseño para guardar y restaurar disposiciones de ventanas
- Soporte multipantalla
- Opción de iniciar al iniciar sesión
- Localización: inglés, japonés, coreano, chino simplificado, chino tradicional
