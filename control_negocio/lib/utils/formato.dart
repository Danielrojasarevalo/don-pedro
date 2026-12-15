import 'package:intl/intl.dart';

import '../models/modelos.dart';

final NumberFormat _formatoPesos = NumberFormat('#,##0', 'es_CO');
final DateFormat _formatoFecha = DateFormat('dd/MM/yyyy');
final DateFormat _formatoFechaHora = DateFormat('dd/MM/yyyy HH:mm');

/// Formatea un valor en pesos colombianos (COP), por ejemplo: $ 125.000.
String formatCOP(num valor) {
  final negativo = valor < 0;
  final absRedondeado = valor.abs().round();
  final texto = _formatoPesos.format(absRedondeado);
  return negativo ? '-\$ $texto' : '\$ $texto';
}

/// Formatea una cantidad evitando decimales innecesarios (.0).
String formatCantidad(num valor) {
  if (valor == valor.roundToDouble()) {
    return valor.round().toString();
  }
  return valor.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
}

String formatFecha(DateTime fecha) => _formatoFecha.format(fecha);

String formatFechaHora(DateTime fecha) => _formatoFechaHora.format(fecha);

/// Parsea cantidades (acepta punto o coma decimal, ej: "2.5" o "2,5").
double? parseCantidad(String texto) {
  final limpio = texto.trim().replaceAll(' ', '');
  if (limpio.isEmpty) return null;
  if (limpio.contains(',') && limpio.contains('.')) {
    return double.tryParse(limpio.replaceAll('.', '').replaceAll(',', '.'));
  }
  if (limpio.contains(',')) {
    return double.tryParse(limpio.replaceAll(',', '.'));
  }
  return double.tryParse(limpio);
}

/// Parsea valores en pesos colombianos (quita puntos de miles, ej: "15.000" -> 15000).
double? parsePesos(String texto) {
  var limpio = texto.trim().replaceAll('\$', '').replaceAll(' ', '');
  if (limpio.isEmpty) return null;
  // Si tiene punto seguido de exactamente 3 dígitos al final (ej: 15.000 o 1.250.000), es separador de miles.
  if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(limpio)) {
    limpio = limpio.replaceAll('.', '');
  }
  if (limpio.contains(',') && limpio.contains('.')) {
    return double.tryParse(limpio.replaceAll('.', '').replaceAll(',', '.'));
  }
  if (limpio.contains(',')) {
    return double.tryParse(limpio.replaceAll(',', '.'));
  }
  return double.tryParse(limpio);
}

/// Devuelve la clave de quincena ("YYYY-MM-Q1" o "YYYY-MM-Q2") para una fecha.
String claveCiclo15Dias(DateTime fecha) {
  final mes = fecha.month.toString().padLeft(2, '0');
  final quincena = fecha.day <= 15 ? 'Q1' : 'Q2';
  return '${fecha.year}-$mes-$quincena';
}

/// Devuelve inicio, fin y título legible del ciclo de 15 días de [fecha].
({String clave, String titulo, DateTime inicio, DateTime fin}) infoCiclo15Dias(
  DateTime fecha,
) {
  final mesNombre = _nombreMesCorto(fecha.month);
  final esPrimera = fecha.day <= 15;
  final inicio = DateTime(fecha.year, fecha.month, esPrimera ? 1 : 16);
  final ultimoDiaMes = DateTime(fecha.year, fecha.month + 1, 0).day;
  final fin = DateTime(fecha.year, fecha.month, esPrimera ? 15 : ultimoDiaMes, 23, 59, 59);
  final titulo = esPrimera
      ? '1 - 15 $mesNombre ${fecha.year}'
      : '16 - $ultimoDiaMes $mesNombre ${fecha.year}';
  return (
    clave: claveCiclo15Dias(fecha),
    titulo: titulo,
    inicio: inicio,
    fin: fin,
  );
}

String _nombreMesCorto(int mes) {
  const meses = [
    'Ene',
    'Feb',
    'Mar',
    'Abr',
    'May',
    'Jun',
    'Jul',
    'Ago',
    'Sep',
    'Oct',
    'Nov',
    'Dic',
  ];
  return meses[mes - 1];
}

/// Calcula automáticamente todos los ciclos de 15 días desde compras y ventas,
/// ordenados del más reciente al más antiguo. Siempre incluye el ciclo actual.
List<CicloQuincenal> calcularCiclos15Dias(
  List<Compra> compras,
  List<Venta> ventas,
) {
  final mapa = <String, _AcumuladorCiclo>{};

  void asegurar(DateTime fecha) {
    final info = infoCiclo15Dias(fecha);
    mapa.putIfAbsent(
      info.clave,
      () => _AcumuladorCiclo(
        clave: info.clave,
        titulo: info.titulo,
        inicio: info.inicio,
        fin: info.fin,
      ),
    );
  }

  // Incluir siempre el ciclo actual aunque no tenga movimientos aún.
  asegurar(DateTime.now());

  for (final c in compras) {
    final info = infoCiclo15Dias(c.fecha);
    asegurar(c.fecha);
    mapa[info.clave]!.totalCompras += c.totalPagado;
  }

  for (final v in ventas) {
    final info = infoCiclo15Dias(v.fecha);
    asegurar(v.fecha);
    mapa[info.clave]!.totalVentas += v.totalVenta;
    mapa[info.clave]!.cantidadVendida += v.cantidad;
  }

  final lista = mapa.values
      .map(
        (a) => CicloQuincenal(
          clave: a.clave,
          titulo: a.titulo,
          inicio: a.inicio,
          fin: a.fin,
          cantidadVendida: a.cantidadVendida,
          totalCompras: a.totalCompras,
          totalVentas: a.totalVentas,
        ),
      )
      .toList()
    ..sort((a, b) => b.inicio.compareTo(a.inicio));

  return lista;
}

/// Filtra las compras que pertenecen a [ciclo].
List<Compra> comprasDelCiclo(List<Compra> compras, CicloQuincenal ciclo) =>
    compras.where((c) => claveCiclo15Dias(c.fecha) == ciclo.clave).toList();

/// Filtra las ventas que pertenecen a [ciclo].
List<Venta> ventasDelCiclo(List<Venta> ventas, CicloQuincenal ciclo) =>
    ventas.where((v) => claveCiclo15Dias(v.fecha) == ciclo.clave).toList();

class _AcumuladorCiclo {
  final String clave;
  final String titulo;
  final DateTime inicio;
  final DateTime fin;
  double cantidadVendida = 0;
  double totalCompras = 0;
  double totalVentas = 0;

  _AcumuladorCiclo({
    required this.clave,
    required this.titulo,
    required this.inicio,
    required this.fin,
  });
}
