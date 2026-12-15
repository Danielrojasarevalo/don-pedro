# Control de Negocio (Flutter + Firebase Firestore + PWA)

Aplicación multiplataforma en Flutter para controlar inventario, compras, ventas, alertas de stock mínimo, ciclos automáticos de 15 días y reportes descargables en PDF y Excel (todo en pesos colombianos - COP).

## Estructura del proyecto

- `lib/main.dart`: Inicio de la app, conexión a Firebase y barra de navegación principal.
- `lib/models/modelos.dart`: Modelos de `Producto`, `Compra`, `Venta` y `CicloQuincenal`.
- `lib/utils/formato.dart`: Formato de pesos colombianos (COP), cantidades, fechas y cálculo automático de ciclos de 15 días.
- `lib/services/firestore_service.dart`: Lectura en tiempo real y transacciones automáticas en Firestore (suma stock en compras, resta stock en ventas y permite editar/borrar ajustando el inventario).
- `lib/services/export_service.dart`: Exportación a PDF y Excel (`.xlsx`) de Total de gastos, Total de ventas y Total general.
- `lib/screens/`: Pantallas de Inicio, Productos, Compras, Ventas, Ciclos de 15 días e Historial.
- `lib/widgets/`: Formularios reutilizables y buscador de productos.
- `web/index.html` y `web/manifest.json`: Configuración PWA para instalar en iPhone desde Safari.
- `firestore.rules`: Reglas de seguridad para Firestore.

## Pasos rápidos de compilación

1. Completar archivos base de plataforma (una sola vez dentro de `control_negocio/`):
   ```bash
   flutter create . --platforms=android,web
   ```
2. Instalar paquetes:
   ```bash
   flutter pub get
   ```
3. Conectar tu proyecto Firebase:
   ```bash
   flutterfire configure
   ```
4. Compilar APK para Android:
   ```bash
   flutter build apk --release
   ```
   El archivo queda en `build/app/outputs/flutter-apk/app-release.apk`.
5. Compilar Web PWA para Cloudflare Pages:
   ```bash
   flutter build web --release
   ```
   La carpeta a subir a Cloudflare Pages es `build/web`.
