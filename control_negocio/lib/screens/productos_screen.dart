import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/firestore_service.dart';
import '../widgets/efectos_visuales.dart';
import '../widgets/producto_form_sheet.dart';

class ProductosScreen extends StatefulWidget {
  final List<Producto> productos;

  const ProductosScreen({super.key, required this.productos});

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen> {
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

  Future<void> _confirmarEliminar(Producto producto) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('🗑️ Eliminar producto'),
        content: Text(
          '¿Seguro que deseas eliminar "${producto.nombre}"? '
          'Las compras y ventas anteriores seguirán en el historial.',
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
      await FirestoreService.instance.eliminarProducto(producto.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Producto eliminado.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtro = _busqueda.trim().toLowerCase();
    final filtrados = filtro.isEmpty
        ? widget.productos
        : widget.productos
            .where((p) => p.nombre.toLowerCase().contains(filtro))
            .toList();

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
                          hintText: '🔍 Buscar producto por nombre...',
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
                      accentColor: const Color(0xFF1B5E20),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtrados.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            '📭 No hay productos para mostrar.\nToca "➕ Nuevo producto" para agregar uno.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                        itemCount: filtrados.length,
                        itemBuilder: (context, index) {
                          final p = filtrados[index];
                          return HoverImageRevealCard(
                            nombre: p.nombre,
                            unidadMedida: p.unidadMedida,
                            precioVenta: p.precioVenta,
                            cantidadDisponible: p.cantidadDisponible,
                            stockMinimo: p.stockMinimo,
                            escaso: p.estaEscaso,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Editar',
                                  icon: const Text('✏️', style: TextStyle(fontSize: 18)),
                                  onPressed: () => mostrarFormularioProducto(
                                    context,
                                    producto: p,
                                    categorias: _categorias,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Eliminar',
                                  icon: const Text('🗑️', style: TextStyle(fontSize: 18)),
                                  onPressed: () => _confirmarEliminar(p),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: GlowBorderContainer(
              glowColor: const Color(0xFF1B5E20),
              borderRadius: BorderRadius.circular(16),
              child: LiquidFillButton(
                label: '➕ Nuevo producto',
                baseColor: const Color(0xFF1B5E20),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                onPressed: () => mostrarFormularioProducto(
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
