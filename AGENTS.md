# AGENTS.md — Kosmonaut (Godot 4.x)

## 1. Visión General del Proyecto
**Kosmonaut** es un juego de exploración, minería y supervivencia en el espacio estilo *Terraria* en **2.5D pixel art**.
- **Motor:** Godot 4.x (GDScript).
- **Lógica del mundo:** Estrictamente **2D** (coordenadas `Vector2i(x, y)` divididas en chunks).
- **Renderizado visual:** **2.5D** en el plano `Z = 0` usando cámara ortográfica, bloques 3D (`BoxMesh` / `MultiMeshInstance3D`) y post-procesado de baja resolución con filtro *Nearest*.

---

## 2. Arquitectura de Carpetas (Obligatoria)
Respeta estrictamente esta separación de responsabilidades:

- `res://autoload/` → Singletons globales mínimos:
  - `GameManager.gd`: Estado global (`MENU`, `PLAYING`, `PAUSED`).
  - `EventBus.gd`: Señales globales para desacoplar sistemas.
  - `BlockRegistry.gd`: Registro data-driven (`id -> BlockData`).
- `res://data/` → Recursos puros (`.tres` y clases `Resource`):
  - `blocks/`: `BlockData.gd` y sus instancias `.tres`.
  - `items/`: `ItemData.gd` y sus instancias `.tres`.
- `res://core/` → Lógica pura en GDScript (sin nodos visuales ni `SceneTree` cuando sea posible):
  - `grid/`: Estructura de datos de chunks 2D (`Vector2i -> int`).
  - `world_gen/`: Generación procedural (asteroides, cuevas, minerales).
- `res://scenes/` → Escenas modulares independientes:
  - `main/`: `Main.tscn` (orquestador raíz: UI + Mundo + Iluminación).
  - `world/`: `WorldManager.tscn`, `ChunkRenderer.tscn` (traduce el grid 2D a 2.5D).
  - `player/`: `Player.tscn` (físicas en plano XY con `Z = 0` bloqueado).
  - `entities/`: Drops, drones, enemigos.
  - `ui/`: `HUD.tscn`, `Hotbar.tscn`, `Inventory.tscn`, `PauseMenu.tscn`.
- `res://shaders/` → Shaders de pixelado, dithering y efectos atmosféricos.
- `res://assets/` → Placeholders por ahora; modelos `.glb` y texturas pixeladas (`128x128`, filtro *Nearest*) después.

---

## 3. Reglas de Código (GDScript Godot 4.x)
1. **Tipado estático estricto:** Todas las variables, parámetros y retornos deben llevar tipo explícito (`var speed: float = 8.0`, `func get_block(pos: Vector2i) -> int:`).
2. **Sintaxis moderna de Godot 4:** Usar `@export`, `@onready`, `signal.emit()`, `await`. Prohibida sintaxis obsoleta de Godot 3 (`export`, `yield`, `emit_signal`).
3. **Desacoplamiento por señales:** Prohibido usar rutas frágiles como `get_parent().get_parent().get_node(...)`. Usa señales locales hacia arriba y `EventBus.gd` entre sistemas distintos.
4. **Data-Driven:** Nunca hardcodees propiedades de bloques o ítems con `if id == 1` gigantes. Toda definición debe leerse desde `BlockRegistry` / archivos `.tres`.
5. **Movimiento 2.5D:** El jugador y las entidades se mueven únicamente en los ejes **X** e **Y**. La posición en **Z** debe mantenerse fija en `0.0` (o bloqueada por eje en `CharacterBody3D`).

---

## 4. Política de Assets (Placeholder-First)
Mientras no existan assets finales en `res://assets/`:
- Usa primitivas nativas de Godot (`BoxMesh`, `CapsuleMesh`, `StandardMaterial3D` con colores sólidos y contrastados).
- No inventes rutas a archivos `.glb` o `.png` que no existan.
- Prioriza siempre que la mecánica sea jugable y testeable antes que la parte estética.

---

## 5. Flujo de Trabajo para el Agente
- Antes de crear un sistema nuevo, verifica si ya existe en `core/`, `data/` o `autoload/`.
- Mantén los scripts pequeños y con una sola responsabilidad.
- Si necesitas una señal nueva para comunicar sistemas, agrégala primero en `autoload/EventBus.gd` y documéntala brevemente.
- Al terminar una tarea, resume en 3 líneas qué archivos se crearon/modificaron y cómo probar el resultado en el editor.