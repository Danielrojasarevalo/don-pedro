import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/modelos.dart';
import '../utils/formato.dart';

enum FormatoExportacion { pdf, excel }

class ExportService {
  ExportService._();

  static String _selloArchivo() =>
      DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());

  static String _subtituloPdf({CicloQuincenal? ciclo}) {
    final rango = ciclo == null ? 'Histórico completo' : 'Ciclo ${ciclo.titulo}';
    return 'Generado el ${formatFechaHora(DateTime.now())} · $rango · Moneda: Pesos Colombianos (COP) · Desarrollado por Daniel Rojas Arévalo';
  }

  static pw.Widget _tablaComprasPdf(List<Compra> compras) {
    if (compras.isEmpty) {
      return pw.Text(
        'No hay compras registradas en este período.',
        style: const pw.TextStyle(fontSize: 11),
      );
    }
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFC62828),
      ),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellPadding: const pw.EdgeInsets.all(5),
      headers: [
        'Fecha',
        'Producto',
        'Descripción',
        'Cantidad',
        'Total Pagado',
        'Proveedor',
        'Forma de Pago',
      ],
      data: compras
          .map((c) => [
                formatFecha(c.fecha),
                c.productoNombre,
                c.descripcion.isEmpty ? '-' : c.descripcion,
                formatCantidad(c.cantidad),
                formatCOP(c.totalPagado),
                c.proveedor.isEmpty ? '-' : c.proveedor,
                c.formaPago,
              ])
          .toList(),
    );
  }

  static pw.Widget _tablaVentasPdf(List<Venta> ventas) {
    if (ventas.isEmpty) {
      return pw.Text(
        'No hay ventas registradas en este período.',
        style: const pw.TextStyle(fontSize: 11),
      );
    }
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFF2E7D32),
      ),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellPadding: const pw.EdgeInsets.all(5),
      headers: [
        'Fecha',
        'Producto',
        'Cantidad',
        'Valor Unitario',
        'Total Venta',
        'Cliente',
        'Forma de Pago',
      ],
      data: ventas
          .map((v) => [
                formatFecha(v.fecha),
                v.productoNombre,
                formatCantidad(v.cantidad),
                formatCOP(v.valorUnitario),
                formatCOP(v.totalVenta),
                v.nombreCliente.isEmpty ? '-' : v.nombreCliente,
                v.formaPago,
              ])
          .toList(),
    );
  }

  static void _llenarHojaComprasExcel(Sheet sheet, List<Compra> compras) {
    final totalGastos = compras.fold<double>(0, (s, c) => s + c.totalPagado);
    final totalUnidades = compras.fold<double>(0, (s, c) => s + c.cantidad);

    sheet.appendRow([
      TextCellValue('Fecha'),
      TextCellValue('Producto'),
      TextCellValue('Descripción'),
      TextCellValue('Cantidad'),
      TextCellValue('Total Pagado (COP)'),
      TextCellValue('Proveedor'),
      TextCellValue('Forma de Pago'),
    ]);
    for (final c in compras) {
      sheet.appendRow([
        TextCellValue(formatFecha(c.fecha)),
        TextCellValue(c.productoNombre),
        TextCellValue(c.descripcion),
        DoubleCellValue(c.cantidad),
        DoubleCellValue(c.totalPagado),
        TextCellValue(c.proveedor),
        TextCellValue(c.formaPago),
      ]);
    }
    sheet.appendRow([TextCellValue('')]);
    sheet.appendRow([
      TextCellValue('TOTAL PRODUCTOS COMPRADOS'),
      DoubleCellValue(totalUnidades),
      TextCellValue('GASTO TOTAL (COP)'),
      DoubleCellValue(totalGastos),
    ]);
  }

  static void _llenarHojaVentasExcel(Sheet sheet, List<Venta> ventas) {
    final totalVentas = ventas.fold<double>(0, (s, v) => s + v.totalVenta);
    final totalUnidades = ventas.fold<double>(0, (s, v) => s + v.cantidad);

    sheet.appendRow([
      TextCellValue('Fecha'),
      TextCellValue('Producto'),
      TextCellValue('Cantidad'),
      TextCellValue('Valor Unitario (COP)'),
      TextCellValue('Total Venta (COP)'),
      TextCellValue('Cliente'),
      TextCellValue('Forma de Pago'),
    ]);
    for (final v in ventas) {
      sheet.appendRow([
        TextCellValue(formatFecha(v.fecha)),
        TextCellValue(v.productoNombre),
        DoubleCellValue(v.cantidad),
        DoubleCellValue(v.valorUnitario),
        DoubleCellValue(v.totalVenta),
        TextCellValue(v.nombreCliente),
        TextCellValue(v.formaPago),
      ]);
    }
    sheet.appendRow([TextCellValue('')]);
    sheet.appendRow([
      TextCellValue('TOTAL PRODUCTOS VENDIDOS'),
      DoubleCellValue(totalUnidades),
      TextCellValue('TOTAL VENDIDO (COP)'),
      DoubleCellValue(totalVentas),
    ]);
  }

  /// Exporta el reporte de gastos (compras) en PDF o Excel (total o de un ciclo de 15 días).
  static Future<void> exportarGastos({
    required List<Compra> compras,
    required FormatoExportacion formato,
    CicloQuincenal? ciclo,
  }) async {
    final filtradas = ciclo == null ? compras : comprasDelCiclo(compras, ciclo);
    final totalGastos = filtradas.fold<double>(0, (s, c) => s + c.totalPagado);
    final totalUnidades = filtradas.fold<double>(0, (s, c) => s + c.cantidad);
    final prefijoArchivo = ciclo == null ? 'Total_Gastos' : 'Gastos_${ciclo.clave}';
    final titulo = ciclo == null
        ? 'NEGOCIO DE PEDRO · Reporte Total de Gastos (Compras)'
        : 'NEGOCIO DE PEDRO · Reporte de Gastos (${ciclo.titulo})';

    if (formato == FormatoExportacion.pdf) {
      final pdf = pw.Document();
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(24),
          build: (context) => [
            pw.Text(
              titulo,
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFFB71C1C),
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              _subtituloPdf(ciclo: ciclo),
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 12),
            _cajaResumenPdf([
              ('Total de compras registradas', '${filtradas.length}'),
              ('Total productos comprados', formatCantidad(totalUnidades)),
              ('Gasto total', formatCOP(totalGastos)),
            ], PdfColor.fromInt(0xFFFFEBEE)),
            pw.SizedBox(height: 14),
            _tablaComprasPdf(filtradas),
          ],
        ),
      );
      final bytes = await pdf.save();
      await _compartirArchivo(
        bytes: bytes,
        nombre: '${prefijoArchivo}_${_selloArchivo()}.pdf',
        mimeType: 'application/pdf',
        asunto: ciclo == null
            ? 'Reporte Total de Gastos'
            : 'Reporte de Gastos (${ciclo.titulo})',
      );
    } else {
      final excel = Excel.createExcel();
      excel.rename('Sheet1', 'Gastos');
      _llenarHojaComprasExcel(excel['Gastos'], filtradas);

      final raw = excel.encode();
      if (raw == null) throw Exception('No se pudo generar el archivo Excel.');
      await _compartirArchivo(
        bytes: Uint8List.fromList(raw),
        nombre: '${prefijoArchivo}_${_selloArchivo()}.xlsx',
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        asunto: ciclo == null
            ? 'Reporte Total de Gastos'
            : 'Reporte de Gastos (${ciclo.titulo})',
      );
    }
  }

  /// Exporta el reporte de ventas en PDF o Excel (total o de un ciclo de 15 días).
  static Future<void> exportarVentas({
    required List<Venta> ventas,
    required FormatoExportacion formato,
    CicloQuincenal? ciclo,
  }) async {
    final filtradas = ciclo == null ? ventas : ventasDelCiclo(ventas, ciclo);
    final totalVentas = filtradas.fold<double>(0, (s, v) => s + v.totalVenta);
    final totalUnidades = filtradas.fold<double>(0, (s, v) => s + v.cantidad);
    final prefijoArchivo = ciclo == null ? 'Total_Ventas' : 'Ventas_${ciclo.clave}';
    final titulo = ciclo == null
        ? 'NEGOCIO DE PEDRO · Reporte Total de Ventas'
        : 'NEGOCIO DE PEDRO · Reporte de Ventas (${ciclo.titulo})';

    if (formato == FormatoExportacion.pdf) {
      final pdf = pw.Document();
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(24),
          build: (context) => [
            pw.Text(
              titulo,
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF1B5E20),
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              _subtituloPdf(ciclo: ciclo),
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 12),
            _cajaResumenPdf([
              ('Total de ventas registradas', '${filtradas.length}'),
              ('Total productos vendidos', formatCantidad(totalUnidades)),
              ('Total vendido', formatCOP(totalVentas)),
            ], PdfColor.fromInt(0xFFE8F5E9)),
            pw.SizedBox(height: 14),
            _tablaVentasPdf(filtradas),
          ],
        ),
      );
      final bytes = await pdf.save();
      await _compartirArchivo(
        bytes: bytes,
        nombre: '${prefijoArchivo}_${_selloArchivo()}.pdf',
        mimeType: 'application/pdf',
        asunto: ciclo == null
            ? 'Reporte Total de Ventas'
            : 'Reporte de Ventas (${ciclo.titulo})',
      );
    } else {
      final excel = Excel.createExcel();
      excel.rename('Sheet1', 'Ventas');
      _llenarHojaVentasExcel(excel['Ventas'], filtradas);

      final raw = excel.encode();
      if (raw == null) throw Exception('No se pudo generar el archivo Excel.');
      await _compartirArchivo(
        bytes: Uint8List.fromList(raw),
        nombre: '${prefijoArchivo}_${_selloArchivo()}.xlsx',
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        asunto: ciclo == null
            ? 'Reporte Total de Ventas'
            : 'Reporte de Ventas (${ciclo.titulo})',
      );
    }
  }

  /// Exporta el balance general (ventas menos gastos) en PDF o Excel.
  /// Si [ciclo] es nulo, incluye el acumulado total y todos los ciclos de 15 días.
  /// Si [ciclo] se especifica, exporta el resumen y movimientos de ese ciclo.
  static Future<void> exportarGeneral({
    required List<Compra> compras,
    required List<Venta> ventas,
    required FormatoExportacion formato,
    CicloQuincenal? ciclo,
  }) async {
    final comprasFiltradas =
        ciclo == null ? compras : comprasDelCiclo(compras, ciclo);
    final ventasFiltradas =
        ciclo == null ? ventas : ventasDelCiclo(ventas, ciclo);
    final totalGastos =
        comprasFiltradas.fold<double>(0, (s, c) => s + c.totalPagado);
    final totalVentas =
        ventasFiltradas.fold<double>(0, (s, v) => s + v.totalVenta);
    final ganancia = totalVentas - totalGastos;
    final prefijoArchivo =
        ciclo == null ? 'Total_General' : 'General_${ciclo.clave}';
    final titulo = ciclo == null
        ? 'NEGOCIO DE PEDRO · Reporte Total General del Negocio'
        : 'NEGOCIO DE PEDRO · Reporte General (${ciclo.titulo})';

    if (formato == FormatoExportacion.pdf) {
      final pdf = pw.Document();
      pdf.addPage(
        pw.MultiPage(
          pageFormat: ciclo == null ? PdfPageFormat.a4 : PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(24),
          build: (context) => [
            pw.Text(
              titulo,
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF0D47A1),
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              _subtituloPdf(ciclo: ciclo),
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 12),
            _cajaResumenPdf([
              ('Total de ventas', formatCOP(totalVentas)),
              ('Total de gastos (compras)', formatCOP(totalGastos)),
              (
                ciclo == null
                    ? 'Total general (Ganancia neta)'
                    : 'Ganancia neta del ciclo',
                formatCOP(ganancia),
              ),
            ], PdfColor.fromInt(0xFFE3F2FD)),
            pw.SizedBox(height: 16),
            if (ciclo == null) ...[
              pw.Text(
                'Resumen por ciclos de 15 días',
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 6),
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFF1565C0),
                ),
                cellStyle: const pw.TextStyle(fontSize: 9),
                cellPadding: const pw.EdgeInsets.all(5),
                headers: [
                  'Ciclo (15 días)',
                  'Cant. Vendida',
                  'Compras (Gasto)',
                  'Ventas',
                  'Ganancia',
                ],
                data: calcularCiclos15Dias(compras, ventas)
                    .map((c) => [
                          c.titulo,
                          formatCantidad(c.cantidadVendida),
                          formatCOP(c.totalCompras),
                          formatCOP(c.totalVentas),
                          formatCOP(c.ganancia),
                        ])
                    .toList(),
              ),
            ] else ...[
              pw.Text(
                'Ventas del ciclo (${ventasFiltradas.length})',
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 6),
              _tablaVentasPdf(ventasFiltradas),
              pw.SizedBox(height: 16),
              pw.Text(
                'Compras del ciclo (${comprasFiltradas.length})',
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 6),
              _tablaComprasPdf(comprasFiltradas),
            ],
          ],
        ),
      );
      final bytes = await pdf.save();
      await _compartirArchivo(
        bytes: bytes,
        nombre: '${prefijoArchivo}_${_selloArchivo()}.pdf',
        mimeType: 'application/pdf',
        asunto: ciclo == null
            ? 'Reporte Total General'
            : 'Reporte General (${ciclo.titulo})',
      );
    } else {
      final excel = Excel.createExcel();
      final nombreResumen = ciclo == null ? 'Resumen General' : 'Resumen Ciclo';
      excel.rename('Sheet1', nombreResumen);
      final resumen = excel[nombreResumen];
      resumen.appendRow([TextCellValue('Concepto'), TextCellValue('Valor (COP)')]);
      if (ciclo != null) {
        resumen.appendRow([TextCellValue('Ciclo'), TextCellValue(ciclo.titulo)]);
      }
      resumen.appendRow([
        TextCellValue('Total de Ventas'),
        DoubleCellValue(totalVentas),
      ]);
      resumen.appendRow([
        TextCellValue('Total de Gastos (Compras)'),
        DoubleCellValue(totalGastos),
      ]);
      resumen.appendRow([
        TextCellValue(
          ciclo == null
              ? 'Total General (Ganancia)'
              : 'Ganancia del Ciclo',
        ),
        DoubleCellValue(ganancia),
      ]);

      if (ciclo == null) {
        final hojaCiclos = excel['Ciclos 15 Días'];
        hojaCiclos.appendRow([
          TextCellValue('Ciclo (15 días)'),
          TextCellValue('Productos Vendidos'),
          TextCellValue('Total Compras (COP)'),
          TextCellValue('Total Ventas (COP)'),
          TextCellValue('Ganancia (COP)'),
        ]);
        for (final c in calcularCiclos15Dias(compras, ventas)) {
          hojaCiclos.appendRow([
            TextCellValue(c.titulo),
            DoubleCellValue(c.cantidadVendida),
            DoubleCellValue(c.totalCompras),
            DoubleCellValue(c.totalVentas),
            DoubleCellValue(c.ganancia),
          ]);
        }
      } else {
        _llenarHojaVentasExcel(excel['Ventas'], ventasFiltradas);
        _llenarHojaComprasExcel(excel['Compras'], comprasFiltradas);
      }

      final raw = excel.encode();
      if (raw == null) throw Exception('No se pudo generar el archivo Excel.');
      await _compartirArchivo(
        bytes: Uint8List.fromList(raw),
        nombre: '${prefijoArchivo}_${_selloArchivo()}.xlsx',
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        asunto: ciclo == null
            ? 'Reporte Total General'
            : 'Reporte General (${ciclo.titulo})',
      );
    }
  }

  static pw.Widget _cajaResumenPdf(
      List<(String, String)> filas, PdfColor fondo) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: fondo,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        children: filas
            .map(
              (f) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      f.$1,
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      f.$2,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  static Future<void> _compartirArchivo({
    required Uint8List bytes,
    required String nombre,
    required String mimeType,
    required String asunto,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, name: nombre, mimeType: mimeType)],
        fileNameOverrides: [nombre],
        subject: asunto,
        downloadFallbackEnabled: true,
      ),
    );
  }
}
