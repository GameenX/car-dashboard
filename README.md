# Car Dashboard

App de iOS (SwiftUI) que usa el GPS del iPhone como tablero digital para el auto, en horizontal.

## Qué muestra

- **Velocidad** en km/h, con velocímetro de 0 a 180 que se pone rojo al pasar el límite.
- **Límite de la vía**: tócalo para elegirlo (30–150 km/h); se guarda entre sesiones.
- **Aceleración** en m/s² (barra hacia la derecha al acelerar, hacia la izquierda al frenar).
- **Rumbo** con brújula y punto cardinal (Norte, Nordeste…).
- **Hora y fecha**.
- **Estado del GPS** y su precisión (±m).
- **Mapa** que sigue al auto con el norte hacia donde vas y la ruta recorrida. Se oculta con «Ocultar mapa».
- **Distancia, altitud, velocidad máxima y promedio** del viaje. Mantén pulsado el panel para reiniciar el viaje.

La pantalla no se apaga mientras la app está abierta.

## Compilar

Requiere Xcode 15 o posterior (iOS 17+) y [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
```

```bash
xcodegen generate
```

```bash
open CarDashboard.xcodeproj
```

Para instalarla en tu iPhone desde Xcode, elige tu equipo en *Signing & Capabilities*.

## .ipa automático

Cada `push` ejecuta el workflow **Build IPA** (`.github/workflows/build-ipa.yml`), que genera el proyecto, compila en Release y sube `CarDashboard.ipa` como artefacto del run (pestaña *Actions* → el run → *Artifacts*).

El `.ipa` **no está firmado**: para instalarlo hay que firmarlo, por ejemplo con AltStore, Sideloadly o tu propio certificado de desarrollador.

## Tipografías

Big Shoulders Display y Barlow Semi Condensed, bajo la SIL Open Font License (ver `licenses/`).
