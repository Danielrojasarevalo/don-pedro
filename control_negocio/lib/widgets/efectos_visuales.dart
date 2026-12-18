import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/formato.dart';

/// Título animado letra por letra (Split Text).
class SplitTextTitle extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration duration;
  final TextAlign textAlign;

  const SplitTextTitle(
    this.text, {
    super.key,
    this.style,
    this.duration = const Duration(milliseconds: 650),
    this.textAlign = TextAlign.start,
  });

  @override
  State<SplitTextTitle> createState() => _SplitTextTitleState();
}

class _SplitTextTitleState extends State<SplitTextTitle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..forward();
  }

  @override
  void didUpdateWidget(covariant SplitTextTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chars = widget.text.runes.map(String.fromCharCode).toList();
    if (chars.isEmpty) return const SizedBox.shrink();

    final baseStyle = widget.style ?? DefaultTextStyle.of(context).style;
    final total = chars.length;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Wrap(
          alignment: switch (widget.textAlign) {
            TextAlign.center => WrapAlignment.center,
            TextAlign.right || TextAlign.end => WrapAlignment.end,
            _ => WrapAlignment.start,
          },
          children: List.generate(total, (i) {
            final start = (i / total) * 0.65;
            final end = (start + 0.35).clamp(0.0, 1.0);
            final t = CurvedAnimation(
              parent: _controller,
              curve: Interval(start, end, curve: Curves.easeOutBack),
            ).value;

            return Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 10),
                child: Text(
                  chars[i],
                  style: baseStyle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// Texto con peso tipográfico variable animado (Variable Weight).
class VariableWeightText extends StatefulWidget {
  final String text;
  final double fontSize;
  final Color? color;
  final TextAlign textAlign;
  final FontWeight minWeight;
  final FontWeight maxWeight;

  const VariableWeightText(
    this.text, {
    super.key,
    this.fontSize = 14,
    this.color,
    this.textAlign = TextAlign.start,
    this.minWeight = FontWeight.w300,
    this.maxWeight = FontWeight.w800,
  });

  @override
  State<VariableWeightText> createState() => _VariableWeightTextState();
}

class _VariableWeightTextState extends State<VariableWeightText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        final weight = FontWeight.lerp(widget.minWeight, widget.maxWeight, t);
        return Text(
          widget.text,
          textAlign: widget.textAlign,
          style: TextStyle(
            fontSize: widget.fontSize,
            color: widget.color,
            fontWeight: weight,
            letterSpacing: 0.2 + (t * 0.4),
          ),
        );
      },
    );
  }
}

/// Efecto odómetro para precios en pesos colombianos (COP).
class OdometerPrice extends StatelessWidget {
  final num value;
  final TextStyle? style;
  final Duration duration;
  final String prefix;

  const OdometerPrice({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 650),
    this.prefix = '',
  });

  @override
  Widget build(BuildContext context) {
    final texto = '$prefix${formatCOP(value)}';
    final effectiveStyle = DefaultTextStyle.of(context).style.merge(style);
    final chars = texto.runes.map(String.fromCharCode).toList();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(chars.length, (index) {
        final ch = chars[index];
        final digit = int.tryParse(ch);
        if (digit == null) {
          return Text(ch, style: effectiveStyle);
        }
        // Key basada en distancia desde la derecha para alinear unidades, decenas, miles...
        final posFromRight = chars.length - index;
        return _OdometerDigit(
          key: ValueKey('od-$posFromRight'),
          digit: digit,
          style: effectiveStyle,
          duration: duration,
        );
      }),
    );
  }
}

class _OdometerDigit extends StatelessWidget {
  final int digit;
  final TextStyle style;
  final Duration duration;

