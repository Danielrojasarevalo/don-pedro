import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/modelos.dart';
import '../utils/formato.dart';

/// Resultado devuelto al guardar o editar una venta para verificar si quedó stock bajo.
class ResultadoVenta {
  final String productoNombre;
  final String unidadMedida;
  final double nuevoStock;
  final double stockMinimo;

  const ResultadoVenta({
    required this.productoNombre,
    required this.unidadMedida,
    required this.nuevoStock,
    required this.stockMinimo,
  });

  bool get quedaEscaso => nuevoStock <= stockMinimo;
}

/// Servicio centralizado que guarda y sincroniza los datos en Cloud Firestore.
class FirestoreService {
  FirestoreService._();
  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _productosRef =>
      _db.collection('productos');

  CollectionReference<Map<String, dynamic>> get _categoriasRef =>
      _db.collection('categorias');

  CollectionReference<Map<String, dynamic>> get _comprasRef =>
      _db.collection('compras');

  CollectionReference<Map<String, dynamic>> get _ventasRef =>
      _db.collection('ventas');

  // ---------- Streams en tiempo real ----------

  Stream<List<Producto>> productosStream() {
    return _productosRef.orderBy('nombre').snapshots().map(
          (snap) => snap.docs.map(Producto.fromDoc).toList(),
        );
  }

  Stream<List<Compra>> comprasStream() {
    return _comprasRef.orderBy('fecha', descending: true).snapshots().map(
          (snap) => snap.docs.map(Compra.fromDoc).toList(),
        );
  }

  Stream<List<Venta>> ventasStream() {
    return _ventasRef.orderBy('fecha', descending: true).snapshots().map(
          (snap) => snap.docs.map(Venta.fromDoc).toList(),
        );
  }

  // ---------- Productos ----------

  Future<void> agregarProducto(Producto producto) async {
    await _productosRef.add(producto.toMap());
  }

  Future<void> editarProducto(Producto producto) async {
    await _productosRef.doc(producto.id).update(producto.toMap());
  }

  Future<void> actualizarStockMinimo(String productoId, double stockMinimo) async {
    await _productosRef.doc(productoId).update({'stockMinimo': stockMinimo});
  }

  Future<void> eliminarProducto(String productoId) async {
    await _productosRef.doc(productoId).delete();
  }

  // ---------- Categorías ----------

  /// Lista de categorías guardadas en Firestore (o las iniciales si aún no hay nada).
  Stream<List<String>> categoriasStream() {
    return _categoriasRef.snapshots().map((snap) {
      if (snap.docs.isEmpty) return List<String>.from(Categorias.iniciales);
      return snap.docs
          .map((d) => (d.data()['nombre'] ?? '') as String)
          .where((n) => n.isNotEmpty)
          .toList();
    });
  }

  Future<void> agregarCategoria(String nombre) async {
    final limpio = nombre.trim();
    if (limpio.isEmpty) return;
    await _categoriasRef.add({
      'nombre': limpio,
      'creada': FieldValue.serverTimestamp(),
    });
  }

  // ---------- Compras (independientes del inventario de venta) ----------

  Future<void> registrarCompra(Compra compra) async {
    await _comprasRef.add(compra.toMap());

    // Si la compra trae categoría y precio de venta, el producto comprado
    // (ya construido para revender) se registra/suma en el inventario de
    // productos automáticamente.
    await _agregarOActualizarProductoDesdeCompra(compra);
  }

