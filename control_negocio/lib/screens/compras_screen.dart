import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/firestore_service.dart';
import '../utils/formato.dart';
import '../widgets/compra_form_sheet.dart';
import '../widgets/efectos_visuales.dart';

class ComprasScreen extends StatefulWidget {
  final List<Compra> compras;

  const ComprasScreen({
    super.key,
    required this.compras,
  });

  @override
  State<ComprasScreen> createState() => _ComprasScreenState();
}

class _ComprasScreenState extends State<ComprasScreen> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0;
  String _busqueda = '';
  List<String> _categorias = Categorias.iniciales;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (mounted) setState(() => _scrollOffset = _scrollController.offset);
    });
    FirestoreService.instance.categoriasStream().listen((cats) {
      if (mounted) setState(() => _categorias = cats);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _confirmarEliminar(Compra compra) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('🗑️ Eliminar compra'),
        content: Text(
          '¿Eliminar la compra de "${compra.productoNombre}" (${formatCantidad(compra.cantidad)})?',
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
      await FirestoreService.instance.eliminarCompra(compra);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Compra eliminada.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtro = _busqueda.trim().toLowerCase();
    final filtradas = filtro.isEmpty
        ? widget.compras
        : widget.compras
            .where((c) => c.productoNombre.toLowerCase().contains(filtro))
            .toList();

    final totalProductos = filtradas.fold<double>(0, (s, c) => s + c.cantidad);
    final gastoTotal = filtradas.fold<double>(0, (s, c) => s + c.totalPagado);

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
                          hintText: '🔍 Buscar compras por nombre de producto...',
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
                      accentColor: Colors.red.shade700,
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
                            '🛒 No hay compras registradas.\nToca "➕ Nueva compra" para registrar una.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                        itemCount: filtradas.length,
                        itemBuilder: (context, index) {
                          final c = filtradas[index];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.red.shade100,
                                child: const Text('🛍️', style: TextStyle(fontSize: 18)),
                              ),
                              title: Text(
                                '${c.productoNombre} · ${formatCantidad(c.cantidad)}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                '📅 ${formatFecha(c.fecha)} · 🚚 ${c.proveedor} · 💳 ${c.formaPago}'
                                '${c.descripcion.isNotEmpty ? '\n📝 ${c.descripcion}' : ''}',
                              ),
                              isThreeLine: c.descripcion.isNotEmpty,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  OdometerPrice(
                                    value: c.totalPagado,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red.shade800,
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (op) {
                                      if (op == 'editar') {
                                        mostrarFormularioCompra(
                                          context,
                                          compra: c,
                                          categorias: _categorias,
                                        );
                                      } else if (op == 'eliminar') {
                                        _confirmarEliminar(c);
                                      }
                                    },
                                    itemBuilder: (_) => const [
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
                  color: Colors.red.shade50,
                  border: Border(top: BorderSide(color: Colors.red.shade200)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '📦 Total productos comprados',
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
                          '💸 Gasto total',
                          style: TextStyle(fontSize: 12),
                        ),
                        OdometerPrice(
                          value: gastoTotal,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade800,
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
              glowColor: Colors.red.shade700,
              borderRadius: BorderRadius.circular(16),
              child: LiquidFillButton(
                label: '➕ Nueva compra',
                baseColor: Colors.red.shade700,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                onPressed: () => mostrarFormularioCompra(
                  context,
                  categorias: _categorias,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
