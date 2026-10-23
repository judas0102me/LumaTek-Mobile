# LumaTek Mobile

App móvil (Flutter) de LumaTek para monitorear invernaderos. Usa la misma API con JWT que el proyecto web [LumaTek-Web](../LumaTek-Web).

## Secciones

| Pestaña | Qué hace |
|---|---|
| Inicio | Resumen, lecturas actuales de cada invernadero y alertas recientes |
| Invernaderos | Crear, editar, activar y desactivar invernaderos → zonas → dispositivos → sensores; humedad del suelo de las últimas 24 h; riego manual y automático por zona o para todas las zonas |
| Alertas | Filtrar por estado, marcar como atendida o resuelta |
| Riego | Riegos en curso (finalizar o cancelar), recientes, iniciar un riego |
| Más | Historial con gráfica, reportes (con PDF), usuarios, configuración y **Mi suscripción** (solo administradores), cerrar sesión |

Login con correo y contraseña, registro, recuperación de contraseña e inicio de sesión con Google.

Lo que excede los límites del plan (`plan_restricted`) se marca como **"Restringido por el plan"**: se puede consultar pero no modificar ni regar. Las cuentas de **superadmin** ven un aviso para usar la versión web, donde está el panel de plataforma.

**Luma**, el asistente de LumaTek, está en el botón flotante de todas las pestañas: resume tus invernaderos, da consejos agronómicos y revisa fotos de posibles plagas (cámara o galería). Usa `POST /api/chat` del backend (contrato en `docs/chatbot.md` de LumaTek-Web). La conversación vive en memoria: se borra al cerrar sesión o la app. El backend necesita `ANTHROPIC_API_KEY` en su `.env`; sin ella, Luma responde "no disponible".

**Mi suscripción** (en Más) muestra el plan efectivo con sus límites, el periodo vigente, las renovaciones y las cotizaciones de Pro, y permite solicitar Pro (mensual o anual). Solo el propietario de la empresa puede verla, igual que en la web. Usa `GET /api/company/subscription` y `POST /api/company/pro/quotes` (contrato en `docs/subscription-api.md` de LumaTek-Web). Solicitar una cotización no activa Pro: se activa cuando un superadmin verifica el pago.

## Requisitos

- Flutter 3.44 o superior
- El backend de LumaTek-Web encendido
- Xcode (para iOS) y/o Android Studio (para Android)

> ⚠️ **No guardes este proyecto en una carpeta sincronizada con iCloud** (Escritorio o Documentos con iCloud activado).
> iCloud agrega atributos ocultos a los archivos y Xcode falla con
> `resource fork, Finder information, or similar detritus not allowed`.
> Usa, por ejemplo, `~/Developer/LumaTek-Mobile`.

## 1. Levantar el backend

En LumaTek-Web:

```bash
# Simulador de iOS o emulador de Android:
php artisan serve

# Celular físico (debe estar en la misma red Wi-Fi que la Mac):
php artisan serve --host=0.0.0.0
```

## 2. Ejecutar la app

```bash
flutter pub get
flutter run
```

La URL de la API se elige sola:

| Dónde corre la app | URL que usa |
|---|---|
| Simulador de iOS | `http://localhost:8000/api` |
| Emulador de Android | `http://10.0.2.2:8000/api` (el "localhost" de la Mac visto desde el emulador) |
| Celular físico | Hay que indicarla con la IP de la Mac |

Para un celular físico:

```bash
# Ver la IP de la Mac:
ipconfig getifaddr en0

flutter run --dart-define=API_URL=http://192.168.1.50:8000/api
```

## 3. Inicio de sesión con Google (opcional)

El botón **Continuar con Google** solo aparece si se pasa el ID de cliente web:

```bash
flutter run \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<GOOGLE_CLIENT_ID del .env de Laravel> \
  --dart-define=GOOGLE_IOS_CLIENT_ID=<ID de cliente de iOS>
```

Cómo funciona: la app obtiene un `id_token` con el inicio de sesión nativo de Google y lo envía a `POST /api/auth/google`. Laravel valida el token con Google y responde con el mismo JWT que el login normal. Si la cuenta es nueva, la app pide el nombre de la empresa (igual que en la web).

### Configuración en Google Cloud (proyecto LumaTek → Google Auth Platform → Clientes)

