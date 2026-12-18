import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/firestore_service.dart';
import '../utils/formato.dart';
import 'efectos_visuales.dart';

Future<void> mostrarFormularioCompra(
  BuildContext context, {
  Compra? compra,
  List<String> categorias = const [],
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _CompraFormSheet(
      compra: compra,
      categorias: categorias,
    ),
  );
}

class _CompraFormSheet extends StatefulWidget {
  final Compra? compra;
  final List<String> categorias;

  const _CompraFormSheet({
    this.compra,
    this.categorias = const [],
  });

  @override
  State<_CompraFormSheet> createState() => _CompraFormSheetState();
}

class _CompraFormSheetState extends State<_CompraFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _fecha;
  late final TextEditingController _productoNombreCtrl;
  late final TextEditingController _descripcionCtrl;
  late final TextEditingController _cantidadCtrl;
  late final TextEditingController _totalPagadoCtrl;
  late final TextEditingController _proveedorCtrl;
  late final TextEditingController _marcaCtrl;
  late final TextEditingController _precioVentaCtrl;
  late String _formaPago;
  String? _categoriaSeleccionada;
  bool _guardando = false;

  bool get _esEdicion => widget.compra != null;

  @override
  void initState() {
    super.initState();
    final c = widget.compra;
    _fecha = c?.fecha ?? DateTime.now();
    _formaPago = c?.formaPago ?? FormasPago.efectivo;
    _productoNombreCtrl = TextEditingController(text: c?.productoNombre ?? '');
    _descripcionCtrl = TextEditingController(text: c?.descripcion ?? '');
    _cantidadCtrl = TextEditingController(
      text: c != null ? formatCantidad(c.cantidad) : '',
    );
    _totalPagadoCtrl = TextEditingController(
      text: c != null ? c.totalPagado.round().toString() : '',
    );
    _proveedorCtrl = TextEditingController(text: c?.proveedor ?? '');
    _marcaCtrl = TextEditingController(text: c?.marca ?? '');
    _precioVentaCtrl = TextEditingController(
      text: c != null && c.precioVenta > 0 ? c.precioVenta.round().toString() : '',
    );
    _categoriaSeleccionada =
        (c?.categoria.isNotEmpty ?? false) ? c!.categoria : null;
  }

  @override
  void dispose() {
    _productoNombreCtrl.dispose();
    _descripcionCtrl.dispose();
    _cantidadCtrl.dispose();
    _totalPagadoCtrl.dispose();
    _proveedorCtrl.dispose();
    _marcaCtrl.dispose();
    _precioVentaCtrl.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es', 'CO'),
    );
    if (elegida != null) {
      setState(() => _fecha = elegida);
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    final cantidad = parseCantidad(_cantidadCtrl.text)!;
    final totalPagado = parsePesos(_totalPagadoCtrl.text)!;

    setState(() => _guardando = true);
    try {
      final compra = Compra(
        id: widget.compra?.id ?? '',
        fecha: _fecha,
        productoNombre: _productoNombreCtrl.text.trim(),
        descripcion: _descripcionCtrl.text.trim(),
        cantidad: cantidad,
        totalPagado: totalPagado,
        proveedor: _proveedorCtrl.text.trim(),
        formaPago: _formaPago,
        categoria: _categoriaSeleccionada ?? '',
        marca: _marcaCtrl.text.trim(),
        precioVenta: parsePesos(_precioVentaCtrl.text) ?? 0,
      );

      if (_esEdicion) {
        await FirestoreService.instance.editarCompra(widget.compra!, compra);
      } else {
        await FirestoreService.instance.registrarCompra(compra);
      }

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _esEdicion ? '✅ Compra actualizada.' : '✅ Compra registrada.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar compra: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categorias =
        widget.categorias.isEmpty ? Categorias.iniciales : widget.categorias;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SplitTextTitle(
                _esEdicion ? '✏️ Editar compra' : '🛒 Registrar compra',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: _elegirFecha,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: '📅 Fecha',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(formatFecha(_fecha)),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _productoNombreCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: '🛍️ Qué compraste (insumo o producto)',
                  hintText: 'Ej: Harina, azúcar, empaques, café...',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Escribe qué compraste' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _categoriaSeleccionada,
                decoration: InputDecoration(
                  labelText: '🏷️ Categoría (opcional)',
                  border: const OutlineInputBorder(),
                  suffixIcon: _categoriaSeleccionada != null
                      ? IconButton(
                          tooltip: 'Quitar categoría',
                          icon: const Icon(Icons.close),
                          onPressed: () =>
                              setState(() => _categoriaSeleccionada = null),
                        )
                      : null,
                ),
                hint: const Text('Sin categoría'),
                items: categorias
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  setState(() => _categoriaSeleccionada = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _marcaCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: '🏭 Marca (opcional)',
                        hintText: 'Ej: Haceb, Samsung, Mabe...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _precioVentaCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: false,
                      ),
                      decoration: const InputDecoration(
                        labelText: '💵 Precio de venta (COP)',
                        hintText: 'Para venderlo de una',
                        prefixText: '\$ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final n = parsePesos(v ?? '');
                        if (n != null && n < 0) return 'Precio inválido';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descripcionCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                                  labelText: '📝 Descripción (opcional)',
                  hintText: 'Ej: Bulto x 50 kg, caja por 12...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cantidadCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: '🔢 Cantidad',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final n = parseCantidad(v ?? '');
                        if (n == null || n <= 0) return 'Mayor a 0';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _totalPagadoCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: false),
                      decoration: const InputDecoration(
                        labelText: '💸 Cuánto pagué (COP)',
                        prefixText: '\$ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final n = parsePesos(v ?? '');
                        if (n == null || n < 0) return 'Valor inválido';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _proveedorCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: '🚚 Proveedor (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _formaPago,
                decoration: const InputDecoration(
                  labelText: '💳 Forma de pago',
                  border: OutlineInputBorder(),
                ),
                items: FormasPago.todas
                    .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _formaPago = v);
                },
              ),
              const SizedBox(height: 16),
              MorphToLoaderButton(
                loading: _guardando,
                onPressed: _guardar,
                label: _esEdicion
                    ? '💾 Guardar cambios'
                    : '✅ Registrar compra',
                color: Colors.red.shade700,
                glow: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
