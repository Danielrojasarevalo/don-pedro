import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/firestore_service.dart';
import '../utils/formato.dart';
import 'selector_producto.dart';

Future<void> mostrarFormularioVenta(
  BuildContext context, {
  required List<Producto> productos,
  Venta? venta,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => FractionallySizedBox(
      heightFactor: 0.92,
      child: _VentaFormSheet(
        productos: productos,
        venta: venta,
      ),
    ),
  );
}

class _VentaFormSheet extends StatefulWidget {
  final List<Producto> productos;
  final Venta? venta;

  const _VentaFormSheet({
    required this.productos,
    this.venta,
  });

  @override
  State<_VentaFormSheet> createState() => _VentaFormSheetState();
}

class _VentaFormSheetState extends State<_VentaFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _fecha;
  Producto? _productoSeleccionado;

  late final TextEditingController _cantidadCtrl;
  late final TextEditingController _valorUnitarioCtrl;
  late final TextEditingController _totalVentaCtrl;
  late final TextEditingController _clienteCtrl;
  late final TextEditingController _stockMinimoCtrl;

  late String _formaPago;
  late final TextEditingController _abonoCtrl;
  late final TextEditingController _cuotasCtrl;
  late final TextEditingController _cedulaCtrl;
  late final TextEditingController _direccionCtrl;
  late final TextEditingController _codeNombreCtrl;
  late final TextEditingController _codeTelefonoCtrl;
  late final TextEditingController _codeCedulaCtrl;
  late final TextEditingController _codeDireccionCtrl;
  bool _guardando = false;
  bool _actualizandoStockMin = false;

  bool get _esEdicion => widget.venta != null;

  @override
  void initState() {
    super.initState();
    final v = widget.venta;
    _fecha = v?.fecha ?? DateTime.now();
    _formaPago = v?.formaPago ?? FormasPago.efectivo;
    _abonoCtrl = TextEditingController(
      text: v != null && v.abono > 0 ? v.abono.round().toString() : '',
    );
    _cuotasCtrl = TextEditingController(
      text: v != null && v.esCredito && v.numeroCuotas > 1
          ? v.numeroCuotas.toString()
          : '1',
    );
    _cantidadCtrl = TextEditingController(
      text: v != null ? formatCantidad(v.cantidad) : '1',
    );
    _valorUnitarioCtrl = TextEditingController(
      text: v != null ? v.valorUnitario.round().toString() : '',
    );
    _totalVentaCtrl = TextEditingController(
      text: v != null ? v.totalVenta.round().toString() : '',
    );
    _clienteCtrl = TextEditingController(text: v?.nombreCliente ?? '');
    _stockMinimoCtrl = TextEditingController();
    _cedulaCtrl = TextEditingController(text: v?.clienteCedula ?? '');
    _direccionCtrl = TextEditingController(text: v?.clienteDireccion ?? '');
    _codeNombreCtrl = TextEditingController(text: v?.codeudorNombre ?? '');
    _codeTelefonoCtrl = TextEditingController(text: v?.codeudorTelefono ?? '');
    _codeCedulaCtrl = TextEditingController(text: v?.codeudorCedula ?? '');
    _codeDireccionCtrl =
        TextEditingController(text: v?.codeudorDireccion ?? '');

    if (v != null) {
      for (final p in widget.productos) {
        if (p.id == v.productoId) {
          _productoSeleccionado = p;
          _stockMinimoCtrl.text = formatCantidad(p.stockMinimo);
          break;
        }
      }
    }
  }

  @override
  void dispose() {
    _cantidadCtrl.dispose();
    _valorUnitarioCtrl.dispose();
    _totalVentaCtrl.dispose();
    _clienteCtrl.dispose();
    _abonoCtrl.dispose();
    _cuotasCtrl.dispose();
    _stockMinimoCtrl.dispose();
    _cedulaCtrl.dispose();
    _direccionCtrl.dispose();
    _codeNombreCtrl.dispose();
    _codeTelefonoCtrl.dispose();
    _codeCedulaCtrl.dispose();
    _codeDireccionCtrl.dispose();
    super.dispose();
  }

  void _recalcularTotal() {
    final cant = parseCantidad(_cantidadCtrl.text);
    final unit = parsePesos(_valorUnitarioCtrl.text);
    if (cant != null && unit != null) {
      _totalVentaCtrl.text = (cant * unit).round().toString();
    }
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
      titulo: 'Producto vendido',
    );
    if (elegido != null) {
      setState(() {
        _productoSeleccionado = elegido;
        _valorUnitarioCtrl.text = elegido.precioVenta.round().toString();
        _stockMinimoCtrl.text = formatCantidad(elegido.stockMinimo);
        _recalcularTotal();
      });
    }
  }

  Future<void> _guardarStockMinimoDesdeVentas() async {
    final prod = _productoSeleccionado;
    if (prod == null) return;
    final nuevoMin = parseCantidad(_stockMinimoCtrl.text);
    if (nuevoMin == null || nuevoMin < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escribe un stock mínimo válido.')),
      );
      return;
    }

    setState(() => _actualizandoStockMin = true);
    try {
      await FirestoreService.instance.actualizarStockMinimo(prod.id, nuevoMin);
      setState(() {
        _productoSeleccionado = prod.copyWith(stockMinimo: nuevoMin);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Stock mínimo de ${prod.nombre} actualizado a ${formatCantidad(nuevoMin)} ${prod.unidadMedida}.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al actualizar stock mínimo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _actualizandoStockMin = false);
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
    final valorUnitario = parsePesos(_valorUnitarioCtrl.text)!;
    final totalVenta = parsePesos(_totalVentaCtrl.text)!;

    setState(() => _guardando = true);
    try {
      // Si el usuario cambió el stock mínimo en la casilla, también lo guardamos.
      final nuevoMin = parseCantidad(_stockMinimoCtrl.text);
      if (nuevoMin != null &&
          nuevoMin >= 0 &&
          nuevoMin != _productoSeleccionado!.stockMinimo) {
        await FirestoreService.instance.actualizarStockMinimo(
          _productoSeleccionado!.id,
          nuevoMin,
        );
      }

      final venta = Venta(
        id: widget.venta?.id ?? '',
        fecha: _fecha,
        productoId: _productoSeleccionado!.id,
        productoNombre: _productoSeleccionado!.nombre,
        cantidad: cantidad,
        valorUnitario: valorUnitario,
        totalVenta: totalVenta,
        nombreCliente: _clienteCtrl.text.trim(),
        formaPago: _formaPago,
        abono: _formaPago == FormasPago.credito
            ? (parsePesos(_abonoCtrl.text) ?? 0)
            : 0,
        numeroCuotas: _formaPago == FormasPago.credito
            ? (int.tryParse(_cuotasCtrl.text) ?? 1).clamp(1, 60)
            : 1,
        clienteCedula: _cedulaCtrl.text.trim(),
        clienteDireccion: _direccionCtrl.text.trim(),
        codeudorNombre: _formaPago == FormasPago.credito
            ? _codeNombreCtrl.text.trim()
            : '',
        codeudorTelefono: _formaPago == FormasPago.credito
            ? _codeTelefonoCtrl.text.trim()
            : '',
        codeudorCedula: _formaPago == FormasPago.credito
            ? _codeCedulaCtrl.text.trim()
            : '',
        codeudorDireccion: _formaPago == FormasPago.credito
            ? _codeDireccionCtrl.text.trim()
            : '',
      );

      final ResultadoVenta resultado = _esEdicion
          ? await FirestoreService.instance.editarVenta(widget.venta!, venta)
          : await FirestoreService.instance.registrarVenta(venta);

      if (!mounted) return;
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);

      // Guardamos el contexto raíz antes de cerrar el modal para poder mostrar el aviso.
      final rootContext = navigator.context;
      navigator.pop();

      if (resultado.quedaEscaso) {
        await showDialog<void>(
          context: rootContext,
          builder: (dCtx) => AlertDialog(
            icon: const Icon(
              Icons.warning_amber_rounded,
              color: Colors.red,
              size: 44,
            ),
            title: const Text(
              '¡Stock bajo!',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
            content: Text(
              'Quedan pocas unidades de ${resultado.productoNombre}, toca comprar.\n\n'
              'Disponible actual: ${formatCantidad(resultado.nuevoStock)} ${resultado.unidadMedida}\n'
              'Stock mínimo: ${formatCantidad(resultado.stockMinimo)} ${resultado.unidadMedida}',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dCtx).pop(),
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Entendido'),
              ),
            ],
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              _esEdicion
                  ? 'Venta actualizada y stock ajustado.'
                  : 'Venta registrada. Se descontó del inventario.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade700,
            content: Text(e.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final prod = _productoSeleccionado;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _esEdicion ? '✏️ Editar venta' : '💵 Registrar venta',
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
                    prod == null
                        ? (widget.venta?.productoNombre.isNotEmpty == true
                            ? widget.venta!.productoNombre
                            : 'Toca para buscar y elegir producto...')
                        : '${prod.nombre} (disp: ${formatCantidad(prod.cantidadDisponible)} ${prod.unidadMedida})',
                    style: TextStyle(
                      color: prod == null ? Colors.grey.shade700 : null,
                    ),
                  ),
                ),
              ),
              if (prod != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: prod.estaEscaso
                        ? Colors.red.shade50
                        : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: prod.estaEscaso
                          ? Colors.red.shade200
                          : Colors.green.shade200,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Disponible: ${formatCantidad(prod.cantidadDisponible)} ${prod.unidadMedida}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: prod.estaEscaso
                              ? Colors.red.shade800
                              : Colors.green.shade900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _stockMinimoCtrl,
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Stock mínimo (${prod.unidadMedida})',
                                isDense: true,
                                filled: true,
                                fillColor: Colors.white,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _actualizandoStockMin
                                ? null
                                : _guardarStockMinimoDesdeVentas,
                            child: _actualizandoStockMin
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text('Guardar mínimo'),
                          ),
                        ],
                      ),
                    ],
                  ),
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
                      decoration: InputDecoration(
                        labelText: 'Cantidad',
                        suffixText: prod?.unidadMedida,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (_) => _recalcularTotal(),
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
                      controller: _valorUnitarioCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: false),
                      decoration: const InputDecoration(
                        labelText: 'Valor unitario (COP)',
                        prefixText: '\$ ',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => _recalcularTotal(),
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
                controller: _totalVentaCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: false),
                decoration: const InputDecoration(
                  labelText: 'Total de la venta (COP)',
                  prefixText: '\$ ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = parsePesos(v ?? '');
                  if (n == null || n < 0) return 'Total inválido';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _clienteCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nombre del cliente (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cedulaCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: '🪪 Cédula (opcional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _direccionCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: '🏠 Dirección (opcional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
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
              if (_formaPago == FormasPago.credito) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _abonoCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: false),
                  decoration: const InputDecoration(
                    labelText: '💰 Abono inicial del crédito (COP)',
                    hintText: 'Cuánto paga el cliente hoy',
                    prefixText: '\$ ',
                    border: OutlineInputBorder(),
                    helperText:
                        'El resto queda como saldo pendiente en el historial',
                  ),
                  validator: (v) {
                    final n = parsePesos(v ?? '');
                    if (n == null || n < 0) return 'Abono inválido';
                    final total = parsePesos(_totalVentaCtrl.text) ?? 0;
                    if (n > total) return 'El abono no puede ser mayor al total';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cuotasCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: false),
                  decoration: const InputDecoration(
                    labelText: '📅 ¿A cuántos meses / cuotas?',
                    hintText: 'Ej: 2, 3, 6 meses',
                    border: OutlineInputBorder(),
                    helperText: 'Se calcula cuánto paga por cada cuota',
                  ),
                  validator: (v) {
                    final n = int.tryParse(v ?? '');
                    if (n == null || n < 1) return 'Mínimo 1 cuota';
                    if (n > 60) return 'Máximo 60 cuotas';
                    return null;
                  },
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                _SeccionTituloCredito('👤 Segunda persona del crédito (opcional)'),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _codeNombreCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                    hintText: 'Ej: codeudor, fiador, familiar',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _codeTelefonoCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: '📱 Teléfono',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _codeCedulaCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: '🪪 Cédula',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _codeDireccionCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: '🏠 Dirección',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                // Valor de cada cuota calculado en vivo
                Builder(
                  builder: (context) {
                    final total = parsePesos(_totalVentaCtrl.text) ?? 0;
                    final abono = parsePesos(_abonoCtrl.text) ?? 0;
                    final cuotas = int.tryParse(_cuotasCtrl.text) ?? 1;
                    final saldo = (total - abono).clamp(0, total);
                    if (saldo <= 0) {
                      return Container(
                        margin: const EdgeInsets.only(top: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.green.shade300),
                        ),
                        child: const Text(
                          '✅ El abono cubre todo el crédito.',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      );
                    }
                    final cuota = cuotas > 0 ? saldo / cuotas : saldo;
                    return Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Text(
                        '💵 Cada cuota queda en: ${formatCOP(cuota)}\n'
                        'Saldo a pagar: ${formatCOP(saldo)} en $cuotas cuota${cuotas > 1 ? 's' : ''} mensual${cuotas > 1 ? 'es' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _guardando ? null : _guardar,
                icon: _guardando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(
                  _guardando
                      ? 'Guardando...'
                      : (_esEdicion ? '💾 Guardar cambios' : '✅ Registrar venta'),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Título de sección para la parte del crédito (segunda persona).
class _SeccionTituloCredito extends StatelessWidget {
  final String texto;

  const _SeccionTituloCredito(this.texto);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: Colors.amber.shade900,
        ),
      ),
    );
  }
}
