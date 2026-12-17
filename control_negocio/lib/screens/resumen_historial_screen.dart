import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/firestore_service.dart';
import '../utils/formato.dart';
import '../widgets/compra_form_sheet.dart';
import '../widgets/descarga_reporte_sheet.dart';
import '../widgets/efectos_visuales.dart';
import '../widgets/venta_form_sheet.dart';

class ResumenHistorialScreen extends StatelessWidget {
  final List<Producto> productos;
  final List<Compra> compras;
  final List<Venta> ventas;

  const ResumenHistorialScreen({
    super.key,
    required this.productos,
    required this.compras,
    required this.ventas,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: '📅 Ciclos 15 días'),
              Tab(text: '📜 Historial'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _VistaCiclos15Dias(compras: compras, ventas: ventas),
                _VistaHistorial(
                  productos: productos,
                  compras: compras,
                  ventas: ventas,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VistaCiclos15Dias extends StatefulWidget {
  final List<Compra> compras;
  final List<Venta> ventas;

  const _VistaCiclos15Dias({
    required this.compras,
    required this.ventas,
  });

  @override
  State<_VistaCiclos15Dias> createState() => _VistaCiclos15DiasState();
}

class _VistaCiclos15DiasState extends State<_VistaCiclos15Dias> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0;
  String? _descargandoClave;

  Future<void> _descargarCiclo(CicloQuincenal ciclo) async {
    final opcion = await mostrarOpcionesDescargaReporte(
      context,
      compras: widget.compras,
      ventas: widget.ventas,
      tipoInicial: TipoReporte.general,
      permitirElegirTipo: true,
      cicloInicial: ciclo,
    );
    if (opcion == null || !mounted) return;

    setState(() => _descargandoClave = ciclo.clave);
    try {
      await ejecutarDescargaReporte(
        opcion: opcion,
        compras: widget.compras,
        ventas: widget.ventas,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo exportar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _descargandoClave = null);
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final ciclos = calcularCiclos15Dias(widget.compras, widget.ventas);

    return Stack(
      children: [
        ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: ciclos.length,
          itemBuilder: (context, index) {
            final c = ciclos[index];
            final gananciaPositiva = c.ganancia >= 0;

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          index == 0 ? '🔥' : '📅',
                          style: const TextStyle(fontSize: 20),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            index == 0 ? '${c.titulo} (Actual)' : c.titulo,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Descargar PDF / Excel',
                          onPressed: _descargandoClave == c.clave
                              ? null
                              : () => _descargarCiclo(c),
                          icon: _descargandoClave == c.clave
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.download_rounded),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    _FilaTextoCiclo(
                      etiqueta: '📦 Cantidad de productos vendidos',
                      valor: formatCantidad(c.cantidadVendida),
                    ),
                    _FilaPrecioCiclo(
                      etiqueta: '🛒 Total de compras (gasto)',
                      valor: c.totalCompras,
                      color: Colors.red.shade800,
                    ),
                    _FilaPrecioCiclo(
                      etiqueta: '💵 Total de ventas',
                      valor: c.totalVentas,
                      color: Colors.green.shade800,
                    ),
                    const Divider(height: 14),
                    _FilaPrecioCiclo(
                      etiqueta: '✨ Ganancia (ventas menos gasto)',
                      valor: c.ganancia,
                      color: gananciaPositiva
                          ? Colors.blue.shade900
                          : Colors.red.shade900,
                      negrita: true,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: IgnorePointer(
            child: Opacity(
              opacity: 0.85,
              child: ScrollRotatingTableDecoration(
                scrollOffset: _scrollOffset,
                size: 46,
                accentColor: Colors.indigo,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilaTextoCiclo extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _FilaTextoCiclo({
    required this.etiqueta,
    required this.valor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(etiqueta)),
          Text(
            valor,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _FilaPrecioCiclo extends StatelessWidget {
  final String etiqueta;
  final double valor;
  final Color? color;
  final bool negrita;

  const _FilaPrecioCiclo({
    required this.etiqueta,
    required this.valor,
    this.color,
    this.negrita = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: negrita
                ? VariableWeightText(
                    etiqueta,
                    fontSize: 14,
                    color: color,
                  )
                : Text(etiqueta),
          ),
          OdometerPrice(
            value: valor,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: negrita ? 16 : 14,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

enum _FiltroHistorial { todos, compras, ventas }

class _Movimiento {
  final DateTime fecha;
  final Compra? compra;
  final Venta? venta;

  _Movimiento.compra(Compra c)
      : fecha = c.fecha,
        compra = c,
        venta = null;

  _Movimiento.venta(Venta v)
      : fecha = v.fecha,
        compra = null,
        venta = v;

  bool get esCompra => compra != null;
  String get productoNombre => compra?.productoNombre ?? venta!.productoNombre;
}

class _VistaHistorial extends StatefulWidget {
  final List<Producto> productos;
  final List<Compra> compras;
  final List<Venta> ventas;

  const _VistaHistorial({
    required this.productos,
    required this.compras,
    required this.ventas,
  });

  @override
  State<_VistaHistorial> createState() => _VistaHistorialState();
}

class _VistaHistorialState extends State<_VistaHistorial> {
  _FiltroHistorial _filtro = _FiltroHistorial.todos;
  String _busqueda = '';

  Future<void> _eliminarMovimiento(_Movimiento m) async {
    final texto = m.esCompra ? 'compra' : 'venta';
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('🗑️ Eliminar $texto'),
        content: Text(
          m.esCompra
              ? '¿Seguro que quieres eliminar esta compra de "${m.productoNombre}"?'
              : '¿Seguro que quieres eliminar esta venta de "${m.productoNombre}"? El inventario se ajustará automáticamente.',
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

    if (confirmar != true) return;
    if (m.esCompra) {
      await FirestoreService.instance.eliminarCompra(m.compra!);
    } else {
      await FirestoreService.instance.eliminarVenta(m.venta!);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Movimiento eliminado.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final movimientos = <_Movimiento>[
      if (_filtro != _FiltroHistorial.ventas)
        ...widget.compras.map(_Movimiento.compra),
      if (_filtro != _FiltroHistorial.compras)
        ...widget.ventas.map(_Movimiento.venta),
    ]..sort((a, b) => b.fecha.compareTo(a.fecha));

    final q = _busqueda.trim().toLowerCase();
    final visibles = q.isEmpty
        ? movimientos
        : movimientos
            .where((m) => m.productoNombre.toLowerCase().contains(q))
            .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            decoration: const InputDecoration(
              hintText: '🔍 Buscar en historial por producto...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _busqueda = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('📋 Todos'),
                selected: _filtro == _FiltroHistorial.todos,
                onSelected: (_) => setState(() => _filtro = _FiltroHistorial.todos),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('🛒 Compras'),
                selected: _filtro == _FiltroHistorial.compras,
                onSelected: (_) => setState(() => _filtro = _FiltroHistorial.compras),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('💵 Ventas'),
                selected: _filtro == _FiltroHistorial.ventas,
                onSelected: (_) => setState(() => _filtro = _FiltroHistorial.ventas),
              ),
            ],
          ),
        ),
        Expanded(
          child: visibles.isEmpty
              ? const Center(
                  child: Text('📭 No hay movimientos para mostrar.'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: visibles.length,
                  itemBuilder: (context, index) {
                    final m = visibles[index];
                    if (m.esCompra) {
                      final c = m.compra!;
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.red.shade100,
                            child: const Text('🛍️', style: TextStyle(fontSize: 18)),
                          ),
                          title: Text(
                            'Compra · ${c.productoNombre} (+${formatCantidad(c.cantidad)})',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '📅 ${formatFecha(c.fecha)} · 🚚 ${c.proveedor} · 💳 ${c.formaPago}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OdometerPrice(
                                value: c.totalPagado,
                                prefix: '-',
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
                                    );
                                  } else if (op == 'eliminar') {
                                    _eliminarMovimiento(m);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'editar', child: Text('✏️ Editar')),
                                  PopupMenuItem(
                                    value: 'eliminar',
                                    child: Text('🗑️ Eliminar', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    } else {
                      final v = m.venta!;
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.green.shade100,
                            child: const Text('💰', style: TextStyle(fontSize: 18)),
                          ),
                          title: Text(
                            'Venta · ${v.productoNombre} (-${formatCantidad(v.cantidad)})',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '📅 ${formatFecha(v.fecha)} · 💳 ${v.formaPago}'
                            '${v.nombreCliente.isNotEmpty ? ' · 👤 ${v.nombreCliente}' : ''}'
                            '${v.esCredito && v.saldoPendiente > 0 ? '\n⚠️ Falta pagar: ${formatCOP(v.saldoPendiente)}' : ''}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OdometerPrice(
                                value: v.totalVenta,
                                prefix: '+',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green.shade800,
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (op) {
                                  if (op == 'editar') {
                                    mostrarFormularioVenta(
                                      context,
                                      productos: widget.productos,
                                      venta: v,
                                    );
                                  } else if (op == 'eliminar') {
                                    _eliminarMovimiento(m);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'editar', child: Text('✏️ Editar')),
                                  PopupMenuItem(
                                    value: 'eliminar',
                                    child: Text('🗑️ Eliminar', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                  },
                ),
        ),
      ],
    );
  }
}
