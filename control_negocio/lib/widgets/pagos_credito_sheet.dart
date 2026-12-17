import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../services/firestore_service.dart';
import '../utils/formato.dart';
import 'efectos_visuales.dart';

/// Abre la hoja para registrar pagos de un crédito:
/// - Muestra cuánto ha pagado, cuánto falta y las cuotas.
/// - Permite registrar un pago (a cuenta) por el monto que sea,
///   sin importar si da más o menos de una cuota.
Future<void> mostrarHojaPagosCredito(
  BuildContext context, {
  required Venta venta,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _HojaPagosCredito(venta: venta),
  );
}

class _HojaPagosCredito extends StatefulWidget {
  final Venta venta;

  const _HojaPagosCredito({required this.venta});

  @override
  State<_HojaPagosCredito> createState() => _HojaPagosCreditoState();
}

class _HojaPagosCreditoState extends State<_HojaPagosCredito> {
  final _montoCtrl = TextEditingController();
  bool _guardando = false;

  late Venta _venta;

  @override
  void initState() {
    super.initState();
    _venta = widget.venta;
  }

  @override
  void dispose() {
    _montoCtrl.dispose();
    super.dispose();
  }

  Future<void> _registrarPago() async {
    final monto = parsePesos(_montoCtrl.text);
    if (monto == null || monto <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escribe un monto válido mayor a 0.')),
      );
      return;
    }
    if (monto > _venta.saldoPendiente) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'El pago no puede ser mayor al saldo pendiente (${formatCOP(_venta.saldoPendiente)}).',
          ),
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      await FirestoreService.instance.registrarPagoCredito(
        venta: _venta,
        monto: monto,
      );
      if (mounted) {
        setState(() {
          _venta = _venta.copyWith(
            abono: (_venta.abono + monto).clamp(0, _venta.totalVenta),
          );
          _montoCtrl.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ Pago de ${formatCOP(monto)} registrado.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al registrar el pago: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  /// Botones rápidos: 1 cuota, o el saldo completo.
  void _rellenarMonto(double valor) {
    _montoCtrl.text = valor.round().toString();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final venta = _venta;
    final saldo = venta.saldoPendiente;
    final pagado = venta.abono;
    final porcentaje =
        venta.totalVenta > 0 ? (pagado / venta.totalVenta) : 0.0;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SplitTextTitle(
              '💰 Pagos del crédito · ${venta.productoNombre}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 6),
            if (venta.nombreCliente.isNotEmpty)
              Text(
                '👤 ${venta.nombreCliente}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const SizedBox(height: 14),

            // Resumen del crédito
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Column(
                children: [
                  _FilaResumen(
                    etiqueta: '💵 Total de la venta',
                    valor: formatCOP(venta.totalVenta),
                  ),
                  _FilaResumen(
                    etiqueta: '✅ Ya pagado',
                    valor: formatCOP(pagado),
                    color: Colors.green.shade800,
                  ),
                  _FilaResumen(
                    etiqueta: '⚠️ Falta por pagar',
                    valor: formatCOP(saldo),
                    color:
                        saldo > 0 ? Colors.red.shade800 : Colors.green.shade800,
                  ),
                  if (venta.numeroCuotas > 1)
                    _FilaResumen(
                      etiqueta:
                          '📅 ${venta.numeroCuotas} cuotas mensuales de',
                      valor: formatCOP(venta.valorCuota),
                    ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: porcentaje.clamp(0, 1),
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(6),
                    backgroundColor: Colors.grey.shade300,
                    color: Colors.green.shade600,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ha pagado el ${(porcentaje * 100).toStringAsFixed(0)}% del crédito',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Registrar nuevo pago
            if (saldo > 0) ...[
              SplitTextTitle(
                '➕ Registrar nuevo pago',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _montoCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: false),
                decoration: const InputDecoration(
                  labelText: '¿Cuánto te dio ahora? (COP)',
                  hintText: 'El monto que sea, ni más ni menos',
                  prefixText: '\$ ',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (venta.numeroCuotas > 1)
                    ActionChip(
                      label: Text('1 cuota: ${formatCOP(venta.valorCuota)}'),
                      onPressed: () => _rellenarMonto(venta.valorCuota),
                    ),
                  ActionChip(
                    label: Text('Todo el saldo: ${formatCOP(saldo)}'),
                    onPressed: () => _rellenarMonto(saldo),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              MorphToLoaderButton(
                loading: _guardando,
                onPressed: _registrarPago,
                label: '💵 Guardar pago',
                color: Colors.green.shade700,
                glow: true,
              ),
            ] else
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Text('🎉', style: TextStyle(fontSize: 24)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '¡Este crédito ya está pagado por completo!',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilaResumen extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final Color? color;

  const _FilaResumen({
    required this.etiqueta,
    required this.valor,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(etiqueta, style: const TextStyle(fontSize: 13)),
          Text(
            valor,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
