# EXILE

**EXILE** es un prototipo de videojuego de acción y combate en tercera dimensión, desarrollado con Godot.

En esta experiencia encarnas a un guerrero desterrado que regresa a la ciudad para enfrentarse al tribunal que alteró su condena. A lo largo del ascenso por la Muralla Baja tendrás que combatir a sus guardianes, descubrir testimonios y decidir el destino de Aldren.

> Este repositorio contiene el proyecto fuente de Godot. El juego se encuentra en etapa de prototipo.

## Características

- Combate de acción con ataques rápidos y cargados.
- Esquivas para evitar los ataques enemigos.
- Tres linajes seleccionables: **Aracne**, **Humano** y **Elfo**, cada uno con una característica propia.
- Dos ritmos de juego: **Clásico** y **Asalto**.
- Mejoras que se eligen durante la partida.
- Diferentes tipos de enemigos y un enfrentamiento contra un jefe.
- Escenarios conectados por una historia con testimonios y decisiones.
- Efectos de sonido y música.

## Historia

Fuiste condenado al destierro después de que el tribunal modificara un registro. La acusación afirma que abriste una puerta para dejar pasar a traidores, aunque el documento original hablaba de civiles.

Tu regreso comienza en la Muralla Baja. En el camino encontrarás pruebas y testimonios que revelan lo ocurrido, hasta llegar al Tribunal del Umbral, donde te espera Aldren.

Al final podrás decidir entre entregarlo a juicio o cumplir tu venganza.

## Linajes


| **Linaje** | **Característica** |
|---|---|
| [Aracne](<documents/Cartas de Razas — Exile Prototype.pdf>) | Puede utilizar un hilo de anclaje para impulsarse hacia una pared. |
| [Humano](<documents/Cartas de Razas — Exile Prototype.pdf>) | Puede cambiar una de las tres cartas de mejora una vez por partida. |
| [Elfo](<documents/Cartas de Razas — Exile Prototype.pdf>) | Puede recuperar la esquiva al realizar una esquiva de último instante. |

[Consultar cartas completas de los linajes](<documents/Cartas de Razas — Exile Prototype.pdf>)

## Controles

| Acción | Control |
|---|---|
| Moverse | `W`, `A`, `S`, `D` o flechas |
| Esquivar | `Espacio` |
| Interactuar | `F` |
| Usar el hilo de anclaje (Aracne) | `E` |
| Atacar | Mantener y soltar clic izquierdo |
| Alternar cámara al hombro / bloqueo de apuntado | Clic derecho |
| Música | `M` |

## Requisitos

- Godot **4.7**.
- Windows para ejecutar la versión exportada para Windows.
- Para abrir y editar el proyecto, descarga Godot 4.7 desde el sitio oficial.

## Ejecutar el proyecto desde Godot

1. Clona o descarga este repositorio.
2. Abre Godot 4.7.
3. En el gestor de proyectos, selecciona **Importar**.
4. Busca la carpeta del proyecto y selecciona el archivo `project.godot`.
5. Importa y abre el proyecto.
6. Ejecuta el juego con `F6` o `F5` (escena principal).

La escena principal configurada es `rooms/lower_gate.tscn`.

## Descargar el juego

Las versiones ejecutables se publicarán en la sección **Releases** de este repositorio.

1. Entra en [Releases](../../releases).
2. Abre la versión que quieras descargar.
3. Descarga el archivo de Windows adjunto.
4. Si se distribuye como ZIP, extrae su contenido en una carpeta y ejecuta el archivo `.exe`.

## Estructura del proyecto

```text
ExilePrototype/
├── actors/   # Personajes, enemigos, equipo y lógica de combate
├── audio/    # Efectos de sonido y lógica de audio
├── rooms/    # Escenarios, cámaras y elementos del mundo
├── ui/       # Menús e interfaz de combate
└── project.godot
```

## Desarrollo

Proyecto desarrollado con **Godot Engine 4.7**, utilizando GDScript y recursos 3D, shaders y audio.

## Estado

**Prototipo en desarrollo.** Las mecánicas, el contenido y las características pueden cambiar entre versiones.

---

*EXILE — Prototype*
