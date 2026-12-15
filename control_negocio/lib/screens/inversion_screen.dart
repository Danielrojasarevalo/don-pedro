import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../utils/formato.dart';
import '../widgets/efectos_visuales.dart';

/// Pantalla de Inversión: muestra cuánto se ha invertido en compras,
/// cuánto se ha recuperado con las ventas y la rentabilidad del negocio.
class InversionScreen extends StatelessWidget {
  final List<Producto> productos;
  final List<Compra> compras;
  final List<Venta> ventas;

  const InversionScreen({
    super.key,
    required this.productos,
    required this.compras,
    required this.ventas,
  });

  @override
  Widget build(BuildContext context) {
    final totalInvertido =
        compras.fold<double>(0, (s, c) => s + c.totalPagado);
    final totalRecuperado =
        ventas.fold<double>(0, (s, v) => s + v.totalVenta);

    // Valor del inventario actual (a precio de venta).
    final valorInventario = productos.fold<double>(
      0,
      (s, p) => s + (p.cantidadDisponible * p.precioVenta),
    );

    final ganancia = totalRecuperado - totalInvertido;
    final rentabilidad =
        totalInvertido > 0 ? (ganancia / totalInvertido) * 100 : 0.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Banner principal
        GlowBorderContainer(
          glowColor: const Color(0xFF2E7D32),
          borderRadius: BorderRadius.circular(16),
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
                const Text('💼', style: TextStyle(fontSize: 34)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SplitTextTitle(
                        '💼 Mi Inversión',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const VariableWeightText(
                        '✨ Cuánto puse y cuánto he recuperado',
                        fontSize: 13,
                        color: Colors.white70,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        _TarjetaInversion(
          titulo: '📥 Total invertido (compras)',
          subtitulo: '🛒 Dinero que puse en el negocio (${compras.length} compras)',
          valorNum: totalInvertido,
          color: Colors.red.shade700,
          fondo: Colors.red.shade50,
          emoji: '📉',
        ),
        const SizedBox(height: 12),

        _TarjetaInversion(
          titulo: '📤 Total recuperado (ventas)',
          subtitulo: '🤝 Dinero que ya volvió a mi bolsillo (${ventas.length} ventas)',
          valorNum: totalRecuperado,
          color: Colors.green.shade700,
          fondo: Colors.green.shade50,
          emoji: '📈',
        ),
        const SizedBox(height: 12),

        _TarjetaInversion(
          titulo: '📦 Inventario actual (a precio de venta)',
          subtitulo:
              '🏬 Lo que vale hoy lo que tengo en stock (${productos.length} productos)',
          valorNum: valorInventario,
          color: Colors.deepPurple.shade700,
          fondo: Colors.deepPurple.shade50,
          emoji: '🏷️',
        ),
        const SizedBox(height: 12),

        _TarjetaInversion(
          titulo: ganancia >= 0
              ? '💰 Ganancia de mi inversión'
              : '⚠️ Aún no recupero la inversión',
          subtitulo: ganancia >= 0
              ? '🎉 La inversión ya dejó ganancia'
              : 'Faltan ${formatCOP(totalInvertido - totalRecuperado)} para recuperar lo invertido',
          valorNum: ganancia,
          color: ganancia >= 0 ? Colors.blue.shade800 : Colors.red.shade900,
          fondo: ganancia >= 0 ? Colors.blue.shade50 : Colors.red.shade50,
          emoji: ganancia >= 0 ? '🏆' : '⏳',
        ),
        const SizedBox(height: 12),

        // Rentabilidad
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
                    const Text('📊', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Rentabilidad de la inversión: '
                        '${rentabilidad >= 0 ? '+' : ''}${rentabilidad.toStringAsFixed(1)}%',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: rentabilidad.clamp(-100, 200) / 200 + 0.5,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(6),
                  backgroundColor: Colors.grey.shade300,
                  color: rentabilidad >= 0
                      ? Colors.green.shade600
                      : Colors.red.shade600,
                ),
                const SizedBox(height: 8),
                Text(
                  rentabilidad >= 0
                      ? 'Por cada \$100.000 invertidos, gané \$${(rentabilidad).toStringAsFixed(0)}.'
                      : 'Sigue vendiendo para recuperar tu inversión.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _TarjetaInversion extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final double valorNum;
  final Color color;
  final Color fondo;
  final String emoji;

  const _TarjetaInversion({
    required this.titulo,
    required this.subtitulo,
    required this.valorNum,
    required this.color,
    required this.fondo,
    required this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    return GlowBorderContainer(
      glowColor: color,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: fondo,
        padding: const EdgeInsets.all(14),
        child: Row(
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
      ),
    );
  }
}
