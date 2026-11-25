# CronoX v1.0 - Cronómetro y Cuenta Regresiva Profesional

**CronoX** es una aplicación deportiva y de cronometraje de precisión desarrollada con Flutter, optimizada especialmente para correr y actividades largas donde el celular puede estar bloqueado o con la pantalla apagada en el bolsillo.

---

## 🚀 Características Principales

### ⏱️ 1. Pestaña de Cronómetro
- **Display Digital con Jerarquía Visual**:
  - Horas y Minutos en tamaño superior destacado.
  - Segundos en tamaño medio.
  - Centésimas / Milisegundos en tamaño sutil de alta precisión (~30 FPS).
- **Aviso Sonoro por Frecuencia**:
  - Selector de bips periódicos: *Sin bip, Cada 30 seg, Cada 1 min, Cada 2 min, Cada 5 min, Cada 10 min*.
  - Emite un bip limpio al alcanzar cada intervalo exacto como referencia de ritmo o tiempo transcurrido.
- **Marcador y Comparador de Vueltas (Laps / Segmentos)**:
  - Registro enumerado con un toque (#1, #2, #3...).
  - Desglose de tiempo de vuelta y tiempo acumulado general.
  - Identificación automática de la vuelta más rápida (verde) y la más lenta (rojo) para comparar rendimiento.
  - Almacenamiento local persistente entre sesiones.
- **Controles**:
  - Botón de *Reinicio (Reset)*.
  - Botón de *Vuelta (Lap)*.
  - Botón de *Iniciar / Pausar / Continuar*.

---

### ⏳ 2. Pestaña de Cuenta Regresiva
- **Ajuste Intuitivo**:
  - Configuración exacta en Horas : Minutos : Segundos.
  - Botones de ajuste rápido (+1m, +5m, +10m, +30m).
- **Opciones Configurables**:
  - **Reinicio Automático**: Permite alternar entre detenerse en cero o volver a iniciar el ciclo inmediatamente en bucle.
  - **Alerta de Proximidad**: Emite un bip cada segundo en los últimos 5 segundos (5 bip, 4 bip, 3 bip, 2 bip) y culmina con un **bip largo y sostenido** al alcanzar el cero.
- **Controles**:
  - Botón de *Reinicio*.
  - Botón de *Iniciar / Pausar / Continuar*.

---

### 📱 3. Segundo Plano y Pantalla Bloqueada (Android)
- **Foreground Service**:
  - La app sigue corriendo con el procesador activo y los temporizadores sincronizados aunque apagues la pantalla o guardes el celular en el bolsillo.
  - Muestra una notificación en vivo con el tiempo actual y estado.
- **Audio Nativo de Alta Prioridad**:
  - Configurado con audio focus y canal de asistencia/sonificación para que los bips suenen incluso si estás escuchando música con auriculares.
- **Modo Wakelock**:
  - Botón en la barra superior para alternar entre *Pantalla siempre encendida* (ideal para soporte o cinta de correr) y *Modo normal* para ahorrar batería.

---

## 🛠️ Cómo compilar y probar

### Para probar en Android conectado por USB:
```bash
flutter run
```

### Para generar el instalador APK:
```bash
flutter build apk --release
```
El archivo `.apk` se generará en `build/app/outputs/flutter-apk/app-release.apk` listo para instalar en cualquier teléfono Android.
