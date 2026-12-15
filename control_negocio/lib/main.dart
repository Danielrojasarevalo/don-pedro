import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'firebase_options.dart';
import 'models/modelos.dart';
import 'screens/compras_screen.dart';
import 'screens/home_screen.dart';
import 'screens/inversion_screen.dart';
import 'screens/productos_screen.dart';
import 'screens/resumen_historial_screen.dart';
import 'screens/ventas_screen.dart';
import 'services/firestore_service.dart';
import 'widgets/efectos_visuales.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? errorFirebase;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    try {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
      );
    } catch (_) {
      // En algunos navegadores la persistencia puede no estar disponible.
    }
  } catch (e) {
    errorFirebase = e.toString();
  }

  runApp(ControlNegocioApp(errorFirebase: errorFirebase));
}

class ControlNegocioApp extends StatelessWidget {
  final String? errorFirebase;

  const ControlNegocioApp({super.key, this.errorFirebase});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NEGOCIO DE PEDRO',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'CO'),
        Locale('es'),
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1B5E20),
        scaffoldBackgroundColor: const Color(0xFFF5F7F5),
      ),
      home: errorFirebase != null
          ? _PantallaErrorFirebase(detalle: errorFirebase!)
          : const _PrincipalScaffold(),
    );
  }
}

class _PrincipalScaffold extends StatefulWidget {
  const _PrincipalScaffold();

  @override
  State<_PrincipalScaffold> createState() => _PrincipalScaffoldState();
}

class _PrincipalScaffoldState extends State<_PrincipalScaffold> {
  int _indiceActual = 0;

  static const List<String> _titulos = [
    '🏪 NEGOCIO DE PEDRO',
    '📦 Productos en Venta',
    '🛒 Compras',
    '💵 Ventas',
    '📊 Ciclos e Historial',
    '💼 Inversión',
  ];

  @override
  Widget build(BuildContext context) {
    final servicio = FirestoreService.instance;

    return StreamBuilder<List<Producto>>(
      stream: servicio.productosStream(),
      builder: (context, prodSnap) {
        return StreamBuilder<List<Compra>>(
          stream: servicio.comprasStream(),
          builder: (context, compSnap) {
            return StreamBuilder<List<Venta>>(
              stream: servicio.ventasStream(),
              builder: (context, ventSnap) {
                final error = prodSnap.error ?? compSnap.error ?? ventSnap.error;
                if (error != null) {
                  return Scaffold(
                    appBar: AppBar(title: const Text('Control de Negocio')),
                    body: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No se pudo conectar con Firebase Firestore.\n\n'
                          'Verifica tu conexión a internet y las reglas de Firestore.\n\n'
                          'Detalle: $error',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  );
                }

                final cargando =
                    !prodSnap.hasData || !compSnap.hasData || !ventSnap.hasData;
                final productos = prodSnap.data ?? const [];
                final compras = compSnap.data ?? const [];
                final ventas = ventSnap.data ?? const [];

                final pantallas = [
                  HomeScreen(
                    productos: productos,
                    compras: compras,
                    ventas: ventas,
                    onIrAProductos: () => setState(() => _indiceActual = 1),
                    onIrACiclos: () => setState(() => _indiceActual = 4),
                  ),
                  ProductosScreen(productos: productos),
                  ComprasScreen(compras: compras),
                  VentasScreen(productos: productos, ventas: ventas),
                  ResumenHistorialScreen(
                    productos: productos,
                    compras: compras,
                    ventas: ventas,
                  ),
                  InversionScreen(
                    productos: productos,
                    compras: compras,
                    ventas: ventas,
                  ),
                ];

                return Scaffold(
                  appBar: AppBar(
                    title: SplitTextTitle(
                      _titulos[_indiceActual],
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  body: cargando
                      ? const Center(child: CircularProgressIndicator())
                      : pantallas[_indiceActual],
                  bottomNavigationBar: NavigationBar(
                    selectedIndex: _indiceActual,
                    onDestinationSelected: (i) =>
                        setState(() => _indiceActual = i),
                    destinations: const [
                      NavigationDestination(
                        icon: Text('🏠', style: TextStyle(fontSize: 20)),
                        selectedIcon: Text('🏪', style: TextStyle(fontSize: 22)),
                        label: 'Inicio',
                      ),
                      NavigationDestination(
                        icon: Text('📦', style: TextStyle(fontSize: 20)),
                        selectedIcon: Text('📦', style: TextStyle(fontSize: 22)),
                        label: 'Productos',
                      ),
                      NavigationDestination(
                        icon: Text('🛒', style: TextStyle(fontSize: 20)),
                        selectedIcon: Text('🛍️', style: TextStyle(fontSize: 22)),
                        label: 'Compras',
                      ),
                      NavigationDestination(
                        icon: Text('💵', style: TextStyle(fontSize: 20)),
                        selectedIcon: Text('💰', style: TextStyle(fontSize: 22)),
                        label: 'Ventas',
                      ),
                      NavigationDestination(
                        icon: Text('📊', style: TextStyle(fontSize: 20)),
                        selectedIcon: Text('📈', style: TextStyle(fontSize: 22)),
                        label: 'Resumen',
                      ),
                      NavigationDestination(
                        icon: Text('💼', style: TextStyle(fontSize: 20)),
                        selectedIcon: Text('💰', style: TextStyle(fontSize: 22)),
                        label: 'Inversión',
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _PantallaErrorFirebase extends StatelessWidget {
  final String detalle;

  const _PantallaErrorFirebase({required this.detalle});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurar Firebase')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.cloud_off, size: 64, color: Colors.orange),
            const SizedBox(height: 16),
            const Text(
              'Falta conectar tu proyecto de Firebase',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Ejecuta "flutterfire configure" en la carpeta del proyecto para generar tus claves reales en lib/firebase_options.dart.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              detalle,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
