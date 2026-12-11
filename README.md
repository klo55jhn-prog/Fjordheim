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

## App de escritorio (Windows, Mac y Linux)

Descarga el instalador de la última versión en **[Releases](https://github.com/klo55jhn-prog/Fjordheim/releases/latest)**:

- Windows: `FarToTheWest-Setup-x.y.z.exe`
- Mac: `FarToTheWest-x.y.z-arm64.dmg` (Apple Silicon) o `-x64.dmg` (Intel). La app no está firmada: la primera vez, clic derecho → Abrir.
- Linux: `FarToTheWest-x.y.z.AppImage`

### Se actualiza sola

La app es una carcasa ligera (Electron, carpeta `desktop/`) que, al abrirse y cada 15 minutos, descarga el `index.html` más reciente de este repositorio. Cada cambio subido a `main` llega a la app sin reinstalar nada: si está abierta, aparece el aviso «Hay una versión nueva de tu pueblo · Actualizar ahora». Sin internet usa la última versión guardada. La propia carcasa también se actualiza sola en Windows y Linux.

### Pedir cambios desde la app

En **Más → Pedir un cambio** (o en «Mi pueblo») describes lo que quieres. Se abre una petición (issue con la etiqueta `mejora`) en este repositorio; una tarea programada la aplica, la sube a `main` y cierra la petición. La app la recibe sola.

### Datos y Leif

- Los datos se guardan en el equipo. En «Mi pueblo» puedes **exportar** e **importar** una copia (JSON), por ejemplo para pasar tu pueblo de claude.ai a la app.
- El tiempo de Madrid se descarga directamente de Open-Meteo.
- Leif responde en modo sencillo; si pegas una clave de la API de Claude en «Mi pueblo», piensa con IA (la clave se guarda solo en ese equipo).

### Compilar

```bash
cd desktop
npm ci
npm start          # probar
npm run dist       # crear el instalador en desktop/dist
```

Para publicar una versión nueva de la carcasa: cambia `version` en `desktop/package.json` y sube una etiqueta `vX.Y.Z`. GitHub Actions (`.github/workflows/app.yml`) compila para Windows, Mac y Linux y publica la release.

## En el navegador

También es una sola página: abre `index.html` en un navegador moderno o sírvela con `python3 -m http.server 8000`. Dentro de claude.ai, como artifact, guarda los datos en tu cuenta, Leif usa IA y puedes hablarle por voz.

## Teclas

- `N`: añadir rápido
- `V`: hablar con Leif (cuando el dictado está disponible)
- `Esc`: cerrar paneles
