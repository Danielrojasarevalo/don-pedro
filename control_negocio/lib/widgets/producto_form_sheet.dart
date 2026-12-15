import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/firestore_service.dart';
import '../utils/formato.dart';
import 'efectos_visuales.dart';

Future<void> mostrarFormularioProducto(
  BuildContext context, {
  Producto? producto,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _ProductoFormSheet(producto: producto),
  );
}

class _ProductoFormSheet extends StatefulWidget {
  final Producto? producto;

  const _ProductoFormSheet({this.producto});

  @override
  State<_ProductoFormSheet> createState() => _ProductoFormSheetState();
}

class _ProductoFormSheetState extends State<_ProductoFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _precioCtrl;
  late final TextEditingController _cantidadCtrl;
  late final TextEditingController _stockMinCtrl;
  late final TextEditingController _otraUnidadCtrl;

  late String _unidadSeleccionada;
  bool _guardando = false;

  bool get _esEdicion => widget.producto != null;

  @override
  void initState() {
    super.initState();
    final p = widget.producto;
    _nombreCtrl = TextEditingController(text: p?.nombre ?? '');
    _precioCtrl = TextEditingController(
      text: p != null ? p.precioVenta.round().toString() : '',
    );
    _cantidadCtrl = TextEditingController(
      text: p != null ? formatCantidad(p.cantidadDisponible) : '0',
    );
    _stockMinCtrl = TextEditingController(
      text: p != null ? formatCantidad(p.stockMinimo) : '5',
    );

    final unidadActual = p?.unidadMedida ?? 'unidades';
    if (UnidadesMedida.sugeridas.contains(unidadActual) && unidadActual != 'otra') {
      _unidadSeleccionada = unidadActual;
      _otraUnidadCtrl = TextEditingController();
    } else {
      _unidadSeleccionada = 'otra';
      _otraUnidadCtrl = TextEditingController(text: unidadActual);
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _precioCtrl.dispose();
    _cantidadCtrl.dispose();
    _stockMinCtrl.dispose();
    _otraUnidadCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    final precio = parsePesos(_precioCtrl.text) ?? 0;
    final cantidad = parseCantidad(_cantidadCtrl.text) ?? 0;
    final stockMin = parseCantidad(_stockMinCtrl.text) ?? 0;
    final unidad = _unidadSeleccionada == 'otra'
        ? _otraUnidadCtrl.text.trim()
        : _unidadSeleccionada;

    setState(() => _guardando = true);
    try {
      final producto = Producto(
        id: widget.producto?.id ?? '',
        nombre: _nombreCtrl.text.trim(),
        precioVenta: precio,
        unidadMedida: unidad.isEmpty ? 'unidades' : unidad,
        cantidadDisponible: cantidad,
        stockMinimo: stockMin,
      );

      if (_esEdicion) {
        await FirestoreService.instance.editarProducto(producto);
      } else {
        await FirestoreService.instance.agregarProducto(producto);
      }

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _esEdicion ? 'Producto actualizado.' : 'Producto guardado.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                _esEdicion ? '✏️ Editar producto' : '📦 Nuevo producto en venta',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nombreCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nombre del producto',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Escribe el nombre' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _precioCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: false),
                decoration: const InputDecoration(
                  labelText: 'Precio de venta (COP)',
                  prefixText: '\$ ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = parsePesos(v ?? '');
                  if (n == null || n < 0) return 'Ingresa un precio válido';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _unidadSeleccionada,
                decoration: const InputDecoration(
                  labelText: 'Unidad de medida',
                  border: OutlineInputBorder(),
                ),
                items: UnidadesMedida.sugeridas
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _unidadSeleccionada = v);
                },
              ),
              if (_unidadSeleccionada == 'otra') ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _otraUnidadCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Escribe la unidad de medida',
                    hintText: 'Ej: arrobas, docenas, frascos',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (_unidadSeleccionada == 'otra' &&
                        (v == null || v.trim().isEmpty)) {
                      return 'Escribe la unidad de medida';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cantidadCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Cantidad disponible',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final n = parseCantidad(v ?? '');
                        if (n == null || n < 0) return 'Cantidad inválida';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stockMinCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Stock mínimo',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final n = parseCantidad(v ?? '');
                        if (n == null || n < 0) return 'Mínimo inválido';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              MorphToLoaderButton(
                loading: _guardando,
                onPressed: _guardar,
                label: _esEdicion
                    ? '💾 Guardar cambios'
                    : '✅ Guardar producto',
                color: const Color(0xFF1B5E20),
                glow: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
