import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/export_service.dart';
import '../services/firestore_service.dart';
import '../utils/formato.dart';
import '../widgets/efectos_visuales.dart';
import '../widgets/pagos_credito_sheet.dart';
import '../widgets/venta_form_sheet.dart';

class VentasScreen extends StatefulWidget {
  final List<Producto> productos;
  final List<Venta> ventas;

  const VentasScreen({
    super.key,
    required this.productos,
    required this.ventas,
  });

  @override
  State<VentasScreen> createState() => _VentasScreenState();
}

class _VentasScreenState extends State<VentasScreen> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (mounted) setState(() => _scrollOffset = _scrollController.offset);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _generarFactura(Venta venta, {required bool compartir}) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            compartir
                ? '📤 Preparando factura para compartir...'
                : '📥 Descargando factura PDF...',
          ),
        ),
      );
      await ExportService.generarFacturaVenta(venta, soloDescargar: !compartir);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo generar la factura: $e')),
        );
      }
    }
  }

  Future<void> _confirmarEliminar(Venta venta) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('🗑️ Eliminar venta'),
        content: Text(
          '¿Eliminar la venta de "${venta.productoNombre}" (${formatCantidad(venta.cantidad)})?\n'
          'También se devolverá esa cantidad al inventario.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await FirestoreService.instance.eliminarVenta(venta);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Venta eliminada e inventario actualizado.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtro = _busqueda.trim().toLowerCase();
    final filtradas = filtro.isEmpty
        ? widget.ventas
        : widget.ventas
            .where((v) => v.productoNombre.toLowerCase().contains(filtro))
            .toList();

    final totalProductos = filtradas.fold<double>(0, (s, v) => s + v.cantidad);
    final totalVendido = filtradas.fold<double>(0, (s, v) => s + v.totalVenta);

    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: '🔍 Buscar ventas por nombre de producto...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (v) => setState(() => _busqueda = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ScrollRotatingTableDecoration(
                      scrollOffset: _scrollOffset,
                      size: 44,
                      accentColor: Colors.green.shade700,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtradas.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            '💵 No hay ventas registradas.\nToca "➕ Nueva venta" para registrar una.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                        itemCount: filtradas.length,
                        itemBuilder: (context, index) {
                          final v = filtradas[index];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.green.shade100,
                                child: const Text('💰', style: TextStyle(fontSize: 18)),
                              ),
                              title: Text(
                                '${v.productoNombre} · ${formatCantidad(v.cantidad)}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                '📅 ${formatFecha(v.fecha)} · 💲 ${formatCOP(v.valorUnitario)} · 💳 ${v.formaPago}'
                                '${v.nombreCliente.isNotEmpty ? '\n👤 Cliente: ${v.nombreCliente}' : ''}'
                                '${v.esCredito && v.saldoPendiente > 0 ? '\n⚠️ CRÉDITO · Falta pagar: ${formatCOP(v.saldoPendiente)} (abonó ${formatCOP(v.abono)})'
                                '${v.numeroCuotas > 1 ? ' · ${v.numeroCuotas} cuotas de ~${formatCOP(v.valorCuota)}' : ''}' : ''}'
                                '${v.esCredito && v.saldoPendiente <= 0 ? '\n✅ CRÉDITO pagado completamente' : ''}',
                              ),
                              isThreeLine: true,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  OdometerPrice(
                                    value: v.totalVenta,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green.shade800,
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (op) {
                                      if (op == 'pagos') {
                                        mostrarHojaPagosCredito(context, venta: v);
                                      } else if (op == 'factura') {
                                        _generarFactura(v, compartir: false);
                                      } else if (op == 'compartir') {
                                        _generarFactura(v, compartir: true);
                                      } else if (op == 'editar') {
                                        mostrarFormularioVenta(
                                          context,
                                          productos: widget.productos,
                                          venta: v,
                                        );
                                      } else if (op == 'eliminar') {
                                        _confirmarEliminar(v);
                                      }
                                    },
                                    itemBuilder: (_) =>  [
                                      PopupMenuItem(
                                        value: 'pagos',
                                        enabled: v.esCredito,
                                        child: Text(
                                          '💵 Registrar pago del crédito',
                                          style: TextStyle(
                                            color: v.esCredito
                                                ? null
                                                : Colors.grey,
                                          ),
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'factura',
                                        child: Text('📥 Descargar factura PDF'),
                                      ),
                                      PopupMenuItem(
                                        value: 'compartir',
                                        child: Text('📤 Compartir factura (WhatsApp)'),
                                      ),
                                      PopupMenuItem(
                                        value: 'editar',
                                        child: Text('✏️ Editar'),
                                      ),
                                      PopupMenuItem(
                                        value: 'eliminar',
                                        child: Text(
                                          '🗑️ Eliminar',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              // Resumen al final de la pantalla
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  border: Border(top: BorderSide(color: Colors.green.shade200)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '📦 Total productos vendidos',
                          style: TextStyle(fontSize: 12),
                        ),
                        Text(
                          formatCantidad(totalProductos),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          '💵 Total vendido',
                          style: TextStyle(fontSize: 12),
                        ),
                        OdometerPrice(
                          value: totalVendido,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 72,
            child: GlowBorderContainer(
              glowColor: Colors.green.shade700,
              borderRadius: BorderRadius.circular(16),
              child: LiquidFillButton(
                label: '➕ Nueva venta',
                baseColor: Colors.green.shade700,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                onPressed: () => mostrarFormularioVenta(
                  context,
                  productos: widget.productos,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
