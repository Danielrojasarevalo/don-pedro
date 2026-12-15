import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/export_service.dart';
import '../utils/formato.dart';
import '../widgets/efectos_visuales.dart';

enum _TipoReporte { gastos, ventas, general }

class HomeScreen extends StatefulWidget {
  final List<Producto> productos;
  final List<Compra> compras;
  final List<Venta> ventas;
  final VoidCallback onIrAProductos;
  final VoidCallback onIrACiclos;

  const HomeScreen({
    super.key,
    required this.productos,
    required this.compras,
    required this.ventas,
    required this.onIrAProductos,
    required this.onIrACiclos,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0;
  _TipoReporte? _descargandoTipo;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (mounted) {
        setState(() => _scrollOffset = _scrollController.offset);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _descargarReporte(_TipoReporte tipo) async {
    final formato = await showModalBottomSheet<FormatoExportacion>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SplitTextTitle(
                switch (tipo) {
                  _TipoReporte.gastos => '📥 Descargar Total de Gastos',
                  _TipoReporte.ventas => '📥 Descargar Total de Ventas',
                  _TipoReporte.general => '📥 Descargar Total General',
                },
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Text('📄', style: TextStyle(fontSize: 26)),
                title: const Text('Archivo PDF (.pdf)'),
                subtitle: const Text('Ideal para imprimir o enviar por WhatsApp'),
                onTap: () => Navigator.of(ctx).pop(FormatoExportacion.pdf),
              ),
              ListTile(
                leading: const Text('📊', style: TextStyle(fontSize: 26)),
                title: const Text('Archivo Excel (.xlsx)'),
                subtitle: const Text('Ideal para abrir en Excel o Google Sheets'),
                onTap: () => Navigator.of(ctx).pop(FormatoExportacion.excel),
              ),
            ],
          ),
        ),
      ),
    );

    if (formato == null || !mounted) return;

    setState(() => _descargandoTipo = tipo);
    try {
      switch (tipo) {
        case _TipoReporte.gastos:
          await ExportService.exportarGastos(
            compras: widget.compras,
            formato: formato,
          );
        case _TipoReporte.ventas:
          await ExportService.exportarVentas(
            ventas: widget.ventas,
            formato: formato,
          );
        case _TipoReporte.general:
          await ExportService.exportarGeneral(
            compras: widget.compras,
            ventas: widget.ventas,
            formato: formato,
          );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo exportar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _descargandoTipo = null);
    }
  }

  void _mostrarTodosProductos() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.45,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, scrollController) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SplitTextTitle(
                        '📦 Todos los productos (${widget.productos.length})',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    LiquidFillButton(
                      label: '✏️ Administrar',
                      baseColor: const Color(0xFF1B5E20),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        widget.onIrAProductos();
                      },
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: widget.productos.isEmpty
                      ? const Center(
                          child: Text('📭 Aún no has agregado productos.'),
                        )
                      : ListView.builder(
                          controller: scrollController,
                          itemCount: widget.productos.length,
                          itemBuilder: (_, i) {
                            final p = widget.productos[i];
                            return HoverImageRevealCard(
                              nombre: p.nombre,
                              unidadMedida: p.unidadMedida,
                              precioVenta: p.precioVenta,
                              cantidadDisponible: p.cantidadDisponible,
                              stockMinimo: p.stockMinimo,
                              escaso: p.estaEscaso,
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: p.estaEscaso
                                      ? Colors.red.shade100
                                      : Colors.green.shade100,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${formatCantidad(p.cantidadDisponible)} ${p.unidadMedida}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: p.estaEscaso
                                        ? Colors.red.shade900
                                        : Colors.green.shade900,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalGastos =
        widget.compras.fold<double>(0, (s, c) => s + c.totalPagado);
    final totalVentas =
        widget.ventas.fold<double>(0, (s, v) => s + v.totalVenta);
    final totalGeneral = totalVentas - totalGastos;

    final productosEscasos =
        widget.productos.where((p) => p.estaEscaso).toList();
    final cicloActual =
        calcularCiclos15Dias(widget.compras, widget.ventas).first;

    return Stack(
      children: [
        ListView(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          children: [
            // Banner de bienvenida con mesa giratoria al hacer scroll + Image Sequence
            GlowBorderContainer(
              glowColor: const Color(0xFF2E7D32),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF1B5E20),
                      Colors.green.shade600,
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    ScrollRotatingTableDecoration(
                      scrollOffset: _scrollOffset,
                      size: 62,
                      accentColor: Colors.amber.shade200,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SplitTextTitle(
                            '🏪 Mi Negocio Pedro',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const VariableWeightText(
                            '✨ Control en vivo · Pesos COP 🇨🇴',
                            fontSize: 13,
                            color: Colors.white70,
                          ),
                        ],
                      ),
                    ),
                    ImageSequenceShowcase(
                      scrollOffset: _scrollOffset,
                      size: 62,
                      color: Colors.white,
                      emoji: '💼',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            const SplitTextTitle(
              '📥 Reportes y Descargas (PDF o Excel)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            _TarjetaDescarga(
              titulo: '💸 Total de gastos',
              subtitulo:
                  '🛒 Suma de todas mis compras (${widget.compras.length})',
              valorNum: totalGastos,
              color: Colors.red.shade700,
              fondo: Colors.red.shade50,
              emoji: '📉',
              cargando: _descargandoTipo == _TipoReporte.gastos,
              onDescargar: () => _descargarReporte(_TipoReporte.gastos),
            ),
            const SizedBox(height: 12),

            _TarjetaDescarga(
              titulo: '💵 Total de ventas',
              subtitulo:
                  '🤝 Suma de todo lo que vendí (${widget.ventas.length})',
              valorNum: totalVentas,
              color: Colors.green.shade700,
              fondo: Colors.green.shade50,
              emoji: '📈',
              cargando: _descargandoTipo == _TipoReporte.ventas,
              onDescargar: () => _descargarReporte(_TipoReporte.ventas),
            ),
            const SizedBox(height: 12),

            _TarjetaDescarga(
              titulo: '🏆 Total general (Ganancia)',
              subtitulo: '⚖️ Ventas menos gastos',
              valorNum: totalGeneral,
              color: totalGeneral >= 0
                  ? Colors.blue.shade800
                  : Colors.red.shade900,
              fondo: totalGeneral >= 0
                  ? Colors.blue.shade50
                  : Colors.red.shade50,
              emoji: totalGeneral >= 0 ? '💰' : '⚠️',
              cargando: _descargandoTipo == _TipoReporte.general,
              onDescargar: () => _descargarReporte(_TipoReporte.general),
            ),
            const SizedBox(height: 20),

            // Ciclo actual de 15 días
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('📅', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Ciclo actual (15 días): ${cicloActual.titulo}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        LiquidFillButton(
                          label: '📊 Ver ciclos',
                          baseColor: Colors.indigo,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          onPressed: widget.onIrACiclos,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 16,
                      runSpacing: 10,
                      children: [
                        _MiniDatoTexto(
                          etiqueta: '📦 Vendidos',
                          valor: formatCantidad(cicloActual.cantidadVendida),
                        ),
                        _MiniDatoPrecio(
                          etiqueta: '🛒 Compras',
                          valor: cicloActual.totalCompras,
                          color: Colors.red.shade800,
                        ),
                        _MiniDatoPrecio(
                          etiqueta: '💵 Ventas',
                          valor: cicloActual.totalVentas,
                          color: Colors.green.shade800,
                        ),
                        _MiniDatoPrecio(
                          etiqueta: '✨ Ganancia',
                          valor: cicloActual.ganancia,
                          color: cicloActual.ganancia >= 0
                              ? Colors.blue.shade900
                              : Colors.red.shade800,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Lista de alerta de productos escasos
            Row(
              children: [
                const Expanded(
                  child: SplitTextTitle(
                    '🚨 Alerta de productos escasos',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                LiquidFillButton(
                  label: '👀 Ver todos',
                  baseColor: const Color(0xFF1B5E20),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  onPressed: _mostrarTodosProductos,
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (widget.productos.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text('📭 No hay productos registrados todavía.'),
                      const SizedBox(height: 10),
                      LiquidFillButton(
                        label: '➕ Agregar primer producto',
                        baseColor: const Color(0xFF1B5E20),
                        onPressed: widget.onIrAProductos,
                      ),
                    ],
                  ),
                ),
              )
            else if (productosEscasos.isEmpty)
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Text('✅', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Todos los productos tienen inventario por encima del stock mínimo.',
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...productosEscasos.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlowBorderContainer(
                    glowColor: Colors.red.shade700,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      color: Colors.red.shade50,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.red.shade700,
                          foregroundColor: Colors.white,
                          child: Text(
                            emojiParaProducto(p.nombre, p.unidadMedida),
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                        title: Text(
                          '⚠️ ${p.nombre}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade900,
                          ),
                        ),
                        subtitle: Text(
                          'Stock mínimo: ${formatCantidad(p.stockMinimo)} ${p.unidadMedida}',
                          style: TextStyle(color: Colors.red.shade800),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${formatCantidad(p.cantidadDisponible)} ${p.unidadMedida}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.red.shade900,
                              ),
                            ),
                            VariableWeightText(
                              '¡Toca comprar!',
                              fontSize: 11,
                              color: Colors.red.shade700,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 24),

            // Crédito del desarrollador
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: VariableWeightText(
                  '💻 Desarrollador de software: Daniel Rojas Arévalo',
                  fontSize: 13,
                  color: Colors.green.shade900,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),

        // Mesa decorativa flotante que gira al hacer scroll hacia abajo
        Positioned(
          right: 12,
          bottom: 12,
          child: IgnorePointer(
            child: Opacity(
              opacity: 0.85,
              child: ScrollRotatingTableDecoration(
                scrollOffset: _scrollOffset,
                size: 46,
                accentColor: const Color(0xFF1B5E20),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TarjetaDescarga extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final double valorNum;
  final Color color;
  final Color fondo;
  final String emoji;
  final bool cargando;
  final VoidCallback onDescargar;

  const _TarjetaDescarga({
    required this.titulo,
    required this.subtitulo,
    required this.valorNum,
    required this.color,
    required this.fondo,
    required this.emoji,
    required this.cargando,
    required this.onDescargar,
  });

  @override
  Widget build(BuildContext context) {
    return GlowBorderContainer(
      glowColor: color,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: fondo,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  child: Text(emoji, style: const TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      OdometerPrice(
                        value: valorNum,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                      ),
                      Text(
                        subtitulo,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            MorphToLoaderButton(
              loading: cargando,
              onPressed: onDescargar,
              label: '⬇️ Descargar PDF / Excel',
              color: color,
              glow: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniDatoTexto extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _MiniDatoTexto({
    required this.etiqueta,
    required this.valor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey.shade700,
              ),
        ),
        Text(
          valor,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _MiniDatoPrecio extends StatelessWidget {
  final String etiqueta;
  final double valor;
  final Color color;

  const _MiniDatoPrecio({
    required this.etiqueta,
    required this.valor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey.shade700,
              ),
        ),
        OdometerPrice(
          value: valor,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
