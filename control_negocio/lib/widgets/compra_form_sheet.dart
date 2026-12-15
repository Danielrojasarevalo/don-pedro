import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/firestore_service.dart';
import '../utils/formato.dart';
import 'efectos_visuales.dart';
import 'selector_producto.dart';

Future<void> mostrarFormularioCompra(
  BuildContext context, {
  required List<Producto> productos,
  Compra? compra,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _CompraFormSheet(
      productos: productos,
      compra: compra,
    ),
  );
}

class _CompraFormSheet extends StatefulWidget {
  final List<Producto> productos;
  final Compra? compra;

  const _CompraFormSheet({
    required this.productos,
    this.compra,
  });

  @override
  State<_CompraFormSheet> createState() => _CompraFormSheetState();
}

class _CompraFormSheetState extends State<_CompraFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _fecha;
  Producto? _productoSeleccionado;
  late final TextEditingController _descripcionCtrl;
  late final TextEditingController _cantidadCtrl;
  late final TextEditingController _totalPagadoCtrl;
  late final TextEditingController _proveedorCtrl;
  late String _formaPago;
  bool _guardando = false;

  bool get _esEdicion => widget.compra != null;

  @override
  void initState() {
    super.initState();
    final c = widget.compra;
    _fecha = c?.fecha ?? DateTime.now();
    _formaPago = c?.formaPago ?? FormasPago.efectivo;
    _descripcionCtrl = TextEditingController(text: c?.descripcion ?? '');
    _cantidadCtrl = TextEditingController(
      text: c != null ? formatCantidad(c.cantidad) : '',
    );
    _totalPagadoCtrl = TextEditingController(
      text: c != null ? c.totalPagado.round().toString() : '',
    );
    _proveedorCtrl = TextEditingController(text: c?.proveedor ?? '');

    if (c != null) {
      for (final p in widget.productos) {
        if (p.id == c.productoId) {
          _productoSeleccionado = p;
          break;
        }
      }
    }
  }

  @override
  void dispose() {
    _descripcionCtrl.dispose();
    _cantidadCtrl.dispose();
    _totalPagadoCtrl.dispose();
    _proveedorCtrl.dispose();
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

  Future<void> _elegirProducto() async {
    if (widget.productos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Primero crea al menos un producto en "Productos".'),
        ),
      );
      return;
    }
    final elegido = await seleccionarProductoModal(
      context,
      widget.productos,
      titulo: 'Producto comprado',
    );
    if (elegido != null) {
      setState(() => _productoSeleccionado = elegido);
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_productoSeleccionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona un producto de la lista.')),
      );
      return;
    }

    final cantidad = parseCantidad(_cantidadCtrl.text)!;
    final totalPagado = parsePesos(_totalPagadoCtrl.text)!;

    setState(() => _guardando = true);
    try {
      final compra = Compra(
        id: widget.compra?.id ?? '',
        fecha: _fecha,
        productoId: _productoSeleccionado!.id,
        productoNombre: _productoSeleccionado!.nombre,
        descripcion: _descripcionCtrl.text.trim(),
        cantidad: cantidad,
        totalPagado: totalPagado,
        proveedor: _proveedorCtrl.text.trim(),
        formaPago: _formaPago,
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
              _esEdicion
                  ? 'Compra actualizada y stock ajustado.'
                  : 'Compra registrada. Se sumó al inventario.',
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
                    labelText: 'Fecha',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(formatFecha(_fecha)),
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _elegirProducto,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Producto',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.search),
                  ),
                  child: Text(
                    _productoSeleccionado == null
                        ? (widget.compra?.productoNombre.isNotEmpty == true
                            ? widget.compra!.productoNombre
                            : 'Toca para buscar y elegir producto...')
                        : '${_productoSeleccionado!.nombre} (disp: ${formatCantidad(_productoSeleccionado!.cantidadDisponible)} ${_productoSeleccionado!.unidadMedida})',
                    style: TextStyle(
                      color: _productoSeleccionado == null
                          ? Colors.grey.shade700
                          : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descripcionCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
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
                      decoration: InputDecoration(
                        labelText: 'Cantidad',
                        suffixText: _productoSeleccionado?.unidadMedida,
                        border: const OutlineInputBorder(),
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
                        labelText: 'Cuánto pagué (COP)',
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
                  labelText: 'Proveedor',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Escribe el proveedor' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _formaPago,
                decoration: const InputDecoration(
                  labelText: 'Forma de pago',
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
