import 'package:cloud_firestore/cloud_firestore.dart';

/// Formas de pago permitidas en compras y ventas.
class FormasPago {
  static const String efectivo = 'Efectivo';
  static const String transferencia = 'Transferencia';
  static const String credito = 'Crédito';

  static const List<String> todas = [efectivo, transferencia, credito];
}

/// Unidades de medida sugeridas para los productos.
class UnidadesMedida {
  static const String unidad = 'Unidad';
  static const String juego = 'Juego';
  static const String par = 'Par';
  static const String otra = 'Otro';

  static const List<String> sugeridas = [unidad, juego, par, otra];
}

/// Categorías del negocio (mueblería / electrodomésticos).
class Categorias {
  static const List<String> iniciales = [
    'Camas y alcobas',
    'Colchones',
    'Clósets y armarios',
    'Comedores',
    'Salas',
    'Cocinas',
    'Electrodomésticos',
    'Ropa de cama',
    'Artículos para el hogar',
  ];
}

/// Producto disponible en el inventario del negocio.
class Producto {
  final String id;
  final String nombre;
  final String categoria;
  final String marca;
  final double precioVenta;
  final String unidadMedida;
  final double cantidadDisponible;
  final double stockMinimo;

  const Producto({
    required this.id,
    required this.nombre,
    this.categoria = 'Artículos para el hogar',
    this.marca = '',
    required this.precioVenta,
    required this.unidadMedida,
    required this.cantidadDisponible,
    required this.stockMinimo,
  });

  /// Verdadero cuando el producto está igual o por debajo de su stock mínimo.
  bool get estaEscaso => cantidadDisponible <= stockMinimo;

  Map<String, dynamic> toMap() => {
        'nombre': nombre,
        'categoria': categoria,
        'marca': marca,
        'precioVenta': precioVenta,
        'unidadMedida': unidadMedida,
        'cantidadDisponible': cantidadDisponible,
        'stockMinimo': stockMinimo,
      };

  factory Producto.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Producto(
      id: doc.id,
      nombre: (data['nombre'] ?? '') as String,
      categoria: (data['categoria'] ?? 'Artículos para el hogar') as String,
      marca: (data['marca'] ?? '') as String,
      precioVenta: ((data['precioVenta'] ?? 0) as num).toDouble(),
      unidadMedida: (data['unidadMedida'] ?? 'Unidad') as String,
      cantidadDisponible: ((data['cantidadDisponible'] ?? 0) as num).toDouble(),
      stockMinimo: ((data['stockMinimo'] ?? 0) as num).toDouble(),
    );
  }

  Producto copyWith({
    String? id,
    String? nombre,
    String? categoria,
    String? marca,
    double? precioVenta,
    String? unidadMedida,
    double? cantidadDisponible,
    double? stockMinimo,
  }) {
    return Producto(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      categoria: categoria ?? this.categoria,
      marca: marca ?? this.marca,
      precioVenta: precioVenta ?? this.precioVenta,
      unidadMedida: unidadMedida ?? this.unidadMedida,
      cantidadDisponible: cantidadDisponible ?? this.cantidadDisponible,
      stockMinimo: stockMinimo ?? this.stockMinimo,
    );
  }
}

/// Registro de una compra o gasto del negocio (independiente del inventario de venta).
class Compra {
  final String id;
  final DateTime fecha;
  final String productoNombre;
  final String descripcion;
  final double cantidad;
  final double totalPagado;
  final String categoria;
  final String marca;
  final double precioVenta;
  final String proveedor;
  final String formaPago;

  const Compra({
    required this.id,
    required this.fecha,
    required this.productoNombre,
    this.descripcion = '',
    this.categoria = 'Artículos para el hogar',
    this.marca = '',
    this.precioVenta = 0,
    required this.cantidad,
    required this.totalPagado,
    required this.proveedor,
    required this.formaPago,
  });

  Map<String, dynamic> toMap() => {
        'fecha': Timestamp.fromDate(fecha),
        'productoNombre': productoNombre,
        'descripcion': descripcion,
        'cantidad': cantidad,
        'totalPagado': totalPagado,
        'proveedor': proveedor,
        'formaPago': formaPago,
        'categoria': categoria,
        'marca': marca,
        'precioVenta': precioVenta,
      };

  factory Compra.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final ts = data['fecha'];
    return Compra(
      id: doc.id,
      fecha: ts is Timestamp ? ts.toDate() : DateTime.now(),
      productoNombre: (data['productoNombre'] ?? '') as String,
      descripcion: (data['descripcion'] ?? '') as String,
      cantidad: ((data['cantidad'] ?? 0) as num).toDouble(),
      totalPagado: ((data['totalPagado'] ?? 0) as num).toDouble(),
      proveedor: (data['proveedor'] ?? '') as String,
      formaPago: (data['formaPago'] ?? FormasPago.efectivo) as String,
      categoria: (data['categoria'] ?? 'Artículos para el hogar') as String,
      marca: (data['marca'] ?? '') as String,
      precioVenta: ((data['precioVenta'] ?? 0) as num).toDouble(),
    );
  }
}

/// Registro de una venta de producto. Resta del inventario del producto.
class Venta {
  final String id;
  final DateTime fecha;
  final String productoId;
  final String productoNombre;
  final double cantidad;
  final double valorUnitario;
  final double totalVenta;
  final String nombreCliente;
  final String formaPago;
  final double abono;
  final int numeroCuotas;
  final String clienteCedula;
  final String clienteDireccion;

