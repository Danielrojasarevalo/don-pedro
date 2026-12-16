import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/firestore_service.dart';
import '../utils/formato.dart';
import 'efectos_visuales.dart';

Future<void> mostrarFormularioProducto(
  BuildContext context, {
  Producto? producto,
  List<String> categorias = const [],
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _ProductoFormSheet(
      producto: producto,
      categorias: categorias,
    ),
  );
}

class _ProductoFormSheet extends StatefulWidget {
  final Producto? producto;
  final List<String> categorias;

  const _ProductoFormSheet({
    this.producto,
    this.categorias = const [],
  });

  @override
  State<_ProductoFormSheet> createState() => _ProductoFormSheetState();
}

class _ProductoFormSheetState extends State<_ProductoFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _categoriaCtrl;
  late final TextEditingController _marcaCtrl;
  late final TextEditingController _precioCtrl;
  late final TextEditingController _cantidadCtrl;
  late final TextEditingController _stockMinCtrl;
  late final TextEditingController _otraUnidadCtrl;

  late String _unidadSeleccionada;
  late String _categoriaSeleccionada;
  bool _guardando = false;

  bool get _esEdicion => widget.producto != null;

  @override
  void initState() {
    super.initState();
    final p = widget.producto;
    _nombreCtrl = TextEditingController(text: p?.nombre ?? '');
    _categoriaCtrl = TextEditingController();
    _marcaCtrl = TextEditingController(text: p?.marca ?? '');
    _precioCtrl = TextEditingController(
      text: p != null ? p.precioVenta.round().toString() : '',
    );
    _cantidadCtrl = TextEditingController(
      text: p != null ? formatCantidad(p.cantidadDisponible) : '0',
    );
    _stockMinCtrl = TextEditingController(
      text: p != null ? formatCantidad(p.stockMinimo) : '1',
    );

    final unidadActual = p?.unidadMedida ?? UnidadesMedida.unidad;
    if (UnidadesMedida.sugeridas.contains(unidadActual) && unidadActual != UnidadesMedida.otra) {
      _unidadSeleccionada = unidadActual;
      _otraUnidadCtrl = TextEditingController();
    } else {
      _unidadSeleccionada = UnidadesMedida.otra;
      _otraUnidadCtrl = TextEditingController(text: unidadActual);
    }
    _categoriaSeleccionada =
        (p?.categoria.isNotEmpty ?? false) ? p!.categoria : Categorias.iniciales.first;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _categoriaCtrl.dispose();
    _marcaCtrl.dispose();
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
    final unidad = _unidadSeleccionada == UnidadesMedida.otra
        ? _otraUnidadCtrl.text.trim()
        : _unidadSeleccionada;

    setState(() => _guardando = true);
    try {
      final producto = Producto(
        id: widget.producto?.id ?? '',
        nombre: _nombreCtrl.text.trim(),
        categoria: _categoriaSeleccionada,
        marca: _marcaCtrl.text.trim(),
        precioVenta: precio,
        unidadMedida: unidad.isEmpty ? UnidadesMedida.unidad : unidad,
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

  /// Ventanita para escribir el nombre de una categoría nueva y guardarla.
  Future<void> _agregarNuevaCategoria() async {
    _categoriaCtrl.clear();
    final nombre = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('➕ Nueva categoría'),
        content: TextField(
          controller: _categoriaCtrl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Ej: Muebles de oficina, Decoración...',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(_categoriaCtrl.text),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (nombre == null || nombre.trim().isEmpty) return;
    final limpio = nombre.trim();
    final existentes = widget.categorias.isEmpty
        ? Categorias.iniciales
        : widget.categorias;
    final yaExiste = existentes.any(
      (c) => c.toLowerCase() == limpio.toLowerCase(),
    );
    if (yaExiste) {
      if (mounted) {
        setState(() => _categoriaSeleccionada = limpio);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ℹ️ La categoría "$limpio" ya existe.')),
        );
      }
      return;
    }
    try {
      await FirestoreService.instance.agregarCategoria(nombre);
      if (mounted) {
        setState(() => _categoriaSeleccionada = nombre.trim());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ Categoría "$nombre" agregada.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar categoría: $e')),
        );
      }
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
                _esEdicion ? '✏️ Editar producto' : '📦 Nuevo producto en venta',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 14),
              // ---------- INFORMACIÓN DEL PRODUCTO ----------
              _SeccionTitulo('📋 Información del producto'),
              const SizedBox(height: 10),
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
              DropdownButtonFormField<String>(
                value: _categoriaSeleccionada,
                decoration: const InputDecoration(
                  labelText: '🏷️ Categoría',
                  border: OutlineInputBorder(),
                ),
                items: categorias
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _categoriaSeleccionada = v);
                },
              ),
              const SizedBox(height: 10),
              LiquidFillButton(
                label: '➕ Agregar nueva categoría',
                baseColor: const Color(0xFF1B5E20),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                onPressed: _agregarNuevaCategoria,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _marcaCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: '🏭 Marca (opcional)',
                  hintText: 'Ej: Haceb, Samsung, LG, Challenger, Mabe...',
                  border: OutlineInputBorder(),
                ),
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
              const SizedBox(height: 18),

              // ---------- CONTROL DE INVENTARIO ----------
              _SeccionTitulo('📦 Control de inventario'),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _unidadSeleccionada,
                decoration: const InputDecoration(
                  labelText: '📏 Unidad de medida',
                  border: OutlineInputBorder(),
                ),
                items: UnidadesMedida.sugeridas
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _unidadSeleccionada = v);
                },
              ),
              if (_unidadSeleccionada == UnidadesMedida.otra) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _otraUnidadCtrl,
                  decoration: const InputDecoration(
                    labelText: '✍️ Escribe la unidad de medida',
                    hintText: 'Ej: Juego de 4, Rollo, Metro...',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (_unidadSeleccionada == UnidadesMedida.otra &&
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

/// Título de sección dentro del formulario (Información / Control de inventario).
class _SeccionTitulo extends StatelessWidget {
  final String texto;

  const _SeccionTitulo(this.texto);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.green.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.shade300),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: Colors.green.shade900,
        ),
      ),
    );
  }
}
