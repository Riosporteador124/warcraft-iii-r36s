<h1 align="center">Warcraft III</h1>
<p align="center"><strong>Port por Dani · R36S</strong><br>PC · ≈ 38,9 FPS estimados</p>
<p align="center">
  <a href="https://github.com/Riosporteador124/warcraft-iii-r36s/releases/tag/r36s-2026-12-23"><img src="warcraft-iii.webp" width="760" alt="Dani Warforge III"></a>
</p>
<p align="center">
  <a href="https://github.com/Riosporteador124/warcraft-iii-r36s/releases/download/r36s-2026-12-23/warcraft-iii-r36s.zip"><img src="https://img.shields.io/badge/Descargar_port-ZIP-c81f35?style=for-the-badge" alt="Descargar port en ZIP"></a>
  <a href="https://riosporteador124.github.io/ports-by-dani/#ports"><img src="https://img.shields.io/badge/Ports_by_Dani-Catálogo-24292f?style=for-the-badge" alt="Catálogo de Ports by Dani"></a>
</p>
<p align="center"><a href="#instalación">Instalación</a> · <a href="#controles">Controles</a> · <a href="#si-no-arranca">Ayuda</a> · <a href="https://github.com/Riosporteador124/warcraft-iii-r36s/releases/tag/r36s-2026-12-23">Ver release</a></p>

**Sistemas compatibles según Dani** · dArkOSClone · ArkOSClone · dArkOSRE · dArkOSEN · DavOS

ZIP · 24,6 MiB · [SHA-256](SHA256SUMS.txt)

> Necesitas **tu propia copia original de Warcraft III clásico para Windows 1.27b (1.27.1.7085)**. El port de Dani incluye el motor y sus bibliotecas. Los datos del juego, mapas y vídeos los aportas tú.

## Código del port

[Explorar el código en GitHub](src/) · [Warcraft III.sh](src/Warcraft%20III.sh)

El lanzador comprueba los archivos de la instalación de PC. También puedes revisar la configuración de gráficos, memoria y bibliotecas.

- [memory-session.sh](src/warcraft3/compat/memory-session.sh)
- [native-graphics.sh](src/warcraft3/compat/native-graphics.sh)
- [portcompat.sh](src/warcraft3/compat/portcompat.sh)
- [portlibs.sh](src/warcraft3/compat/portlibs.sh)
- [port_clocks.py](src/warcraft3/port_clocks.py)

