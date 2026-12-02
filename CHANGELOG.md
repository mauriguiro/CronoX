# CHANGELOG - CronoX
Todos los cambios notables de este proyecto están documentados en este archivo.

---

## [1.3.0] - 2026-12-02

### 🔊 Rediseño Completo de Alertas Sonoras
* **Sonidos Más Potentes y Prolongados:** Regeneración de todos los archivos de audio a 44.1 kHz con envolventes sostenidas (430–630 ms), armónicos de alta claridad en parlantes móviles, normalización a pico alto y saturación suave para mayor volumen percibido sin distorsión.
* **Catálogo Actualizado (4 tonos seleccionables):**
  * **Doble Pulso Pro (Recomendado):** Dos tonos musicales sostenidos (`Do → Sol`, 453 ms).
  * **Campana Deportiva:** Doble campanada brillante y resonante (628 ms).
  * **Bip Digital Potente:** Doble bip digital firme estilo cronómetro deportivo (438 ms).
  * **Alerta Triple (Máxima Potencia):** Nueva opción con tres pulsos ascendentes (578 ms) diseñada para entornos ruidosos o el bolsillo.
* **Cuenta Regresiva Reforzada:** Mejora de potencia y claridad en el bip de proximidad (`223 ms`) y en el acorde final sostenido (`1.05 s`).

### 🎛️ Mejoras en el Cronómetro
* **Interruptor ON/OFF para Aviso Sonoro Periódico:** Incorporación de switch de activación/desactivación con estado visible y persistencia en `SharedPreferences`, recordando el último intervalo seleccionado.
* **Acceso Directo a "Personalizado" sin Scroll Horizontal:** Eliminación del desplazamiento horizontal y de la opción redundante "Sin bip"; las frecuencias rápidas (`30s`, `1 min`, `2 min`, `5 min`) se distribuyen en una fila uniforme con el botón **Personalizado** siempre visible debajo.

### 🎨 Optimización Visual y Contraste
* **"Alerta de proximidad a 0" en Una Sola Línea:** Reemplazo de `SwitchListTile` por filas compactas ajustables para evitar saltos de línea no deseados.
* **Espaciado Compacto y Equilibrado:** Optimización de márgenes, cajones numéricos, pestañas superiores y botones de control en Cuenta Regresiva y Cronómetro, eliminando el espacio doble cuando el temporizador está corriendo.
* **Contraste en Modo Claro:** Corrección del contraste en los botones deshabilitados (**Reinicio** y **Vuelta**) y mejora de legibilidad en el botón **Vuelta** activo en modo claro y oscuro.

---

## [1.2.0] - 2026-11-25

### 🔊 Audio y Sonido Multimedia
* **Canal Multimedia Dedicado:** Configuración del reproductor sonoro en modo Multimedia (`AndroidUsageType.media` y `AndroidContentType.music`). Las alertas y bips ahora responden al control de volumen multimedia del teléfono y al deslizador de la app, sin requerir subir el volumen de herramientas o sonidos del sistema.

### 🎨 Refinamiento y Limpieza de Interfaz
* **Configuración de Tiempo Despejada:** Retiro de los botones de incremento rápido (+1, +5, etc.) en la Cuenta Regresiva para una estética más limpia y concisa.
* **Título Unificado:** Reemplazo de títulos anteriores por "Configuración de tiempo" en una única línea sin saltos de texto innecesarios.
* **Tarjeta de Reinicios Automáticos Minimalista:** Rediseño del cajón para mostrar exclusivamente el título "Reinicios automáticos" y el contador de ciclos activo (`# X`).
* **Switches Simplificados:** Retiro de subtítulos y leyendas explicativas secundarias; renombrado exacto a "Alerta de proximidad a 0".
* **Barra Superior Optimizada:** Eliminación del botón superior de pantalla encendida para mantener la barra superior ligera y enfocada.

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
