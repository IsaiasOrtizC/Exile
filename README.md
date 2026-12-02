# Exile

Abriste la puerta de la muralla para salvar a trece civiles. En el edicto que ordena tu destierro, alguien cambió una palabra. Ahora dice «traidores».

**Exile** es un prototipo de RPG de acción medieval desarrollado en **Godot y GDScript** para Windows y Android. El combate se juega en tiempo real, con cámara elevada en 3D. En la campaña asciendes desde la puerta del destierro hasta el Tribunal del Umbral. En el camino eliges cartas de mejora y reúnes testimonios para decidir qué hacer con el juez que firmó tu condena.

[La campaña](#la-campaña) · [Controles](#controles) · [Cooperativo](#cooperativo-para-dos) · [Cómo camina Aracne](#cómo-camina-aracne) · [Diseño técnico](#diseño-técnico)

## La campaña

Entra en **Personaje** para elegir linaje, clase y apariencia. Pulsa **Jugar** para empezar el ascenso. Las cuatro salas son la puerta del destierro, el archivo de los sellos, el mercado de las cenizas y el Tribunal del Umbral. Tendrás que esquivar flechas, salir del alcance de los hechizos y encontrar el momento para cargar la espada. Acércate al edicto y habla con Inés y Tomás para reconstruir lo que ocurrió.

Al despejar cada una de las tres primeras salas, eliges **una de tres cartas**. El catálogo tiene 21 mejoras, incluidas cartas propias de cada clase y linaje. *Pies ligeros* aumenta la velocidad de movimiento un 18 %. *Cuarto corte* añade un golpe al torbellino del berserker. En la última sala te enfrentas a Aldren y a su reflejo antes de decidir entre venganza y redención.

## Crea tu personaje

Puedes combinar cualquiera de los cinco linajes con las tres clases. El vestuario guarda la apariencia de cada linaje, incluidos cuerpo, cabello, barba y colores de piel y ropa.

| Linaje | Ventaja en la campaña |
| --- | --- |
| Aracne | Lanza un hilo hacia una pared y se impulsa hasta el punto de anclaje. |
| Humano | Una vez por partida puede cambiar una de las tres cartas ofrecidas. |
| Elfo | Una esquiva en el último instante permite volver a esquivar de inmediato. |
| Enano | Empieza con dos puntos adicionales de vida máxima. |
| Goblin | Inflige un punto adicional de daño con los golpes cargados. |

La clase determina la técnica que activas en combate. El **guerrero** usa *Embestida* para atravesar una formación con el escudo. El **berserker** puede desplazarse mientras reparte los tres cortes de *Torbellino*. El **arcanista** dispara una *Lanza astral* que atraviesa a los enemigos en línea.

## Controles

| Acción | Windows |
| --- | --- |
| Moverse | WASD o flechas |
| Apuntar | Mover el ratón |
| Alternar la mira fija | Clic derecho |
| Golpe rápido o cargado | Clic izquierdo para un golpe rápido. Mantener y soltar para cargarlo. |
| Esquivar | Espacio |
| Usar la técnica de clase | Q |
| Lanzar el hilo de Aracne | E al apuntar a una pared |
| Interactuar | F |
| Consultar estadísticas | Mantener Tab |
| Abrir el menú de pausa | Esc |

En Android aparecen una palanca virtual y botones táctiles para atacar, esquivar y usar habilidades. Durante el combate puedes consultar el daño de cada golpe y ver sobre el personaje cuánto falta para recuperar una habilidad.

## Cooperativo para dos

**Cooperativo** abre una misión de una sala. Cada jugador entra con su personaje, los dos luchan contra el mismo arquero y cada uno elige su propia carta al vencer. El PC del anfitrión mantiene la partida abierta. Durante el combate, abrir el menú personal permite que el compañero siga jugando.

1. Ambos jugadores abren la misma versión del juego. En la misma Wi-Fi, el anfitrión entra en **Cooperativo**, selecciona su red y pulsa **Crear sala**.
2. El anfitrión pulsa **Copiar invitación** y envía el código al otro jugador.
3. El segundo jugador abre **Cooperativo**, pega el código y pulsa **Unirse**.

Para jugar desde casas distintas, ambos pueden conectar sus dispositivos a Tailscale. El anfitrión comparte su PC con el otro jugador y selecciona la dirección de **Red privada** al crear la sala. La invitación de Exile se usa después de aceptar el acceso al PC. [Guía para compartir un equipo en Tailscale](https://tailscale.com/docs/features/sharing).

## Abrir el proyecto en Godot

1. Desde el gestor de proyectos de **Godot 4.7.2**, pulsa **Importar** y selecciona [project.godot](project.godot).
2. Espera a que Godot importe los modelos y el audio. Pulsa **F5** para iniciar el juego completo desde el menú o **F6** para probar la escena abierta.
3. Para generar un ejecutable o un APK, instala las plantillas de exportación de la misma versión del motor. En **Proyecto → Exportar**, selecciona **Windows Desktop** o **Android** y elige una ruta de salida en tu equipo. La exportación de Android requiere configurar el JDK y el SDK de Android en Godot.

## Cómo camina Aracne

![Aracne camina de lado, cambia de dirección y recoge las patas al impulsarse hacia un pilar](docs/aracne-en-movimiento.gif)

Al girar Aracne, fíjate en las patas exteriores. El cuerpo cambia de orientación mientras varias puntas permanecen en el mismo sitio. Las patas que quedan más lejos de su posición de reposo levantan el pie y buscan un apoyo nuevo. La referencia para esta marcha fue la demo de cinemática inversa de **MeroVinggen**. [Godot Spider Procedural Animation en GitHub](https://github.com/MeroVinggen/Godot-Spider-Procedural-Animation).

En Exile, la marcha se resuelve sobre el suelo plano de las arenas. Cada una de las ocho patas tiene tres nodos articulados —cadera, rodilla y punta— y guarda el punto del mundo donde quedó plantada. El movimiento se calcula en tres pasos.

1. **Decidir qué patas levantar.** Las patas forman dos grupos alternos de cuatro. En cada actualización se compara el apoyo de cada pata con el punto que ocuparía debajo del cuerpo en su postura de reposo. Cuando la mayor separación del grupo supera 0,22 unidades 3D, ese grupo puede dar un paso. Así, al girar sin avanzar, el propio giro también puede desencadenar una pisada.
2. **Elegir dónde pisar.** El destino incorpora unos 80 ms de avance estimado a partir del desplazamiento del cuerpo. La punta recorre el paso en 105 ms y describe un arco cuya altura depende de la distancia. Mientras tanto, el otro grupo conserva sus apoyos.
3. **Doblar las articulaciones.** A partir de la longitud de los dos segmentos y la posición deseada de la punta, el juego calcula dónde colocar la rodilla. Primero limita el objetivo al alcance físico de la pata y después gira cadera y rodilla mediante cuaterniones. Esta técnica de calcular las rotaciones a partir de la posición final del pie se llama *cinemática inversa*. [Implementación de la marcha](actors/spider_stride.gd).

**El hilo cambia la pose de las ocho patas.** Al pulsar E, la cámara proyecta un rayo desde la mira. El juego descarta primero las piezas del escenario cuyos límites quedan fuera del rayo y después comprueba los triángulos de las candidatas. Esto permite apuntar a un pilar y también hace que un tejado delante del muro oculte ese punto de anclaje. Con un impacto válido, Aracne dedica 0,10 s al lanzamiento, entre 0,10 y 0,49 s al tirón según la distancia y 0,13 s al aterrizaje. Durante ese tiempo, las patas se recogen y se abren con el movimiento del cuerpo. Al recuperar el control, la marcha toma nuevos apoyos. [Selección de paredes](rooms/wall_picker.gd) · [Controlador y poses de Aracne](actors/exile.gd).

## Diseño técnico

### Un plano de combate para una escena 3D

El combate usa coordenadas lógicas sobre un plano de referencia de 1000 × 660. El escenario, los modelos y las luces viven en 3D. La conversión al suelo XZ aplica una escala de 0,04 unidades 3D por unidad horizontal y compensa la inclinación de 48° de la vista elevada. Así, el alcance de una espada se puede ajustar con una distancia en el plano y dibujar su arco sobre el suelo, aunque el juego se muestre a 1920 × 1080. [Conversión entre el plano y el mundo 3D](rooms/battle_plane.gd).

La cámara proyecta tres puntos conocidos del suelo para alinear los indicadores 2D con la escena. Al activar la mira fija, el movimiento se orienta según el giro de la cámara, de modo que avanzar sigue llevando al personaje hacia donde mira el jugador. En el combate contra Aldren y su reflejo, la vista elevada calcula un encuadre que incluye las posiciones de los jefes y amplía el campo visible cuando se separan. [Seguimiento y encuadre](rooms/ascension_camera.gd).

### Del clic al impacto

Pulsar el botón inicia la carga. Soltarlo deja el golpe pendiente para la actualización de física, que comprueba la recuperación y el estado de la esquiva antes de resolverlo. El umbral base de un golpe cargado es de 0,33 s. Un golpe rápido alcanza 67 unidades del plano y uno cargado alcanza 86 antes de aplicar las cartas. Para acertar también cuenta la dirección hacia el objetivo. Por eso un enemigo al lado del personaje puede quedar fuera del tajo rápido y entrar en el arco más amplio del golpe cargado.

Las técnicas comprueban el contacto de formas distintas. *Embestida* sigue el borde del escudo entre su posición anterior y la actual. *Lanza astral* comprueba todo el tramo recorrido por la punta en cada actualización, de modo que puede atravesar varias figuras en línea. Ambas recuerdan a quién han alcanzado. *Torbellino* vacía ese registro al empezar cada corte, lo que permite golpear de nuevo al mismo enemigo si sigue dentro del radio. [Técnicas de las tres clases](actors/profession.gd).

### Cómo se coordinan los dos jefes

Aldren y su reflejo comparten tres ataques —barrido, salto y carga— y cada uno conoce el estado del otro. Aproximadamente cada 0,19 s, cada jefe evalúa la distancia a su compañero, quién está más cerca del jugador y hacia dónde intenta escapar. Si ambos ocupan el mismo espacio, uno puede ceder terreno. Si el otro ya presiona de frente, puede buscar el flanco.

Antes de preparar un ataque, cada jefe comprueba si su compañero está levantando el arma, cargando o terminando un impacto. También tiene en cuenta la distancia al jugador. Por ejemplo, si toca un barrido y el objetivo está demasiado lejos, puede convertirlo en un salto. El jugador puede aprovechar el aviso para salir de la zona de caída, pero debe vigilar dónde se ha colocado el segundo jefe. [Lógica del combate del tribunal](actors/ash_judge.gd).

### Cómo se reparten las cartas

El catálogo contiene **13 cartas comunes, 5 de linaje y 3 de clase**. Para un personaje concreto, el reparto parte de las 13 comunes más la carta de su linaje y la de su clase. Elimina los efectos ya elegidos, mezcla las opciones y prioriza familias diferentes hasta completar tres cartas. En la primera recompensa reserva un espacio para la carta del linaje y en la segunda para la de clase, siempre que siga disponible. Las tres posiciones se mezclan al final.

Por ejemplo, una Aracne berserker puede recibir *Seda veloz* al despejar la primera sala y *Cuarto corte* en la siguiente. Elegir la primera cambia la recarga de la telaraña a un segundo. Elegir la segunda modifica el número de impactos reales del torbellino. La interfaz usa los datos del mismo catálogo para mostrar cuánto cambia la estadística antes de confirmar la elección. [Catálogo de efectos](actors/card_catalog.gd) · [Reparto, aplicación y comparación de mejoras](actors/upgrades.gd).

### Qué viaja por la red

El cooperativo utiliza ENet sobre UDP en el puerto **29472**. Al unirse, el invitado envía el código de la sala, el linaje, la clase y las opciones de apariencia. El anfitrión comprueba esos datos y crea la versión del segundo personaje que participará en su simulación. Desde ese momento calcula el daño, controla al arquero y valida las cartas elegidas.

| Datos | Envío | Motivo |
| --- | --- | --- |
| Movimiento y dirección de la mira | Del invitado al anfitrión, unas 30 veces por segundo, por un canal ordenado sin reenvío. | Si se pierde una actualización, la siguiente ya contiene la dirección más reciente. |
| Posiciones, poses, vida y flechas | Del anfitrión al invitado, unas 20 veces por segundo, por otro canal ordenado sin reenvío. | Una misma actualización permite reconstruir lo que está pasando con los dos héroes y el arquero. |
| Inicio y fin de un golpe, habilidades, cartas y resultado | Mensajes fiables cuando ocurre cada acción. | Perder la orden de soltar un golpe o confirmar una carta dejaría la partida en un estado distinto para cada jugador. |

El invitado mueve su personaje en cuanto recibe la entrada local. Al llegar una actualización del anfitrión, estima la posición usando la última velocidad durante un máximo de 0,10 s. Corrige las diferencias pequeñas de forma gradual y ajusta de inmediato las superiores a 110 unidades del plano de combate. El prototipo se probó con dos instancias en el mismo PC, desde la invitación hasta la elección de cartas. Quedan pendientes las pruebas entre dos redes domésticas y en un teléfono Android físico. [Sesión cooperativa](online/session.gd) · [Sincronización de posiciones y poses](online/replica.gd).

## Cómo está organizado

| Carpeta | Contenido |
| --- | --- |
| [rooms/](rooms/) | Escenarios, cámara, encuentros y decisiones del tribunal. La escena principal es [lower_gate.tscn](rooms/lower_gate.tscn). |
| [actors/](actors/) | Modelos, animación, linajes, técnicas y [catálogo de cartas](actors/card_catalog.gd). |
| [ui/](ui/) | Vestuario, interfaz de combate, cartas y controles táctiles. |
| [online/](online/) | Sala por invitación y sincronización mediante ENet. El anfitrión calcula los impactos y reparte las cartas. |
| [audio/](audio/) | Música, ambiente, pasos y efectos de combate. |

Los archivos de créditos identifican las fuentes del audio y las referencias utilizadas para los rostros. [Créditos de audio](audio/Fuentes.txt) · [Referencias de personajes](actors/Fuentes.txt).