  /// Si la compra tiene categoria y precio de venta, crea el producto si no
  /// existe (o suma la cantidad comprada si ya existe con el mismo nombre).
  Future<void> _agregarOActualizarProductoDesdeCompra(Compra compra) async {
    if (compra.categoria.isEmpty || compra.precioVenta <= 0) return;

    final existentes = await _productosRef
        .where('nombre', isEqualTo: compra.productoNombre)
        .limit(1)
        .get();

    if (existentes.docs.isNotEmpty) {
      final doc = existentes.docs.first;
      final data = doc.data();
      final actual = ((data['cantidadDisponible'] ?? 0) as num).toDouble();
      await doc.reference.update({
        'cantidadDisponible': actual + compra.cantidad,
        'categoria': compra.categoria,
        if (compra.marca.isNotEmpty) 'marca': compra.marca,
        if (compra.precioVenta > 0) 'precioVenta': compra.precioVenta,
      });
    } else {
      await _productosRef.add({
        'nombre': compra.productoNombre,
        'categoria': compra.categoria,
        'marca': compra.marca,
        'precioVenta': compra.precioVenta,
        'unidadMedida': UnidadesMedida.unidad,
        'cantidadDisponible': compra.cantidad,
        'stockMinimo': 1,
      });
    }
  }

  Future<void> editarCompra(Compra anterior, Compra nueva) async {
    await _comprasRef.doc(anterior.id).update(nueva.toMap());

    // Al editar, sincronizar también el inventario del producto.
    final diferencia = nueva.cantidad - anterior.cantidad;
    if (nueva.categoria.isEmpty || nueva.precioVenta <= 0) return;

    final existentes = await _productosRef
        .where('nombre', isEqualTo: nueva.productoNombre)
        .limit(1)
        .get();
    if (existentes.docs.isNotEmpty) {
      final doc = existentes.docs.first;
      final data = doc.data();
      final actual = ((data['cantidadDisponible'] ?? 0) as num).toDouble();
      final nuevoStock = (actual + diferencia).clamp(0, double.infinity);
      await doc.reference.update({
        'cantidadDisponible': nuevoStock,
        'categoria': nueva.categoria,
        if (nueva.marca.isNotEmpty) 'marca': nueva.marca,
        if (nueva.precioVenta > 0) 'precioVenta': nueva.precioVenta,
      });
    } else if (diferencia > 0) {
      await _productosRef.add({
        'nombre': nueva.productoNombre,
        'categoria': nueva.categoria,
        'marca': nueva.marca,
        'precioVenta': nueva.precioVenta,
        'unidadMedida': UnidadesMedida.unidad,
        'cantidadDisponible': diferencia,
        'stockMinimo': 1,
      });
    }
  }

  Future<void> eliminarCompra(Compra compra) async {
    await _comprasRef.doc(compra.id).delete();
  }

  // ---------- Ventas (restan automáticamente del inventario) ----------

  Future<ResultadoVenta> registrarVenta(Venta venta) async {
    final ventaDoc = _ventasRef.doc();
    final prodDoc = _productosRef.doc(venta.productoId);

    return _db.runTransaction((tx) async {
      final prodSnap = await tx.get(prodDoc);
      if (!prodSnap.exists) {
        throw Exception('El producto seleccionado ya no existe.');
      }
      final data = prodSnap.data() ?? {};
      final nombre = (data['nombre'] ?? venta.productoNombre) as String;
      final unidad = (data['unidadMedida'] ?? 'Unidad') as String;
      final actual = ((data['cantidadDisponible'] ?? 0) as num).toDouble();
      final stockMinimo = ((data['stockMinimo'] ?? 0) as num).toDouble();

      if (venta.cantidad > actual) {
        throw Exception(
          'No hay suficiente inventario de $nombre (disponible: ${formatCantidad(actual)} $unidad).',
        );
      }

      final nuevoStock = actual - venta.cantidad;
      tx.set(ventaDoc, venta.toMap());
      tx.update(prodDoc, {'cantidadDisponible': nuevoStock});

      return ResultadoVenta(
        productoNombre: nombre,
        unidadMedida: unidad,
        nuevoStock: nuevoStock,
        stockMinimo: stockMinimo,
      );
    });
  }

  /// Registra un pago (abono) adicional a una venta a crédito.
  /// El monto se suma al campo 'abono' de la venta y se deja constancia
  /// en la subcolección 'pagos' con fecha y monto.
  Future<void> registrarPagoCredito({
    required Venta venta,
    required double monto,
  }) async {
    if (monto <= 0) return;
    final ventaDoc = _ventasRef.doc(venta.id);
    final totalPagado = (venta.abono + monto).clamp(0, venta.totalVenta);

    await _db.runTransaction((tx) async {
      tx.update(ventaDoc, {'abono': totalPagado});
      tx.set(
        ventaDoc.collection('pagos').doc(),
        {
          'monto': monto,
          'fecha': FieldValue.serverTimestamp(),
        },
      );
    });
  }

