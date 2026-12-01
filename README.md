# Triaje Inteligente · APF3

Prototipo académico de **triaje asistido por inteligencia artificial** para el Servicio de Emergencia, desarrollado para el curso *Innovación y Transformación Digital*.

> **Datos ficticios.** El padrón simula la consulta a RENIEC y la historia clínica; el modelo usa pesos ilustrativos (no entrenados). **La decisión final siempre es del profesional de salud.**

## Qué incluye

- **Registro con validación estricta:** DNI con dígito verificador (rechaza `00000000`, secuencias y números inventados), carné de extranjería, pasaporte y pacientes sin documento (NN).
- **Evaluación del paciente:** historia clínica automática, motivo de consulta con PLN, 8 signos vitales con rangos imposibles y valores críticos.
- **Sugerencia explicable:** reglas de seguridad clínica + modelo de riesgo, con los motivos de cada sugerencia.
- **Verificación de identidad por adaptador:** hoy consulta un padrón simulado; en producción se cambia a RENIEC vía PIDE (convenio EsSalud) modificando un solo archivo, `lib/core/identidad.dart`.
- **Sala de espera aparte:** lista de trabajo del personal y una pantalla pública para monitor o televisor que solo muestra códigos de atención.
- **Botón de emergencia:** registro mínimo (sexo, edad aproximada y forma de llegada) que pasa directo a signos vitales.
- **Aviso al cambiar de paciente:** si el triaje actual no terminó, se elige entre terminarlo o dejarlo como pendiente.
- **Tablero de la jefatura:** indicadores H1–H4, cola ordenada con búsqueda A* y tópicos.
- **Auditoría:** eventos encadenados con SHA-256, verificables.

## Cómo ejecutarlo

Requisitos: Flutter instalado. En **Windows**, activa *Configuración → Sistema → Avanzado → Modo para desarrolladores*. Ubica el proyecto **fuera de OneDrive** (por ejemplo, `C:\Proyectos`).

```bash
git clone https://github.com/Apariciolitz/triaje-inteligente.git
cd triaje-inteligente

# 1. Genera las carpetas de Android, Web y Windows (solo la primera vez)
flutter create --org pe.edu.utp --project-name triaje_inteligente --platforms=android,web,windows .

flutter pub get
dart run flutter_launcher_icons        # 2. ícono de la app
dart run tool/preparar_android.dart    # 3. nombre visible y revisión de targetSdk
flutter test                           # 4. debe terminar en "All tests passed!"
flutter run -d chrome                  # 5. o `flutter run` con un emulador o celular
```

Si ya tenías el proyecto: `git pull`, luego `flutter pub get` y los pasos 2 a 5. Los datos guardados de la versión anterior se descartan solos (cambió la clave de almacenamiento).

## Publicación en Play Store

```bash
flutter build appbundle --release      # genera build/app/outputs/bundle/release/app-release.aab
```

Pendientes antes de subirlo (no incluidos en el repositorio):

- **Firma:** crear una llave de carga (`keytool`) y `android/key.properties`. Nunca subir la llave ni ese archivo a GitHub.
- **Identificador:** `pe.edu.utp.triaje_inteligente` no se puede cambiar después de publicar.
- **targetSdk 36:** Google Play lo exige para apps nuevas; el paso 3 lo revisa.
- **Ficha y políticas:** política de privacidad publicada (URL), formulario de seguridad de datos, clasificación de contenido y declaración de app de salud.
- **Acceso a la app:** declarar en Play Console los usuarios de prueba de abajo, porque la app requiere inicio de sesión.
- **Cuenta personal nueva:** prueba cerrada con al menos 12 testers durante 14 días seguidos antes de pedir acceso a producción.

## Usuarios de prueba (ficticios)

| Usuario | Contraseña | Rol |
|---|---|---|
| `enfermera1` | `Triaje2026!` | Enfermera de triaje |
| `medico.jefe` | `Jefe2026!` | Médico jefe de emergencia |

Las credenciales ya no se muestran en la pantalla de inicio de sesión.

### DNIs del padrón simulado

| DNI | Dígito | Caso |
|---|---|---|
| 45872316 | 3 | Adulta mayor con antecedentes |
| 70345128 | 0 | Adulto sin antecedentes |
| 41239870 | 5 | Adulta con antecedentes |
| 08765431 | 7 | Adulto mayor con antecedentes |
| 76019284 | 3 | Menor de edad |
| 47561209 | 0 | Seguro inactivo |
| 02948173 | 9 | Registrada como fallecida (se bloquea) |
| 72830461 | 3 | Adulto joven con antecedentes |
| 43176502 | 6 | Adulta sin antecedentes |
| 61034927 | 2 | Lactante |

Un DNI válido que no esté en el padrón (por ejemplo `42388604`, dígito `3`) abre el alta del paciente: se ingresan sus datos y queda guardado con su historia clínica, de modo que en la siguiente atención aparece al verificar el DNI, con sus atenciones previas; `00000000`, secuencias o un dígito incorrecto se rechazan antes de consultar.

## Estructura

```
lib/
  main.dart                arranque y tema (colores del PPT)
  core/datos.dart          prioridades (NTS 042), signos vitales, padrón ficticio, usuarios
  core/validadores.dart    reglas de validación de todos los campos
  core/modelo.dart         modelo de demostración, PLN y reglas de seguridad
  core/identidad.dart      adaptador de identidad: padrón simulado / RENIEC vía PIDE
  core/algoritmos.dart     A*, métricas, K-Means, silueta, SHA-256
  estado/                  entidades, estado de la app y persistencia local
  ui/                      pantallas: triaje, sala de espera, explicación, tablero, registro, validaciones
assets/icono/              ícono de la app (incluye versión 512 px para Play Store)
tool/                      script de preparación de Android
test/                      pruebas automáticas
prototipo-html/            versión web previa en un solo archivo (abrir index.html)
```

## Problemas frecuentes

| Mensaje | Solución |
|---|---|
| `Building with plugins requires symlink support` | Activar el Modo para desarrolladores de Windows |
| `Waiting for another flutter command to release the startup lock` | Esperar a que VS Code termine, o cerrarlo y volver a abrir |
| Aparece «Flutter Demo Home Page» | Se ejecutó en otra carpeta: la terminal debe estar en la carpeta que contiene `pubspec.yaml` |
| «El proceso no puede obtener acceso al archivo» | Mover el proyecto fuera de OneDrive |
