import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/export_service.dart';
import '../utils/formato.dart';
import 'efectos_visuales.dart';

enum TipoReporte { gastos, ventas, general }

class OpcionDescargaReporte {
  final TipoReporte tipo;
  final FormatoExportacion formato;
  final CicloQuincenal? ciclo;

  const OpcionDescargaReporte({
    required this.tipo,
    required this.formato,
    required this.ciclo,
  });
}

/// Ejecuta la exportación según [opcion] (totales o de un ciclo de 15 días).
Future<void> ejecutarDescargaReporte({
  required OpcionDescargaReporte opcion,
  required List<Compra> compras,
  required List<Venta> ventas,
}) {
  return switch (opcion.tipo) {
    TipoReporte.gastos => ExportService.exportarGastos(
        compras: compras,
        formato: opcion.formato,
        ciclo: opcion.ciclo,
      ),
    TipoReporte.ventas => ExportService.exportarVentas(
        ventas: ventas,
        formato: opcion.formato,
        ciclo: opcion.ciclo,
      ),
    TipoReporte.general => ExportService.exportarGeneral(
        compras: compras,
        ventas: ventas,
        formato: opcion.formato,
        ciclo: opcion.ciclo,
      ),
  };
}

/// Abre el menú para elegir período (totales o ciclo de 15 días) y formato (PDF o Excel).
Future<OpcionDescargaReporte?> mostrarOpcionesDescargaReporte(
  BuildContext context, {
  required List<Compra> compras,
  required List<Venta> ventas,
  TipoReporte tipoInicial = TipoReporte.general,
  bool permitirElegirTipo = false,
  CicloQuincenal? cicloInicial,
}) {
  final ciclos = calcularCiclos15Dias(compras, ventas);
  return showModalBottomSheet<OpcionDescargaReporte>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _DescargaReporteSheet(
      ciclos: ciclos,
      tipoInicial: tipoInicial,
      permitirElegirTipo: permitirElegirTipo,
      cicloInicial: cicloInicial,
    ),
  );
}

class _DescargaReporteSheet extends StatefulWidget {
  final List<CicloQuincenal> ciclos;
  final TipoReporte tipoInicial;
  final bool permitirElegirTipo;
  final CicloQuincenal? cicloInicial;

  const _DescargaReporteSheet({
    required this.ciclos,
    required this.tipoInicial,
    required this.permitirElegirTipo,
    this.cicloInicial,
  });

  @override
  State<_DescargaReporteSheet> createState() => _DescargaReporteSheetState();
}

class _DescargaReporteSheetState extends State<_DescargaReporteSheet> {
  late TipoReporte _tipo;
  late bool _soloCiclo;
  late String _claveCiclo;

  @override
  void initState() {
    super.initState();
    _tipo = widget.tipoInicial;
    _soloCiclo = widget.cicloInicial != null;
    _claveCiclo = widget.cicloInicial?.clave ?? widget.ciclos.first.clave;
  }

  CicloQuincenal? get _cicloSeleccionado {
    if (!_soloCiclo) return null;
    for (final c in widget.ciclos) {
      if (c.clave == _claveCiclo) return c;
    }
    return widget.ciclos.first;
  }

  String _tituloModal() {
    if (widget.permitirElegirTipo) {
      return '📥 Descargar Reporte';
    }
    return switch (_tipo) {
      TipoReporte.gastos => '📥 Descargar Gastos',
      TipoReporte.ventas => '📥 Descargar Ventas',
      TipoReporte.general => '📥 Descargar Balance General',
    };
  }

  void _elegirFormato(FormatoExportacion formato) {
    Navigator.of(context).pop(
      OpcionDescargaReporte(
        tipo: _tipo,
        formato: formato,
        ciclo: _cicloSeleccionado,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final claveActual = claveCiclo15Dias(DateTime.now());

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SplitTextTitle(
              _tituloModal(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            if (widget.permitirElegirTipo) ...[
              Text(
                'Tipo de reporte',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('💸 Gastos'),
                    selected: _tipo == TipoReporte.gastos,
                    onSelected: (_) =>
                        setState(() => _tipo = TipoReporte.gastos),
                  ),
                  ChoiceChip(
                    label: const Text('💵 Ventas'),
                    selected: _tipo == TipoReporte.ventas,
                    onSelected: (_) =>
                        setState(() => _tipo = TipoReporte.ventas),
                  ),
                  ChoiceChip(
                    label: const Text('🏆 General'),
                    selected: _tipo == TipoReporte.general,
                    onSelected: (_) =>
                        setState(() => _tipo = TipoReporte.general),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            Text(
              'Período a descargar',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('🌐 Totales (todo)'),
                  selected: !_soloCiclo,
                  onSelected: (_) => setState(() => _soloCiclo = false),
                ),
                ChoiceChip(
                  label: const Text('📅 Ciclo de 15 días'),
                  selected: _soloCiclo,
                  onSelected: (_) => setState(() => _soloCiclo = true),
                ),
              ],
            ),
            if (_soloCiclo) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _claveCiclo,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Quincena (15 días)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: widget.ciclos.map((c) {
                  final etiqueta = c.clave == claveActual
                      ? '${c.titulo} (Actual)'
                      : c.titulo;
                  return DropdownMenuItem(
                    value: c.clave,
                    child: Text(etiqueta, overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _claveCiclo = v);
                },
              ),
            ],
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 6),
            ListTile(
              leading: const Text('📄', style: TextStyle(fontSize: 26)),
              title: const Text('Archivo PDF (.pdf)'),
              subtitle: const Text('Ideal para imprimir o enviar por WhatsApp'),
              onTap: () => _elegirFormato(FormatoExportacion.pdf),
            ),
            ListTile(
              leading: const Text('📊', style: TextStyle(fontSize: 26)),
              title: const Text('Archivo Excel (.xlsx)'),
              subtitle: const Text('Ideal para abrir en Excel o Google Sheets'),
              onTap: () => _elegirFormato(FormatoExportacion.excel),
            ),
          ],
        ),
      ),
    );
  }
}