  /// Historial de pagos de una venta a crédito.
  Stream<List<Map<String, dynamic>>> pagosStream(String ventaId) {
    return _ventasRef
        .doc(ventaId)
        .collection('pagos')
        .orderBy('fecha', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => {
                    'id': d.id,
                    'monto': ((d.data()['monto'] ?? 0) as num).toDouble(),
                    'fecha': d.data()['fecha'],
                  })
              .toList(),
        );
  }

  Future<ResultadoVenta> editarVenta(Venta anterior, Venta nueva) async {
    final ventaDoc = _ventasRef.doc(anterior.id);
    final prodAnteriorDoc = _productosRef.doc(anterior.productoId);
    final prodNuevoDoc = _productosRef.doc(nueva.productoId);
    final mismoProducto = anterior.productoId == nueva.productoId;

    return _db.runTransaction((tx) async {
      final prodAnteriorSnap = await tx.get(prodAnteriorDoc);
      final prodNuevoSnap = mismoProducto ? prodAnteriorSnap : await tx.get(prodNuevoDoc);

      if (!prodNuevoSnap.exists) {
        throw Exception('El producto seleccionado ya no existe.');
      }

      final nuevoData = prodNuevoSnap.data() ?? {};
      final nombre = (nuevoData['nombre'] ?? nueva.productoNombre) as String;
      final unidad = (nuevoData['unidadMedida'] ?? 'Unidad') as String;
      final stockMinimo = ((nuevoData['stockMinimo'] ?? 0) as num).toDouble();

      late double nuevoStock;

      if (mismoProducto) {
        final actual = ((prodAnteriorSnap.data()?['cantidadDisponible'] ?? 0) as num).toDouble();
        final disponibleConDevolucion = actual + anterior.cantidad;
        if (nueva.cantidad > disponibleConDevolucion) {
          throw Exception(
            'No hay suficiente inventario de $nombre (disponible: ${formatCantidad(disponibleConDevolucion)} $unidad).',
          );
        }
        nuevoStock = disponibleConDevolucion - nueva.cantidad;
        tx.update(prodAnteriorDoc, {'cantidadDisponible': nuevoStock});
      } else {
        final stockNuevoActual = ((nuevoData['cantidadDisponible'] ?? 0) as num).toDouble();
        if (nueva.cantidad > stockNuevoActual) {
          throw Exception(
            'No hay suficiente inventario de $nombre (disponible: ${formatCantidad(stockNuevoActual)} $unidad).',
          );
        }
        if (prodAnteriorSnap.exists) {
          final stockAnt = ((prodAnteriorSnap.data()?['cantidadDisponible'] ?? 0) as num).toDouble();
          tx.update(prodAnteriorDoc, {'cantidadDisponible': stockAnt + anterior.cantidad});
        }
        nuevoStock = stockNuevoActual - nueva.cantidad;
        tx.update(prodNuevoDoc, {'cantidadDisponible': nuevoStock});
      }

      tx.update(ventaDoc, nueva.toMap());

      return ResultadoVenta(
        productoNombre: nombre,
        unidadMedida: unidad,
        nuevoStock: nuevoStock,
        stockMinimo: stockMinimo,
      );
    });
  }

  Future<void> eliminarVenta(Venta venta) async {
    final ventaDoc = _ventasRef.doc(venta.id);
    final prodDoc = _productosRef.doc(venta.productoId);

    await _db.runTransaction((tx) async {
      final prodSnap = await tx.get(prodDoc);
      if (prodSnap.exists) {
        final actual = ((prodSnap.data()?['cantidadDisponible'] ?? 0) as num).toDouble();
        tx.update(prodDoc, {'cantidadDisponible': actual + venta.cantidad});
      }
      tx.delete(ventaDoc);
    });
  }
}