  const _OdometerDigit({
    super.key,
    required this.digit,
    required this.style,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    final fontSize = style.fontSize ?? 14;
    final lineHeight = fontSize * 1.25;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: digit.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animVal, _) {
        final base = animVal.floor().clamp(0, 9);
        final next = (base + 1).clamp(0, 9);
        final frac = animVal - base;

        return ClipRect(
          child: SizedBox(
            height: lineHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(0, -frac * lineHeight),
                  child: Text(
                    '$base',
                    style: style.copyWith(height: 1.25),
                  ),
                ),
                if (frac > 0.001)
                  Transform.translate(
                    offset: Offset(0, (1 - frac) * lineHeight),
                    child: Text(
                      '$next',
                      style: style.copyWith(height: 1.25),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Contenedor con borde luminoso animado (Glow Border) en el color protagonista.
class GlowBorderContainer extends StatefulWidget {
  final Widget child;
  final Color glowColor;
  final BorderRadius borderRadius;
  final bool enabled;

  const GlowBorderContainer({
    super.key,
    required this.child,
    required this.glowColor,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.enabled = true,
  });

  @override
  State<GlowBorderContainer> createState() => _GlowBorderContainerState();
}

class _GlowBorderContainerState extends State<GlowBorderContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Container(
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            border: Border.all(
              color: Color.lerp(
                widget.glowColor.withValues(alpha: 0.45),
                widget.glowColor,
                t,
              )!,
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.glowColor.withValues(alpha: 0.18 + (t * 0.25)),
                blurRadius: 8 + (t * 10),
                spreadRadius: 0.5 + (t * 1.5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: widget.borderRadius,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Botón con relleno líquido animado al presionarlo o pasar el cursor (Liquid Fill).
class LiquidFillButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final String label;
  final Color baseColor;
  final Color? fillColor;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  const LiquidFillButton({
    super.key,
    required this.onPressed,
    required this.label,
    required this.baseColor,
    this.fillColor,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
  });

  @override
  State<LiquidFillButton> createState() => _LiquidFillButtonState();
}

class _LiquidFillButtonState extends State<LiquidFillButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (widget.onPressed == null) return;
    // Acción inmediata: la animación es solo decorativa y no debe
    // bloquear ni retrasar la apertura de formularios.
    widget.onPressed?.call();
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final fill = widget.fillColor ?? widget.baseColor;
    final disabled = widget.onPressed == null;

    return MouseRegion(
      cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) {
        if (disabled) return;
        setState(() => _hovered = true);
        _controller.forward();
      },
      onExit: (_) {
        setState(() => _hovered = false);
        _controller.reverse();
      },
      child: GestureDetector(
        onTap: _handleTap,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_controller.value);
            final textColor = Color.lerp(
              widget.baseColor,
              Colors.white,
              t > 0.45 ? 1.0 : t * 1.8,
            );

            return ClipRRect(
              borderRadius: widget.borderRadius,
              child: CustomPaint(
                painter: _LiquidWavePainter(
                  progress: t,
                  color: fill,
                  backgroundColor: widget.baseColor.withValues(alpha: 0.12),
                ),
                child: Container(
                  padding: widget.padding,
                  decoration: BoxDecoration(
                    borderRadius: widget.borderRadius,
                    border: Border.all(
                      color: widget.baseColor.withValues(alpha: 0.65),
                      width: 1.4,
                    ),
                  ),
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: disabled ? Colors.grey : textColor,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LiquidWavePainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color backgroundColor;

  const _LiquidWavePainter({
    required this.progress,
    required this.color,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = backgroundColor,
    );

    if (progress <= 0.001) return;

    final path = Path();
    final fillTop = size.height * (1.0 - progress);
    final amp = (1.0 - (progress - 0.5).abs() * 2) * 5.0;

    path.moveTo(0, size.height);
    path.lineTo(0, fillTop);

    const steps = 20;
    for (int i = 0; i <= steps; i++) {
      final x = (i / steps) * size.width;
      final wave = math.sin((i / steps) * math.pi * 2 + progress * math.pi * 3) * amp;
      path.lineTo(x, fillTop + wave);
    }

    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Botón que se transforma en un círculo cargando al guardar o descargar (Morph to Loader).
class MorphToLoaderButton extends StatelessWidget {
  final bool loading;
  final VoidCallback? onPressed;
  final String label;
  final Color color;
  final bool glow;

  const MorphToLoaderButton({
    super.key,
    required this.loading,
    required this.onPressed,
    required this.label,
    required this.color,
    this.glow = true,
  });

  @override
  Widget build(BuildContext context) {
    final container = AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
      width: loading ? 52 : 340,
      height: 48,
      decoration: BoxDecoration(
        color: loading ? color : (onPressed == null ? Colors.grey : color),
        borderRadius: BorderRadius.circular(loading ? 26 : 14),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.42),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(loading ? 26 : 14),
          onTap: loading ? null : onPressed,
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: loading
                  ? const SizedBox(
                      key: ValueKey('loader'),
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: Colors.white,
                      ),
                    )
                  : Padding(
                      key: const ValueKey('label'),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );

    if (!glow) return Center(child: container);
    return Center(
      child: GlowBorderContainer(
        glowColor: color,
        borderRadius: BorderRadius.circular(loading ? 26 : 14),
        enabled: !loading,
        child: container,
      ),
    );
  }
}

/// Decoración de mesa/mostrador que gira suavemente al hacer scroll hacia abajo.
class ScrollRotatingTableDecoration extends StatelessWidget {
  final double scrollOffset;
  final double size;
  final Color accentColor;

  const ScrollRotatingTableDecoration({
    super.key,
    required this.scrollOffset,
    this.size = 64,
    this.accentColor = const Color(0xFF1B5E20),
  });

  @override
  Widget build(BuildContext context) {
    final angleZ = scrollOffset * 0.009;
    final tiltY = math.sin(scrollOffset * 0.006) * 0.35;

    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0015)
        ..rotateY(tiltY)
        ..rotateZ(angleZ),
      child: CustomPaint(
        size: Size.square(size),
        painter: _MesaNegocioPainter(accentColor: accentColor),
      ),
    );
  }
}

class _MesaNegocioPainter extends CustomPainter {
  final Color accentColor;

  const _MesaNegocioPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Fondo circular suave
    canvas.drawCircle(
      Offset(w / 2, h / 2),
      w * 0.48,
      Paint()..color = accentColor.withValues(alpha: 0.12),
    );

    // Patas de la mesa
    final legPaint = Paint()
      ..color = const Color(0xFF6D4C41)
      ..strokeWidth = w * 0.08
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.28, h * 0.56),
      Offset(w * 0.25, h * 0.80),
      legPaint,
    );
    canvas.drawLine(
      Offset(w * 0.72, h * 0.56),
      Offset(w * 0.75, h * 0.80),
      legPaint,
    );

    // Tablero de la mesa
    final tableRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.48, w * 0.68, h * 0.12),
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(tableRect, Paint()..color = const Color(0xFF8D6E63));

    // Cajas / productos sobre la mesa
    final boxPaint = Paint()..color = accentColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.25, h * 0.29, w * 0.22, h * 0.18),
        Radius.circular(w * 0.03),
      ),
      boxPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.52, h * 0.34, w * 0.22, h * 0.13),
        Radius.circular(w * 0.03),
      ),
      Paint()..color = Colors.amber.shade700,
    );
  }

