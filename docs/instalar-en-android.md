# Instalar Gainzware en un teléfono Android

Guía para generar el APK release, firmarlo e instalarlo. Decisiones en el ADR 0010.

## Antes de nada: dos reglas que protegen tus datos

1. **La llave de firma es para siempre.** Android solo acepta una actualización si viene firmada con la misma llave que la versión instalada. Si pierdes la llave (o su contraseña), para instalar una versión nueva tendrás que desinstalar, y **desinstalar borra la base cifrada y su llave del Keystore**. Guarda una copia del archivo `.jks` y de la contraseña fuera de la Mac (gestor de contraseñas y una memoria USB).
2. **Exporta un respaldo antes de cada actualización** (Ajustes › Exportar). Es la red de seguridad si algo sale mal.

## 1. Crear la llave de firma (una sola vez)

Lo haces tú en la terminal, porque te pedirá una contraseña. Así la contraseña no pasa por Claude ni queda en el historial.

```bash
mkdir -p ~/.gainzware-keys && chmod 700 ~/.gainzware-keys
```

```bash
"$HOME/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool" -genkeypair -v -keystore ~/.gainzware-keys/gainzware-release.jks -storetype PKCS12 -keyalg RSA -keysize 4096 -validity 10000 -alias gainzware
```

- Te pide una contraseña (mínimo 6 caracteres) y unos datos de nombre y país: puedes dejar los datos en blanco con Enter.
- Con el formato PKCS12, la contraseña de la llave es la misma que la del almacén.
- `keytool` de `/usr/bin` no sirve en esta Mac (no hay Java del sistema): usa el de Android Studio, como arriba.

## 2. Crear `android/key.properties`

Ese archivo **no se versiona** (está en `android/.gitignore`). Contenido:

```properties
storeFile=~/.gainzware-keys/gainzware-release.jks
storePassword=LA_CONTRASEÑA
keyAlias=gainzware
keyPassword=LA_CONTRASEÑA
```

Después protégelo para que solo tu usuario pueda leerlo:

```bash
chmod 600 android/key.properties
```

Sin este archivo, `flutter build apk --release` falla a propósito: un APK firmado con la llave de depuración no se podría actualizar después sin borrar los datos.

## 3. Compilar

```bash
flutter clean
```

```bash
flutter pub get
```

```bash
flutter analyze
```

```bash
flutter test
```

```bash
flutter build apk --release --split-per-abi
```

- `--split-per-abi` genera un APK por tipo de procesador. El Motorola Edge 60 Fusion es **arm64**: usa `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (~55 MB, frente a ~127 MB del APK universal).
- **Versión:** sale de `version:` en `pubspec.yaml` (`1.0.0+1`). Antes de cada actualización sube el número de después del `+` (`1.0.1+2`): Android rechaza instalar un `versionCode` menor.

## 4. Instalar

### A. Teléfono con depuración USB (adb)

Solo en un teléfono donde **tú** puedas activar las Opciones de desarrollador.

```bash
~/Library/Android/sdk/platform-tools/adb devices
```

```bash
~/Library/Android/sdk/platform-tools/adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

`-r` reinstala conservando los datos. Si da `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, la versión instalada tiene otra firma. **No desinstales sin exportar antes un respaldo.**

### B. El Motorola (administrado por un tercero): sin adb

Las Opciones de desarrollador están bloqueadas por el administrador, así que **adb no es posible en ese teléfono y no hay que intentar saltarse el bloqueo** (CLAUDE.md). La vía normal de usuario es instalar el archivo:

1. Lleva `app-arm64-v8a-release.apk` al teléfono. La vía sin cable es **GitHub Releases** (repo privado `Gainzware`), explicada abajo. También sirve el cable en modo "Transferencia de archivos".
2. Ábrelo con la app Archivos (o desde las descargas del navegador).
3. Si Android pregunta, permite "Instalar apps desconocidas" **solo para esa app**, y vuelve a desactivarlo al terminar.
4. **Si ese ajuste aparece gris o bloqueado por la organización**, la política del administrador lo prohíbe: para ahí. Las opciones legítimas son pedir permiso al administrador o usar otro teléfono Android tuyo.

#### Publicar el APK en GitHub Releases

El APK se compila **en la Mac** y solo se sube el archivo ya firmado. La llave `.jks` y `key.properties` nunca van a GitHub (ni como secreto de Actions): si se filtran, otro podría firmar una "actualización" de tu app.

Antes de cada versión sube `version:` en `pubspec.yaml` y compila (paso 3). Luego, con la misma versión en la etiqueta:

```bash
gh release create v1.0.0 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk --title "Gainzware 1.0.0" --notes "Primera versión release."
```

En el teléfono: abre `github.com/1k3rd3v3/Gainzware/releases` en el navegador con tu sesión de GitHub iniciada (el repo es privado), descarga el APK de la última versión e instálalo. Android pedirá "Instalar apps desconocidas" para el navegador: aplica la regla del punto 4.

Ten en cuenta que en un teléfono administrado el administrador puede ver qué apps tienes instaladas y borrarlo a distancia. Tus datos dentro de Gainzware van cifrados, y para el borrado remoto está el respaldo exportado.

## 5. Comprobación tras instalar

- [ ] El ícono (mancuerna verde sobre negro) y el nombre "Gainzware" aparecen en el cajón de apps.
- [ ] Abre sin destello blanco y llega a Hoy. Ciérrala del todo y vuelve a abrirla: tus datos siguen ahí.
- [ ] **Cámara:** en una sesión, toca la cámara de un ejercicio → Android pide permiso → la imagen y el conteo aparecen.
- [ ] **Voz:** con la cámara, al encuadrarte dice "Serie 1 de…". Si avisa que falta la voz en español: Ajustes del teléfono › Accesibilidad › Texto a voz › instala español.
- [ ] **Notificaciones:** Ajustes › Aviso los días de entrenar → acepta el permiso. Comprueba en Ajustes del teléfono › Apps › Gainzware › Notificaciones que está activo.
- [ ] **Huella o PIN:** Progreso › Medidas y fotos pide desbloqueo. Si el teléfono no tiene bloqueo de pantalla, la app lo explica.
- [ ] **Health Connect:** Ajustes › Conectar → concede sueño, pulso y peso.
- [ ] **Código de barras:** + › Comida › Escanear.
- [ ] **Respaldo:** Ajustes › Exportar → se abre el diálogo de compartir.
- [ ] Ajustes del teléfono › Apps › Gainzware › Permisos: solo Cámara, Notificaciones y los de salud que hayas concedido. Ni ubicación ni almacenamiento.
- [ ] Usa la app 10 minutos (una sesión con cámara incluida) sin que se cierre sola. Mide aquí los fps reales de la visión (criterio de éxito ≥ 20 fps).

Si se cierra sola en un teléfono con adb, el error aparece con:

```bash
~/Library/Android/sdk/platform-tools/adb logcat -s AndroidRuntime:E flutter:E
```

En el Motorola no hay logcat. Anota qué hacías justo antes del cierre y repítelo en el emulador.
