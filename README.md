# Fjordheim

Organizador personal en forma de pueblo vikingo en 3D, hecho con [Three.js](https://threejs.org/). El pueblo se llama **FarToTheWest**.

- **Proyectos** → casas largas con escudos de su color.
- **Tareas** → piedras rúnicas (el color de las runas indica la prioridad; las vencidas laten).
- **Ideas** → barcos anclados en el fiordo.
- **Hábitos** → braseros en la plaza; la llama crece con la racha.
- **Recompensas** → puestos del mercado que compras con el oro que ganas cumpliendo.
- **Leif** → consejero junto a la hoguera: resume tu carga de trabajo, propone por dónde empezar, planifica la semana, recuerda lo que le cuentas de ti y hace lluvias de ideas contigo.

## Funciones

- **Tiempo y hora reales de Madrid**: el cielo, la luz (amanecer, día, atardecer, noche) y el clima (despejado, nubes, niebla, lluvia, nieve, tormenta) siguen a Madrid en directo. La previsión horaria viene de [Open-Meteo](https://open-meteo.com/) (`clima.py`).
- **Viajes en drakkar**: desde la carta de navegación zarpas a Vinland, Islandia, Jotunheim o Myrkviðr, cada tierra con su paisaje. Puedes asentar un proyecto grande en otra tierra para trabajar en él allí, o viajar solo para cambiar de aires.
- Interfaz limpia: barra con Añadir, Organizador, Viajar y Más; Leif plegado hasta que le llamas.
- **Mi casa**: tu propia vivienda junto a la muralla oeste. Elige entre cabaña de troncos, casa larga, casa de turba, salón del jarl o torre de piedra (algunas se desbloquean por nivel); cambia tejado (paja, tejas, hierba, pizarra), madera, color y emblema, y decora el jardín con 17 objetos (barriles, huerto, pozo, colmenas, tótem, oso tallado…) tocando sus huecos.
- **Gráficos**: casas largas con muros curvos, tejado arqueado y dragones tallados; drakkars con casco de tablas, remos, escudos y mascarón; pinos por pisos y árboles frondosos que se mecen con el viento; hierba, rocas y montañas con crestas; texturas con relieve.
- **Cada tierra es distinta**: relieve propio (colinas suaves en Vinland, terrazas de lava en Islandia, picos gigantes en Jotunheim, lomas boscosas en Myrkviðr), árboles, tejados y monumentos propios (géiseres, columnas de basalto y fuentes termales; ruinas y la cabeza de un gigante helado; árboles ancestrales y un círculo de piedras rúnicas).
- Organizador con vistas Hoy, Semana, Matriz (Eisenhower), Hábitos, Todas, Proyectos, Ideas, Mercado, Hechas y Saga (estadísticas).
- Etiquetas de contexto (`@casa`, `@trabajo`) con filtro.
- Mercado de recompensas: ganas oro con tareas, hábitos y enfoque y lo canjeas por premios (`recompensa: cine 60`).
- «Mi pueblo»: nombre del pueblo, cómo te llama Leif, su carácter (cercano, sabio, épico, directo), clima, luz y construcciones que se desbloquean por nivel (mercado, estatua de Odín, drakkar, arco de runas, Yggdrasil, faro).
- Mundo vivo e interactivo: aldeanos con nombre que te hablan de tus cosas, perro, gallinas, ovejas, ciervos, gaviotas y peces que saltan; la torre abre el modo enfoque, el muelle tus ideas, el mercado tus recompensas, etc.
- Añadido rápido en lenguaje natural: `Pagar el alquiler el viernes alta 30min #mudanza`, `Gimnasio cada lunes 1h`, `hábito: leer 20 minutos`, `idea: …`, `proyecto: …`, `recompensa: … 40`, `@etiqueta`.
- Tareas que se repiten (diaria, laborables, semanal, mensual), subtareas y botón «Mañana» para posponer.
- Modo enfoque (15, 25 o 50 minutos) con registro de minutos.
- Nivel y renombre al completar tareas, hábitos y sesiones de enfoque; panel de misiones y minimapa.
- Aurora boreal de noche; si eliges el clima «según carga», la nieve y la niebla aumentan con tu trabajo.
- Música y sonido ambiente generados en el navegador; voz de Leif con síntesis de voz.

## App nativa (Mac, Windows y Linux)

FarToTheWest es una app nativa hecha con el motor de juegos [Godot](https://godotengine.org) (carpeta `app/`):

- **Mundo 3D de verdad:** luz y sombras en tiempo real, niebla volumétrica, agua con olas y reflejos, cielo con nubes, estrellas y aurora, fuego con chispas y humo, bosque y hierba que se mueven con el viento, nieve y lluvia según el tiempo real de Madrid, y día y noche según la hora de Madrid.
- **Base de datos SQLite** en tu equipo (`fartothewest.db`) con proyectos, tareas, ideas, hábitos, ajustes, recuerdos y conversación de Leif.
- **Leif habla y escucha:** voz con las voces del sistema (en Mac, por ejemplo, Jorge o Diego) y micro (mantén pulsado el botón o la tecla `V`). Tu voz se transcribe en tu propio equipo con [whisper.cpp](https://github.com/ggml-org/whisper.cpp), sin internet. La primera vez descarga el programa y el modelo de voz (unos 150 MB).
- **Muchas más conversaciones:** por dónde empezar, plan del día y de la semana, carga de trabajo, ánimo, mitos nórdicos, refranes, chistes, lluvia de ideas, crear, completar o posponer cosas hablando, y memoria de lo que le cuentas. Con una clave de la API de Claude en «Mi pueblo», Leif piensa con IA.

### Descargar

En **[Releases](https://github.com/klo55jhn-prog/Fjordheim/releases/latest)**:

- Mac: `FarToTheWest-x.y.z-Mac.zip`. Descomprime y arrastra la app a Aplicaciones. Como no está firmada por Apple, la primera vez: clic derecho → Abrir (o Ajustes del Sistema → Privacidad y seguridad → Abrir igualmente).
- Windows: `FarToTheWest-x.y.z-Windows.zip`. Descomprime y abre `FarToTheWest.exe`.
- Linux: `FarToTheWest-x.y.z-Linux.tar.gz`.

### Se actualiza sola

El ejecutable es pequeño y estable (`app/boot/`). Todo lo demás (mundo, organizador, Leif) va en un **paquete de contenido** que GitHub Actions publica en la release `contenido` con cada cambio en `app/`. Al abrirse, la app comprueba si hay un paquete nuevo, lo descarga y lo carga. Nunca hace falta reinstalar, salvo si cambia el propio arranque.

### Pedir cambios desde la app

En «Mi pueblo» → **Pedir un cambio** describes lo que quieres. Se abre una petición (issue con la etiqueta `mejora`) en este repositorio; una tarea programada la aplica, la sube a `main` y cierra la petición. La app la recibe sola al abrirse.

### Datos

- «Mi pueblo» → **Exportar copia** / **Importar**. Puedes importar la copia exportada desde la versión web o de claude.ai.
- Leif solo piensa con IA si pones tu clave de Claude; se guarda únicamente en tu equipo.

### Desarrollo

```bash
godot --path app                         # abrir el proyecto (Godot 4.8)
godot --headless --path app --export-pack "Paquete" ../build/fartothewest.pck
```

Workflows: `.github/workflows/godot.yml` (paquete de contenido e instaladores) y `.github/workflows/whisper.yml` (programa de transcripción).

## Versión web (index.html)

La primera versión sigue disponible como una sola página: abre `index.html` en un navegador moderno o sírvela con `python3 -m http.server 8000`. Dentro de claude.ai, como artifact, guarda los datos en tu cuenta, Leif usa IA y puedes hablarle por voz.

## Teclas

- `N`: añadir rápido
- `V`: hablar con Leif (cuando el dictado está disponible)
- `Esc`: cerrar paneles