  /// Segunda persona responsable del crédito (codeudor / fiador).
  final String codeudorNombre;
  final String codeudorTelefono;
  final String codeudorCedula;
  final String codeudorDireccion;

  const Venta({
    required this.id,
    required this.fecha,
    required this.productoId,
    required this.productoNombre,
    required this.cantidad,
    required this.valorUnitario,
    required this.totalVenta,
    required this.nombreCliente,
    required this.formaPago,
    this.abono = 0,
    this.numeroCuotas = 1,
    this.clienteCedula = '',
    this.clienteDireccion = '',
    this.codeudorNombre = '',
    this.codeudorTelefono = '',
    this.codeudorCedula = '',
    this.codeudorDireccion = '',
  });

  /// Cuánto falta por pagar. Solo aplica a ventas a crédito.
  double get saldoPendiente =>
      formaPago == FormasPago.credito
          ? (totalVenta - abono).clamp(0, totalVenta)
          : 0;

  bool get esCredito => formaPago == FormasPago.credito;

  /// Valor de cada cuota mensual del crédito (saldo repartido en las cuotas).
  double get valorCuota =>
      esCredito && numeroCuotas > 0 ? saldoPendiente / numeroCuotas : 0;

  Map<String, dynamic> toMap() => {
        'fecha': Timestamp.fromDate(fecha),
        'productoId': productoId,
        'productoNombre': productoNombre,
        'cantidad': cantidad,
        'valorUnitario': valorUnitario,
        'totalVenta': totalVenta,
        'nombreCliente': nombreCliente,
        'formaPago': formaPago,
        'abono': abono,
        'numeroCuotas': numeroCuotas,
        'clienteCedula': clienteCedula,
        'clienteDireccion': clienteDireccion,
        'codeudorNombre': codeudorNombre,
        'codeudorTelefono': codeudorTelefono,
        'codeudorCedula': codeudorCedula,
        'codeudorDireccion': codeudorDireccion,
      };

  factory Venta.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final ts = data['fecha'];
    return Venta(
      id: doc.id,
      fecha: ts is Timestamp ? ts.toDate() : DateTime.now(),
      productoId: (data['productoId'] ?? '') as String,
      productoNombre: (data['productoNombre'] ?? '') as String,
      cantidad: ((data['cantidad'] ?? 0) as num).toDouble(),
      valorUnitario: ((data['valorUnitario'] ?? 0) as num).toDouble(),
      totalVenta: ((data['totalVenta'] ?? 0) as num).toDouble(),
      nombreCliente: (data['nombreCliente'] ?? '') as String,
      formaPago: (data['formaPago'] ?? FormasPago.efectivo) as String,
      abono: ((data['abono'] ?? 0) as num).toDouble(),
      numeroCuotas: ((data['numeroCuotas'] ?? 1) as num).toInt(),
      clienteCedula: (data['clienteCedula'] ?? '') as String,
      clienteDireccion: (data['clienteDireccion'] ?? '') as String,
      codeudorNombre: (data['codeudorNombre'] ?? '') as String,
      codeudorTelefono: (data['codeudorTelefono'] ?? '') as String,
      codeudorCedula: (data['codeudorCedula'] ?? '') as String,
      codeudorDireccion: (data['codeudorDireccion'] ?? '') as String,
    );
  }

  Venta copyWith({
    String? id,
    DateTime? fecha,
    String? productoId,
    String? productoNombre,
    double? cantidad,
    double? valorUnitario,
    double? totalVenta,
    String? nombreCliente,
    String? formaPago,
    double? abono,
    int? numeroCuotas,
    String? clienteCedula,
    String? clienteDireccion,
    String? codeudorNombre,
    String? codeudorTelefono,
    String? codeudorCedula,
    String? codeudorDireccion,
  }) {
    return Venta(
      id: id ?? this.id,
      fecha: fecha ?? this.fecha,
      productoId: productoId ?? this.productoId,
      productoNombre: productoNombre ?? this.productoNombre,
      cantidad: cantidad ?? this.cantidad,
      valorUnitario: valorUnitario ?? this.valorUnitario,
      totalVenta: totalVenta ?? this.totalVenta,
      nombreCliente: nombreCliente ?? this.nombreCliente,
      formaPago: formaPago ?? this.formaPago,
      abono: abono ?? this.abono,
      numeroCuotas: numeroCuotas ?? this.numeroCuotas,
      clienteCedula: clienteCedula ?? this.clienteCedula,
      clienteDireccion: clienteDireccion ?? this.clienteDireccion,
      codeudorNombre: codeudorNombre ?? this.codeudorNombre,
      codeudorTelefono: codeudorTelefono ?? this.codeudorTelefono,
      codeudorCedula: codeudorCedula ?? this.codeudorCedula,
      codeudorDireccion: codeudorDireccion ?? this.codeudorDireccion,
    );
  }
}

/// Resumen automático de un ciclo de 15 días (quincena del 1-15 o 16-fin de mes).
class CicloQuincenal {
  final String clave;
  final String titulo;
  final DateTime inicio;
  final DateTime fin;
  final double cantidadVendida;
  final double totalCompras;
  final double totalVentas;

  const CicloQuincenal({
    required this.clave,
    required this.titulo,
    required this.inicio,
    required this.fin,
    required this.cantidadVendida,
    required this.totalCompras,
    required this.totalVentas,
  });

  double get ganancia => totalVentas - totalCompras;
}
