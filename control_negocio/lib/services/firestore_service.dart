import 'dart:math' as math;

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

  // ---------- Compras (suman automáticamente al inventario) ----------

  Future<void> registrarCompra(Compra compra) async {
    final compraDoc = _comprasRef.doc();
    final prodDoc = _productosRef.doc(compra.productoId);

    await _db.runTransaction((tx) async {
      final prodSnap = await tx.get(prodDoc);
      if (!prodSnap.exists) {
        throw Exception('El producto seleccionado ya no existe.');
      }
      final actual = ((prodSnap.data()?['cantidadDisponible'] ?? 0) as num).toDouble();
      tx.set(compraDoc, compra.toMap());
      tx.update(prodDoc, {'cantidadDisponible': actual + compra.cantidad});
    });
  }

  Future<void> editarCompra(Compra anterior, Compra nueva) async {
    final compraDoc = _comprasRef.doc(anterior.id);
    final prodAnteriorDoc = _productosRef.doc(anterior.productoId);
    final prodNuevoDoc = _productosRef.doc(nueva.productoId);
    final mismoProducto = anterior.productoId == nueva.productoId;

    await _db.runTransaction((tx) async {
      final prodAnteriorSnap = await tx.get(prodAnteriorDoc);
      final prodNuevoSnap = mismoProducto ? prodAnteriorSnap : await tx.get(prodNuevoDoc);

      if (!prodNuevoSnap.exists) {
        throw Exception('El producto seleccionado ya no existe.');
      }

      if (mismoProducto) {
        final actual = ((prodAnteriorSnap.data()?['cantidadDisponible'] ?? 0) as num).toDouble();
        final ajustado = math.max(0.0, actual - anterior.cantidad + nueva.cantidad);
        tx.update(prodAnteriorDoc, {'cantidadDisponible': ajustado});
      } else {
        if (prodAnteriorSnap.exists) {
          final stockAnt = ((prodAnteriorSnap.data()?['cantidadDisponible'] ?? 0) as num).toDouble();
          tx.update(
            prodAnteriorDoc,
            {'cantidadDisponible': math.max(0.0, stockAnt - anterior.cantidad)},
          );
        }
        final stockNuevo = ((prodNuevoSnap.data()?['cantidadDisponible'] ?? 0) as num).toDouble();
        tx.update(prodNuevoDoc, {'cantidadDisponible': stockNuevo + nueva.cantidad});
      }

      tx.update(compraDoc, nueva.toMap());
    });
  }

  Future<void> eliminarCompra(Compra compra) async {
    final compraDoc = _comprasRef.doc(compra.id);
    final prodDoc = _productosRef.doc(compra.productoId);

    await _db.runTransaction((tx) async {
      final prodSnap = await tx.get(prodDoc);
      if (prodSnap.exists) {
        final actual = ((prodSnap.data()?['cantidadDisponible'] ?? 0) as num).toDouble();
        tx.update(
          prodDoc,
          {'cantidadDisponible': math.max(0.0, actual - compra.cantidad)},
        );
      }
      tx.delete(compraDoc);
    });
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
      final unidad = (data['unidadMedida'] ?? 'unidades') as String;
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
      final unidad = (nuevoData['unidadMedida'] ?? 'unidades') as String;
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