  @override
  bool shouldRepaint(covariant _MesaNegocioPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}

/// Secuencia de imágenes por cuadros (Image Sequence) de 24 frames.
/// Puede controlarse por scroll o reproducirse automáticamente.
class ImageSequenceShowcase extends StatefulWidget {
  final double? scrollOffset;
  final double size;
  final Color color;
  final String emoji;

  const ImageSequenceShowcase({
    super.key,
    this.scrollOffset,
    this.size = 76,
    this.color = const Color(0xFF1B5E20),
    this.emoji = '📦',
  });

  @override
  State<ImageSequenceShowcase> createState() => _ImageSequenceShowcaseState();
}

class _ImageSequenceShowcaseState extends State<ImageSequenceShowcase>
    with SingleTickerProviderStateMixin {
  static const int _totalFrames = 24;
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final int frameIndex = widget.scrollOffset != null
            ? ((widget.scrollOffset! / 12).round().abs() +
                    (_controller.value * _totalFrames).floor()) %
                _totalFrames
            : (_controller.value * _totalFrames).floor() % _totalFrames;

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(widget.size),
                painter: _SecuenciaFramesPainter(
                  frame: frameIndex,
                  totalFrames: _totalFrames,
                  color: widget.color,
                ),
              ),
              Transform.translate(
                offset: Offset(
                  0,
                  math.sin((frameIndex / _totalFrames) * math.pi * 2) * 3.5,
                ),
                child: Text(
                  widget.emoji,
                  style: TextStyle(fontSize: widget.size * 0.38),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SecuenciaFramesPainter extends CustomPainter {
  final int frame;
  final int totalFrames;
  final Color color;

  const _SecuenciaFramesPainter({
    required this.frame,
    required this.totalFrames,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;
    final phase = (frame / totalFrames) * math.pi * 2;

    // Aro exterior
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill,
    );

    // Arco animado por cuadro
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      phase,
      math.pi * 1.15,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );

    // Puntos de secuencia orbitando en cada frame
    for (int i = 0; i < 3; i++) {
      final a = phase + (i * (math.pi * 2 / 3));
      final pt = Offset(
        center.dx + math.cos(a) * (radius - 6),
        center.dy + math.sin(a) * (radius - 6),
      );
      canvas.drawCircle(
        pt,
        i == 0 ? 3.5 : 2.2,
        Paint()..color = i == 0 ? Colors.amber.shade700 : color.withValues(alpha: 0.7),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SecuenciaFramesPainter oldDelegate) =>
      oldDelegate.frame != frame || oldDelegate.color != color;
}

/// Devuelve un emoji representativo del producto según su nombre o unidad.
String emojiParaProducto(String nombre, String unidad) {
  final n = nombre.toLowerCase();
  final u = unidad.toLowerCase();
  final c = nombre;
  // Categorías del negocio (mueblería / electrodomésticos).
  if (c.contains('Camas y alcobas') || n.contains('cama') || n.contains('base') || n.contains('espaldar') || n.contains('mesa de noche')) return '🛏️';
  if (c.contains('Colchones') || n.contains('colchón') || n.contains('colchon')) return '🛌';
  if (c.contains('Clósets') || n.contains('clóset') || n.contains('closet') || n.contains('ropero') || n.contains('cómoda') || n.contains('comoda')) return '🚪';
  if (c.contains('Comedores') || n.contains('comedor') || (n.contains('silla') && !n.contains('sillón'))) return '🍽️';
  if (c.contains('Salas') || n.contains('sofá') || n.contains('sofa') || n.contains('sillón') || n.contains('sillon')) return '🛋️';
  if (c.contains('Cocinas') || n.contains('cocina')) return '🍳';
  if (c.contains('Electrodomésticos') || n.contains('nevera') || n.contains('lavadora') || n.contains('freidora') || n.contains('licuadora')) return '🧊';
  if (n.contains('televisor') || n.contains('tv') || n.contains('sonido')) return '📺';
  if (c.contains('Ropa de cama') || n.contains('cobija') || n.contains('sábana') || n.contains('sabana') || n.contains('almohada') || n.contains('edredón') || n.contains('edredon')) return '🧺';
  if (n.contains('espejo') || n.contains('lámpara') || n.contains('lampara') || n.contains('cortina')) return '🪞';
  if (n.contains('café') || n.contains('cafe')) return '☕';
  if (n.contains('leche') || n.contains('queso') || n.contains('yogur')) return '🥛';
  if (n.contains('pan') || n.contains('arepa') || n.contains('galleta')) return '🥐';
  if (n.contains('arroz') || n.contains('frijol') || n.contains('maíz') || n.contains('maiz')) return '🌾';
  if (n.contains('pollo') || n.contains('carne') || n.contains('res') || n.contains('cerdo')) return '🥩';
  if (n.contains('fruta') || n.contains('manzana') || n.contains('mango') || n.contains('banano')) return '🍎';
  if (n.contains('agua') || n.contains('gaseosa') || n.contains('jugo') || u.contains('litro') || u.contains('botella')) return '🥤';
  if (n.contains('jabón') || n.contains('jabon') || n.contains('aseo') || n.contains('detergente')) return '🧴';
  if (n.contains('dulce') || n.contains('chocolate') || n.contains('azúcar') || n.contains('azucar')) return '🍫';
  if (u.contains('juego')) return '🧩';
  if (u.contains('par')) return '👢';
  return '🛍️';
}

/// Tarjeta de producto con efecto Hover Image Reveal + secuencia de imagen al seleccionarlo o pasar el cursor.
class HoverImageRevealCard extends StatefulWidget {
  final String nombre;
  final String unidadMedida;
  final double precioVenta;
  final double cantidadDisponible;
  final double stockMinimo;
  final bool escaso;
  final VoidCallback? onTap;
  final Widget? trailing;

  const HoverImageRevealCard({
    super.key,
    required this.nombre,
    required this.unidadMedida,
    required this.precioVenta,
    required this.cantidadDisponible,
    required this.stockMinimo,
    required this.escaso,
    this.onTap,
    this.trailing,
  });

  @override
  State<HoverImageRevealCard> createState() => _HoverImageRevealCardState();
}

class _HoverImageRevealCardState extends State<HoverImageRevealCard> {
  bool _hovered = false;
  bool _selected = false;

  bool get _mostrarReveal => _hovered || _selected;

  @override
  Widget build(BuildContext context) {
    final color = widget.escaso ? Colors.red.shade700 : const Color(0xFF1B5E20);
    final emoji = emojiParaProducto(widget.nombre, widget.unidadMedida);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Card(
        color: widget.escaso ? Colors.red.shade50 : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: _mostrarReveal
                ? color
                : (widget.escaso ? Colors.red.shade300 : Colors.grey.shade300),
            width: _mostrarReveal ? 1.8 : 1.0,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            setState(() => _selected = !_selected);
            widget.onTap?.call();
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: widget.escaso
                          ? Colors.red.shade700
                          : Colors.green.shade700,
                      foregroundColor: Colors.white,
                      child: Text(emoji, style: const TextStyle(fontSize: 18)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.nombre,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: widget.escaso ? Colors.red.shade900 : null,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Text('💲 ', style: TextStyle(fontSize: 12)),
                              OdometerPrice(
                                value: widget.precioVenta,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                ' / ${widget.unidadMedida}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          Text(
                            '📦 Disp: ${formatCantidad(widget.cantidadDisponible)} · ⚠️ Mín: ${formatCantidad(widget.stockMinimo)}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: widget.escaso ? Colors.red.shade800 : null,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.trailing != null) widget.trailing!,
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: _mostrarReveal
                      ? Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: AnimatedOpacity(
                            opacity: _mostrarReveal ? 1 : 0,
                            duration: const Duration(milliseconds: 240),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: color.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                children: [
                                  ImageSequenceShowcase(
                                    size: 58,
                                    color: color,
                                    emoji: emoji,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          widget.escaso
                                              ? '🚨 ¡Stock bajo! Toca comprar'
                                              : '✨ Producto listo para vender',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: color,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${formatCantidad(widget.cantidadDisponible)} ${widget.unidadMedida} en inventario',
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
