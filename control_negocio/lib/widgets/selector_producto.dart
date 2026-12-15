import 'package:flutter/material.dart';

import '../models/modelos.dart';
import 'efectos_visuales.dart';

/// Abre una ventana modal con buscador por nombre y Hover Image Reveal para elegir un producto.
Future<Producto?> seleccionarProductoModal(
  BuildContext context,
  List<Producto> productos, {
  String titulo = '📦 Elegir producto',
}) {
  return showModalBottomSheet<Producto>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _SelectorProductoSheet(
      productos: productos,
      titulo: titulo,
    ),
  );
}

class _SelectorProductoSheet extends StatefulWidget {
  final List<Producto> productos;
  final String titulo;

  const _SelectorProductoSheet({
    required this.productos,
    required this.titulo,
  });

  @override
  State<_SelectorProductoSheet> createState() => _SelectorProductoSheetState();
}

class _SelectorProductoSheetState extends State<_SelectorProductoSheet> {
  String _busqueda = '';

  @override
  Widget build(BuildContext context) {
    final filtro = _busqueda.trim().toLowerCase();
    final filtrados = filtro.isEmpty
        ? widget.productos
        : widget.productos
            .where((p) => p.nombre.toLowerCase().contains(filtro))
            .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SplitTextTitle(
                widget.titulo,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              TextField(
                autofocus: false,
                decoration: const InputDecoration(
                  hintText: '🔍 Buscar producto por nombre...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _busqueda = v),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filtrados.isEmpty
                    ? const Center(
                        child: Text('📭 No se encontraron productos.'),
                      )
                    : ListView.builder(
                        controller: scrollController,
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
                            trailing: LiquidFillButton(
                              label: 'Elegir 👉',
                              baseColor: p.estaEscaso
                                  ? Colors.red.shade700
                                  : const Color(0xFF1B5E20),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              onPressed: () => Navigator.of(context).pop(p),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
