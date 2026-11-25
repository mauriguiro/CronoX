# CHANGELOG - CronoX
Todos los cambios notables de este proyecto están documentados en este archivo.

---

## [1.1.0] - 2026-11-25

### 🚀 Nuevas Funcionalidades
* **Icono Oficial de la Aplicación:** Implementación del diseño seleccionado («La X Crono-Dinámica») generado en alta definición para todas las densidades de pantalla Android (`mdpi`, `hdpi`, `xhdpi`, `xxhdpi`, `xxxhdpi`, `assets/icon/ic_launcher.png`).
* **Nombre Oficial de Instalación:** Configuración del nombre `CronoX` tanto a nivel de aplicación como de actividad en `AndroidManifest.xml` y `strings.xml`.
* **Modo Claro / Modo Oscuro Completo:**
  * Selector dinámico en la barra superior con persistencia de preferencia en `SharedPreferences`.
  * Adaptación visual automática para todos los componentes: display digital, selectores de tiempo, tarjetas de ajuste, tabla de vueltas y barra de estado del sistema.
* **Firma Institucional:** Incorporación al pie de la aplicación de la leyenda requerida: `By CAELUM. Bussines group. Software / Labs`.
* **Contador de Reinicios Automáticos:**
  * Tarjeta visual informativa de ciclos en la pestaña de Cuenta Regresiva.
  * Conteo acumulativo dinámico cada vez que el temporizador llega a cero y reinicia ciclo.
  * Notificación en segundo plano con el número de reinicio activo (`#X`).
* **Auto-repetición con Respuesta Táctil (Sensor de cambio de número):**
  * Al mantener presionado cualquier botón de ajuste (+ / -), se activa repetición continua moderada (cada 90 ms) acompañada de vibración háptica en cada incremento/decremento.
  * Disponible en los ajustes de Cuenta Regresiva y en la configuración de tiempos personalizados del Cronómetro.
* **Medición por Días (>= 24 Horas):**
  * Soporte nativo para tiempos superiores a 24 horas tanto en el display digital (`01 DÍAS d 02 HOR : 15 MIN : 30 SEG`) como en el formateo de vueltas y notificaciones.
  * Inclusión del selector dedicado de `DÍAS` y traspaso automático de horas a días al superar 23h.
* **Selector y Personalización de Sonidos:**
  * Inclusión de tres tonos armónicos a 44.1 kHz: *Doble Bip Deportivo* (1760 Hz), *Chime Armónico Pro* y *Digital Clásico*.
  * Diálogo de configuración con botón de preescucha instantánea.
* **Comparativa de Ritmo en Vueltas:**
  * Cada vuelta registrada compara su tiempo contra el objetivo configurado, mostrando indicadores de rendimiento (`▲ Mejoró -X.Xs`, `▼ Superó +X.Xs` o `= Exacto`).

### 🛠️ Correcciones y Mejoras de Usabilidad
* **Ajuste de Minutos en Cuenta Regresiva:** Corrección de la validación previa para permitir fijar `0` minutos libremente (por ejemplo, tandas de 30 o 45 segundos).
* **Límites No Negativos:** Blindaje estricto en todos los campos temporales para impedir valores inferiores a cero (`< 0`).
* **Alineación Vertical de Leyendas:** Rediseño del visor digital donde cada dígito y su respectiva leyenda (`HOR`, `MIN`, `SEG`, `MS`) forman un bloque columnar unificado, eliminando desfasajes.
* **Solapamiento de Pestañas y Barra Superior:** Reubicación de la barra de pestañas fuera del AppBar para evitar superposiciones con los botones de acción en resoluciones pequeñas.
* **Disposición de Botones Inferiores:** Controles principales ("Iniciar", "Vuelta", "Reinicio") fijados al frente con prevención de saltos de línea y scroll independiente en la lista de registros.

---

## [1.0.0] - 2026-11-25

### ✨ Lanzamiento Inicial
* Aplicación desarrollada en Flutter para Android (`com.cronox.cronox`).
* Módulo de Cronómetro digital de alta precisión (~30 FPS) con registro de vueltas y frecuencias de bips periódicos (1 min, 5 min, etc.).
* Módulo de Cuenta Regresiva con alerta de proximidad sonora en los últimos 5 segundos (5, 4, 3, 2, tono largo en 0) y opción de reinicio continuo o parada en cero.
* Soporte para ejecución en segundo plano y pantalla bloqueada mediante Foreground Service y WakeLock.
