# Fjordheim

Organizador personal en forma de pueblo vikingo en 3D, hecho con [Three.js](https://threejs.org/).

- **Proyectos** → casas largas con escudos de su color.
- **Tareas** → piedras rúnicas (el color de las runas indica la prioridad; las vencidas laten).
- **Ideas** → barcos anclados en el fiordo.
- **Hábitos** → braseros en la plaza; la llama crece con la racha.
- **Recompensas** → puestos del mercado que compras con el oro que ganas cumpliendo.
- **Leif** → consejero junto a la hoguera: resume tu carga de trabajo, propone por dónde empezar, planifica la semana, recuerda lo que le cuentas de ti y hace lluvias de ideas contigo.

## Funciones

- Organizador con vistas Hoy, Semana, Matriz (Eisenhower), Hábitos, Todas, Proyectos, Ideas, Mercado, Hechas y Saga (estadísticas).
- Etiquetas de contexto (`@casa`, `@trabajo`) con filtro.
- Mercado de recompensas: ganas oro con tareas, hábitos y enfoque y lo canjeas por premios (`recompensa: cine 60`).
- «Mi pueblo»: nombre del pueblo, cómo te llama Leif, su carácter (cercano, sabio, épico, directo), clima, luz y construcciones que se desbloquean por nivel (mercado, estatua de Odín, drakkar, arco de runas, Yggdrasil, faro).
- Mundo vivo e interactivo: aldeanos con nombre que te hablan de tus cosas, perro, gallinas, ovejas, ciervos, gaviotas y peces que saltan; la torre abre el modo enfoque, el muelle tus ideas, el mercado tus recompensas, etc.
- Añadido rápido en lenguaje natural: `Pagar el alquiler el viernes alta 30min #mudanza`, `Gimnasio cada lunes 1h`, `hábito: leer 20 minutos`, `idea: …`, `proyecto: …`, `recompensa: … 40`, `@etiqueta`.
- Tareas que se repiten (diaria, laborables, semanal, mensual), subtareas y botón «Mañana» para posponer.
- Modo enfoque (15, 25 o 50 minutos) con registro de minutos.
- Nivel y renombre al completar tareas, hábitos y sesiones de enfoque; panel de misiones y minimapa.
- Ciclo de día, atardecer y noche con aurora boreal; la nieve y la niebla aumentan con tu carga de trabajo.
- Música y sonido ambiente generados en el navegador; voz de Leif con síntesis de voz.

## Uso

Es una sola página: abre `index.html` en un navegador moderno (Chrome, Edge o Firefox) o sírvela con cualquier servidor estático, por ejemplo:

```bash
python3 -m http.server 8000
```

y entra en <http://localhost:8000>.

Fuera de claude.ai los datos se guardan en el `localStorage` del navegador y Leif funciona en modo sencillo (sin IA y sin dictado). Dentro de claude.ai, como artifact, guarda los datos en tu cuenta, Leif usa IA y puedes hablarle por voz.

## Teclas

- `N`: añadir rápido
- `V`: hablar con Leif (cuando el dictado está disponible)
- `Esc`: cerrar paneles