**iOS**
1. Crear cliente → tipo **iOS** → ID del paquete: `com.lumatek.lumatekMobile`.
2. Copiar el **ID de cliente de iOS** (se pasa en `GOOGLE_IOS_CLIENT_ID`).
3. En `ios/Runner/Info.plist` va el **esquema de URL invertido** que muestra Google
   (`com.googleusercontent.apps.XXXX`). Ya está configurado para el cliente iOS del proyecto
   (`604274570998-ff1qarrbj9cpkan0sogg68uaq4rd8hkf`); solo cámbialo si se crea otro cliente:

   ```xml
   <key>CFBundleURLTypes</key>
   <array>
     <dict>
       <key>CFBundleURLSchemes</key>
       <array>
         <string>com.googleusercontent.apps.XXXX</string>
       </array>
     </dict>
   </array>
   ```

**Android**
1. Obtener la huella SHA-1 de la llave de depuración (existe después del primer `flutter run` en Android):

   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore \
     -alias androiddebugkey -storepass android -keypass android | grep SHA1
   ```

2. Crear cliente → tipo **Android** → paquete `com.lumatek.lumatek_mobile` + la SHA-1.
3. No hay que copiar nada de este cliente: basta con que exista. La app usa el ID **web** (`GOOGLE_SERVER_CLIENT_ID`).

Cada integrante del equipo tiene su propia SHA-1, así que cada uno necesita su cliente de Android (o agregar su huella).

## Si usas Windows

La app funciona igual en Windows **para Android** (emulador o celular). **iOS solo se puede compilar y probar en una Mac** con Xcode.

**Requisitos:** Flutter, Android Studio (con un emulador creado en *Device Manager*) y Git for Windows. Verifica con `flutter doctor`.

**Backend:** levanta LumaTek-Web en tu máquina (`php artisan serve`). El emulador de Android lo encuentra solo en `http://10.0.2.2:8000/api`, igual que en Mac.

**Celular físico:** busca tu IP con `ipconfig` (línea *Dirección IPv4*), arranca el backend con `php artisan serve --host=0.0.0.0` y ejecuta:

```powershell
flutter run --dart-define=API_URL=http://192.168.1.50:8000/api
```

Si el celular no conecta, permite PHP en el Firewall de Windows (red privada).

**Inicio de sesión con Google en Android:**

1. Obtén la SHA-1 de tu llave de depuración (existe después del primer `flutter run` en Android):

   ```powershell
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -list -v `
     -keystore "$env:USERPROFILE\.android\debug.keystore" `
     -alias androiddebugkey -storepass android -keypass android | Select-String SHA1
   ```

2. Agrégala al cliente **Android** de Google Cloud (paquete `com.lumatek.lumatek_mobile`), como se explica arriba.
3. Ejecuta con el ID web (el de iOS no hace falta):

   ```powershell
   flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<GOOGLE_CLIENT_ID del .env de Laravel>
   ```

**Fines de línea:** el repositorio fija LF con `.gitattributes`, así que no hace falta configurar nada. Si al clonar ves archivos "modificados" sin haberlos tocado, ejecuta `git add --renormalize .` y revisa que el diff quede vacío.

## Estructura

```
lib/
  config.dart              URL de la API e IDs de Google (--dart-define)
  theme.dart               Colores de la marca y tema claro/oscuro
  core/
    api_client.dart        HTTP + JWT + manejo de errores de Laravel
    json.dart              Lectura segura del JSON (decimales como texto, fechas)
    formatters.dart        Fechas, números y etiquetas
  models/models.dart       Modelos de cada respuesta de la API
  services/
    auth_service.dart      Sesión (token en Keychain/Keystore), login, registro, Google
    lumatek_api.dart       Un método por cada endpoint
    luma_chat_controller.dart  Conversación con Luma (historial en memoria)
  widgets/                 Componentes compartidos
  screens/                 Pantallas
test/
  models_test.dart         Verifica los modelos con respuestas reales de la API (test/fixtures)
```

## Pruebas

```bash
flutter analyze
flutter test
```

Si cambia la forma de una respuesta en Laravel, actualiza el JSON correspondiente en `test/fixtures/` y el modelo.

## Problemas conocidos

- **`flutter build ios --simulator` falla con "does not contain architectures arm64 x86_64"**: es una incompatibilidad entre el `lipo` de Xcode reciente y Flutter 3.44. Usa `flutter run` (compila solo la arquitectura del simulador).
- **"No fue posible conectar con el servidor"**: revisa que `php artisan serve` esté corriendo y que la URL de la API sea la correcta para tu dispositivo (ver tabla de arriba).
- **Producción**: quita `usesCleartextTraffic` (Android) y `NSAllowsArbitraryLoads` (iOS) y usa `https`.