La carpeta `src/` reúne los archivos de código disponibles en el paquete de distribución. Es una publicación parcial. Faltan componentes para recompilar el port completo desde cero. Para jugar, descarga el ZIP de [Releases](https://github.com/Riosporteador124/warcraft-iii-r36s/releases/latest) y usa tu propia copia del juego.

## Compatibilidad y compra

**Sistemas compatibles** · dArkOSRE, dArkOSClone, dArkOSEN y ArkOSClone.

Adquiere [Warcraft III en Battle.net](https://shop.battle.net/product/warcraft-3-reforged).

**Versión requerida para el port** · Warcraft III clásico para Windows 1.27b (1.27.1.7085).

## Instalación

1. Descarga el ZIP indicado arriba desde **Assets** en Releases. Extrae el contenido en la carpeta `ports/` de la microSD. Deben quedar juntos `Warcraft III.sh` y `warcraft3/`.
2. Dentro de `ports/warcraft3/`, crea `gamedata/` si no existe. Copia allí los archivos de tu instalación de PC según la tabla.
3. Expulsa la microSD de forma segura, insértala con la consola apagada y abre **Ports → Warcraft III**.

| Dentro de `ports/warcraft3/gamedata/` | Para qué sirve |
| --- | --- |
| `war3.mpq` y `War3Patch.mpq` | Base obligatoria de Reign of Chaos |
| `War3x.mpq` y `War3xlocal.mpq` | Añade ambos para The Frozen Throne |
| `Maps/` completa | Mapas de escaramuza y partidas personalizadas, incluidos .w3m y .w3x |
| `Movies/` completa | Cinemáticas opcionales |

Las campañas están en los MPQ. Al detectar los dos archivos de la expansión, el lanzador inicia **The Frozen Throne**. Para alternar con **Reign of Chaos**, pulsa **A** sobre la lupa a la derecha de «Un jugador» en el menú principal.

## Controles

| Mando | Acción |
| --- | --- |
| Cruceta o stick izquierdo | Navegar por los menús o mover la cámara en partida |
| A | Confirmar o seleccionar. Mantén para selección circular y pulsa dos veces para seleccionar unidades visibles del mismo tipo |
| X | Dar la orden adecuada al objetivo, como moverse, atacar o recolectar |
| Y | Abrir el menú radial. Elige con el stick izquierdo, confirma con A, cambia de página con R2 y cierra con B |
| B o Select | Volver u omitir una cinemática |
| R1 / L1 | Seleccionar todas las unidades visibles / recorrer retratos o producción |
| L2 + cruceta | Seleccionar héroes F1–F4 |
| R2 + cruceta | Recuperar un grupo. Mantén para asignarlo o pulsa dos veces para centrarlo |
| Stick derecho vertical / R3 | Desplazar listas o cambiar zoom / restablecer zoom en partida |
| Start / Start + R2 | Abrir el menú de partida / localizar un trabajador libre |
| Start + arriba / abajo | Guardado rápido / carga rápida |
| L3 / Select + Start | Mostrar u ocultar FPS / salir |

Encontrarás la lista completa de controles en la carpeta `warcraft3/`.

## Cómo se hizo el port

El ejecutable Linux ARM64 `openwarcraft3` usa [OpenRealm de corepunch](https://github.com/corepunch/open-realm/tree/35fef8151db6fe82729cedb6ff93df2fa29033bc) como base. El motor lee los MPQ de tu instalación y el lanzador elige la edición. El control por mando adapta la selección de unidades, las órdenes y la construcción a una consola sin ratón.

- **SDL2, EGL y OpenGL ES 3** gestionan entrada, ventana y gráficos. La adaptación carga retratos 3D cuando hacen falta y actualiza los objetos visibles al despejar la niebla de guerra.
- **FFmpeg** decodifica las cinemáticas. Los diálogos se procesan en un hilo separado para que la carga de voces no interrumpa el juego.
- **PortCompat** localiza los archivos y selecciona bibliotecas según el sistema. Los scripts gestionan memoria y frecuencias durante la sesión y restauran los ajustes al salir. Se puede desactivar el perfil de rendimiento con `WC3_MAX_PROFILE=0`.

El ZIP contiene los avisos `warcraft3/LICENSE` (MIT) y `COPYING.LGPLv2.1`, además del manifiesto de integridad.

## Rendimiento documentado

Mediciones del paquete en RK3326 a 720 × 720 con sombras. Son mediciones por escena.

| Escena | FPS | Mediana |
| --- | ---: | ---: |
| Islas del Eco, exploración | 29,2–49,0 | 44,0 |
| Human01, Reign of Chaos | 25,6–45,5 | 39,0 |
| La Fundación de Durotar, The Frozen Throne | 33,7–50,5 | 38,9 |
| Cinemáticas IntroX y HumanOp | 55–60 | — |

Quedan por validar las misiones avanzadas de campaña.

## Si no arranca

Comprueba que exista `ports/warcraft3/gamedata/war3.mpq` y que el parche sea de la misma edición. Si faltan mapas personalizados, revisa la carpeta `Maps/`. Conserva `warcraft3/state/` al actualizar y consulta `warcraft3/log.txt` para diagnosticar el inicio.

## Créditos y licencias

Port para Linux ARM por **Dani**. Los derechos del juego y sus recursos corresponden a sus autores. Cada componente de terceros conserva su licencia. Consulta los avisos incluidos en la descarga.
