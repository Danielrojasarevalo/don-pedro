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

  static String _selloArchivo() => DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());

  /// Exporta el reporte de gastos (compras) en PDF o Excel.
  static Future<void> exportarGastos({
    required List<Compra> compras,
    required FormatoExportacion formato,
  }) async {
    final totalGastos = compras.fold<double>(0, (s, c) => s + c.totalPagado);
    final totalUnidades = compras.fold<double>(0, (s, c) => s + c.cantidad);

    if (formato == FormatoExportacion.pdf) {
      final pdf = pw.Document();
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(24),
          build: (context) => [
            pw.Text(
              'Mi Negocio Pedro · Reporte Total de Gastos (Compras)',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFFB71C1C),
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Generado el ${formatFechaHora(DateTime.now())} · Moneda: Pesos Colombianos (COP) · Desarrollado por Daniel Rojas Arévalo',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 12),
            _cajaResumenPdf([
              ('Total de compras registradas', '${compras.length}'),
              ('Total productos comprados', formatCantidad(totalUnidades)),
              ('Gasto total', formatCOP(totalGastos)),
            ], PdfColor.fromInt(0xFFFFEBEE)),
            pw.SizedBox(height: 14),
            if (compras.isEmpty)
              pw.Text('No hay compras registradas.', style: const pw.TextStyle(fontSize: 11))
            else
              pw.TableHelper.fromTextArray(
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
              ),
          ],
        ),
      );
      final bytes = await pdf.save();
      await _compartirArchivo(
        bytes: bytes,
        nombre: 'Total_Gastos_${_selloArchivo()}.pdf',
        mimeType: 'application/pdf',
        asunto: 'Reporte Total de Gastos',
      );
    } else {
      final excel = Excel.createExcel();
      excel.rename('Sheet1', 'Gastos');
      final sheet = excel['Gastos'];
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

      final raw = excel.encode();
      if (raw == null) throw Exception('No se pudo generar el archivo Excel.');
      await _compartirArchivo(
        bytes: Uint8List.fromList(raw),
        nombre: 'Total_Gastos_${_selloArchivo()}.xlsx',
        mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        asunto: 'Reporte Total de Gastos',
      );
    }
  }

  /// Exporta el reporte de ventas en PDF o Excel.
  static Future<void> exportarVentas({
    required List<Venta> ventas,
    required FormatoExportacion formato,
  }) async {
    final totalVentas = ventas.fold<double>(0, (s, v) => s + v.totalVenta);
    final totalUnidades = ventas.fold<double>(0, (s, v) => s + v.cantidad);

    if (formato == FormatoExportacion.pdf) {
      final pdf = pw.Document();
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(24),
          build: (context) => [
            pw.Text(
              'Mi Negocio Pedro · Reporte Total de Ventas',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF1B5E20),
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Generado el ${formatFechaHora(DateTime.now())} · Moneda: Pesos Colombianos (COP) · Desarrollado por Daniel Rojas Arévalo',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 12),
            _cajaResumenPdf([
              ('Total de ventas registradas', '${ventas.length}'),
              ('Total productos vendidos', formatCantidad(totalUnidades)),
              ('Total vendido', formatCOP(totalVentas)),
            ], PdfColor.fromInt(0xFFE8F5E9)),
            pw.SizedBox(height: 14),
            if (ventas.isEmpty)
              pw.Text('No hay ventas registradas.', style: const pw.TextStyle(fontSize: 11))
            else
              pw.TableHelper.fromTextArray(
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
              ),
          ],
        ),
      );
      final bytes = await pdf.save();
      await _compartirArchivo(
        bytes: bytes,
        nombre: 'Total_Ventas_${_selloArchivo()}.pdf',
        mimeType: 'application/pdf',
        asunto: 'Reporte Total de Ventas',
      );
    } else {
      final excel = Excel.createExcel();
      excel.rename('Sheet1', 'Ventas');
      final sheet = excel['Ventas'];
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

      final raw = excel.encode();
      if (raw == null) throw Exception('No se pudo generar el archivo Excel.');
      await _compartirArchivo(
        bytes: Uint8List.fromList(raw),
        nombre: 'Total_Ventas_${_selloArchivo()}.xlsx',
        mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        asunto: 'Reporte Total de Ventas',
      );
    }
  }

  /// Exporta el balance general (ventas menos gastos) y ciclos de 15 días en PDF o Excel.
  static Future<void> exportarGeneral({
    required List<Compra> compras,
    required List<Venta> ventas,
    required FormatoExportacion formato,
  }) async {
    final totalGastos = compras.fold<double>(0, (s, c) => s + c.totalPagado);
    final totalVentas = ventas.fold<double>(0, (s, v) => s + v.totalVenta);
    final ganancia = totalVentas - totalGastos;
    final ciclos = calcularCiclos15Dias(compras, ventas);

    if (formato == FormatoExportacion.pdf) {
      final pdf = pw.Document();
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (context) => [
            pw.Text(
              'Mi Negocio Pedro · Reporte Total General del Negocio',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF0D47A1),
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Generado el ${formatFechaHora(DateTime.now())} · Moneda: Pesos Colombianos (COP) · Desarrollado por Daniel Rojas Arévalo',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 12),
            _cajaResumenPdf([
              ('Total de ventas', formatCOP(totalVentas)),
              ('Total de gastos (compras)', formatCOP(totalGastos)),
              ('Total general (Ganancia neta)', formatCOP(ganancia)),
            ], PdfColor.fromInt(0xFFE3F2FD)),
            pw.SizedBox(height: 16),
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
              data: ciclos
                  .map((c) => [
                        c.titulo,
                        formatCantidad(c.cantidadVendida),
                        formatCOP(c.totalCompras),
                        formatCOP(c.totalVentas),
                        formatCOP(c.ganancia),
                      ])
                  .toList(),
            ),
          ],
        ),
      );
      final bytes = await pdf.save();
      await _compartirArchivo(
        bytes: bytes,
        nombre: 'Total_General_${_selloArchivo()}.pdf',
        mimeType: 'application/pdf',
        asunto: 'Reporte Total General',
      );
    } else {
      final excel = Excel.createExcel();
      excel.rename('Sheet1', 'Resumen General');
      final resumen = excel['Resumen General'];
      resumen.appendRow([TextCellValue('Concepto'), TextCellValue('Valor (COP)')]);
      resumen.appendRow([TextCellValue('Total de Ventas'), DoubleCellValue(totalVentas)]);
      resumen.appendRow([TextCellValue('Total de Gastos (Compras)'), DoubleCellValue(totalGastos)]);
      resumen.appendRow([TextCellValue('Total General (Ganancia)'), DoubleCellValue(ganancia)]);

      final hojaCiclos = excel['Ciclos 15 Días'];
      hojaCiclos.appendRow([
        TextCellValue('Ciclo (15 días)'),
        TextCellValue('Productos Vendidos'),
        TextCellValue('Total Compras (COP)'),
        TextCellValue('Total Ventas (COP)'),
        TextCellValue('Ganancia (COP)'),
      ]);
      for (final c in ciclos) {
        hojaCiclos.appendRow([
          TextCellValue(c.titulo),
          DoubleCellValue(c.cantidadVendida),
          DoubleCellValue(c.totalCompras),
          DoubleCellValue(c.totalVentas),
          DoubleCellValue(c.ganancia),
        ]);
      }

      final raw = excel.encode();
      if (raw == null) throw Exception('No se pudo generar el archivo Excel.');
      await _compartirArchivo(
        bytes: Uint8List.fromList(raw),
        nombre: 'Total_General_${_selloArchivo()}.xlsx',
        mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        asunto: 'Reporte Total General',
      );
    }
  }

  static pw.Widget _cajaResumenPdf(List<(String, String)> filas, PdfColor fondo) {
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
                    pw.Text(f.$1, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    pw.Text(f.$2, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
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
