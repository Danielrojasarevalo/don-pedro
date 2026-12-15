import 'package:control_negocio/models/modelos.dart';
import 'package:control_negocio/utils/formato.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Formatea pesos colombianos correctamente', () {
    expect(formatCOP(15000), '\$ 15.000');
    expect(formatCOP(-2500), '-\$ 2.500');
    expect(formatCOP(0), '\$ 0');
  });

  test('Parsea precios y cantidades en formato colombiano', () {
    expect(parsePesos('15.000'), 15000);
    expect(parsePesos('\$ 1.250.000'), 1250000);
    expect(parseCantidad('2,5'), 2.5);
    expect(parseCantidad('10'), 10);
  });

  test('Agrupa compras y ventas en ciclos de 15 días', () {
    final compra = Compra(
      id: 'c1',
      fecha: DateTime(2026, 5, 10),
      productoNombre: 'Café',
      descripcion: 'Bulto',
      cantidad: 10,
      totalPagado: 100000,
      proveedor: 'Finca',
      formaPago: FormasPago.efectivo,
    );
    final venta = Venta(
      id: 'v1',
      fecha: DateTime(2026, 5, 12),
      productoId: 'p1',
      productoNombre: 'Café',
      cantidad: 4,
      valorUnitario: 35000,
      totalVenta: 140000,
      nombreCliente: '',
      formaPago: FormasPago.transferencia,
    );

    final ciclos = calcularCiclos15Dias([compra], [venta]);
    final mayoQ1 = ciclos.firstWhere((c) => c.clave == '2026-05-Q1');
    expect(mayoQ1.cantidadVendida, 4);
    expect(mayoQ1.totalCompras, 100000);
    expect(mayoQ1.totalVentas, 140000);
    expect(mayoQ1.ganancia, 40000);
  });

  test('Filtra compras y ventas por ciclo de 15 días', () {
    final cQ1 = Compra(
      id: 'c1',
      fecha: DateTime(2026, 5, 10),
      productoNombre: 'Café',
      descripcion: '',
      cantidad: 5,
      totalPagado: 50000,
      proveedor: 'Finca',
      formaPago: FormasPago.efectivo,
    );
    final cQ2 = Compra(
      id: 'c2',
      fecha: DateTime(2026, 5, 20),
      productoNombre: 'Azúcar',
      descripcion: '',
      cantidad: 2,
      totalPagado: 20000,
      proveedor: 'Tienda',
      formaPago: FormasPago.efectivo,
    );
    final vQ1 = Venta(
      id: 'v1',
      fecha: DateTime(2026, 5, 12),
      productoId: 'p1',
      productoNombre: 'Café',
      cantidad: 3,
      valorUnitario: 30000,
      totalVenta: 90000,
      nombreCliente: '',
      formaPago: FormasPago.efectivo,
    );
    final vQ2 = Venta(
      id: 'v2',
      fecha: DateTime(2026, 5, 22),
      productoId: 'p1',
      productoNombre: 'Café',
      cantidad: 1,
      valorUnitario: 30000,
      totalVenta: 30000,
      nombreCliente: '',
      formaPago: FormasPago.efectivo,
    );

    final ciclos = calcularCiclos15Dias([cQ1, cQ2], [vQ1, vQ2]);
    final mayoQ1 = ciclos.firstWhere((c) => c.clave == '2026-05-Q1');

    final comprasQ1 = comprasDelCiclo([cQ1, cQ2], mayoQ1);
    final ventasQ1 = ventasDelCiclo([vQ1, vQ2], mayoQ1);

    expect(comprasQ1.map((c) => c.id), ['c1']);
    expect(ventasQ1.map((v) => v.id), ['v1']);
  });
}
