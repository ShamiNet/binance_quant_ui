import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/coin_report.dart';
import '../quant_theme.dart';
import 'chart/candlestick_heatmap_painter.dart';
import 'info_explain_box.dart';

class CandlestickChartWidget extends StatefulWidget {
  final List<CandlePoint> candles;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final TradeAdvisoryData? advisory;
  final Widget? advisoryBanner;

  const CandlestickChartWidget({
    super.key,
    required this.candles,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
    this.advisory,
    this.advisoryBanner,
  });

  @override
  State<CandlestickChartWidget> createState() => _CandlestickChartWidgetState();
}

class _CandlestickChartWidgetState extends State<CandlestickChartWidget> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.candles.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildAdvisorySlot(),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 42),
            decoration: BoxDecoration(
              color: QuantTheme.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: QuantTheme.line),
            ),
            child: const Center(
              child: Text(
                'لا توجد بيانات شموع كافية للرسم البياني',
                style: TextStyle(color: QuantTheme.muted, fontSize: 13),
              ),
            ),
          ),
        ],
      );
    }

    final displayCandles = widget.candles.length > 90
        ? widget.candles.sublist(widget.candles.length - 90)
        : widget.candles;

    final activeCandle =
        (_hoveredIndex != null &&
            _hoveredIndex! >= 0 &&
            _hoveredIndex! < displayCandles.length)
        ? displayCandles[_hoveredIndex!]
        : displayCandles.last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTopLegendAndHoverBar(activeCandle),
        const SizedBox(height: 8),
        _buildAdvisorySlot(),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: activeCandle.signal == 'HOLD'
              ? null
              : _buildHoveredSignalExplanationBanner(activeCandle),
        ),
        const SizedBox(height: 8),
        Container(
          height: 332,
          padding: const EdgeInsets.fromLTRB(6, 10, 4, 6),
          decoration: BoxDecoration(
            color: QuantTheme.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: QuantTheme.line),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return MouseRegion(
                cursor: SystemMouseCursors.precise,
                onHover: (event) {
                  const double rightAxisWidth = 76.0;
                  final chartWidth = math.max(
                    10.0,
                    constraints.maxWidth - rightAxisWidth,
                  );
                  final dx = event.localPosition.dx.clamp(0.0, chartWidth);
                  final step = chartWidth / displayCandles.length;
                  final idx = (dx / step).floor().clamp(
                    0,
                    displayCandles.length - 1,
                  );
                  if (_hoveredIndex != idx) {
                    setState(() => _hoveredIndex = idx);
                  }
                },
                onExit: (_) {
                  if (_hoveredIndex != null) {
                    setState(() => _hoveredIndex = null);
                  }
                },
                child: CustomPaint(
                  size: Size(constraints.maxWidth, constraints.maxHeight),
                  painter: CandlestickAndHeatmapPainter(
                    candles: displayCandles,
                    entryPrice: widget.entryPrice,
                    stopLoss: widget.stopLoss,
                    takeProfit1: widget.takeProfit1,
                    takeProfit2: widget.takeProfit2,
                    advisory: widget.advisory,
                    hoveredIndex: _hoveredIndex,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAdvisorySlot() => LayoutBuilder(
    builder: (context, constraints) => SizedBox(
      height: constraints.maxWidth < 720 ? 285 : 215,
      child: widget.advisoryBanner == null
          ? null
          : SingleChildScrollView(child: widget.advisoryBanner),
    ),
  );

  Widget _buildHoveredSignalExplanationBanner(CandlePoint c) {
    String title = '';
    String desc = '';
    Color color = QuantTheme.cyan;

    if (c.signal == 'BUY') {
      title = '▲ إشارة شراء كمي (${(c.aiProb * 100).toStringAsFixed(0)}%)';
      desc =
          'الفائدة: توافق نموذج AI مع الاتجاه فوق EMA20 دون تشبع قمة. الاستفادة: نقطة دخول مدروسة مع الالتزام بـ SL و TP1.';
      color = QuantTheme.emerald;
    } else if (c.signal == 'FILTERED') {
      title = '✕ حظر دخول عند القمة';
      desc =
          'الفائدة: رصد نظام حماية القمم تشبعاً أو مقاومة قريبة ومنع الشراء المتأخر. الاستفادة: تجنب الشراء وانتظار تصحيح السعر نحو EMA20.';
      color = QuantTheme.amber;
    } else if (c.signal == 'BOTTOM') {
      title = '◆ منطقة قاع ارتدادي (Bottom)';
      desc =
          'الفائدة: وصول السعر إلى منطقة دعم سفلي أو تشبع بيعي/انحراف إيجابي. الاستفادة: راقب تأكيد ارتداد الشمعة التالية وإجماع MTF قبل الشراء.';
      color = QuantTheme.cyan;
    } else if (c.signal.startsWith('SELL')) {
      title = '▼ إشارة خروج / جني أرباح (${c.signal})';
      desc =
          'الفائدة: تحقق الهدف TP أو كسر وقف الخسارة/ضعف الزخم. الاستفادة: تأمين الأرباح المحققة أو حماية رأس المال.';
      color = QuantTheme.crimson;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: color, size: 15),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              '$title — $desc',
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopLegendAndHoverBar(CandlePoint candle) {
    final aiPct = (candle.aiProb * 100.0).clamp(0.0, 100.0);
    final isBull = candle.close >= candle.open;
    final priceColor = isBull ? QuantTheme.emerald : QuantTheme.crimson;

    Color aiColor = QuantTheme.cyan;
    if (aiPct >= 62.0) {
      aiColor = QuantTheme.emerald;
    } else if (aiPct >= 48.0) {
      aiColor = QuantTheme.amber;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: QuantTheme.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: QuantTheme.line),
      ),
      child: Wrap(
        spacing: 9,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.access_time_rounded,
                size: 13,
                color: QuantTheme.muted,
              ),
              const SizedBox(width: 4),
              Text(
                candle.time,
                textDirection: TextDirection.ltr,
                style: QuantTheme.tabularNumberStyle(
                  color: QuantTheme.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: priceColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: priceColor.withValues(alpha: 0.32)),
            ),
            child: Text(
              'O: ${_fmt(candle.open)}  H: ${_fmt(candle.high)}  L: ${_fmt(candle.low)}  C: ${_fmt(candle.close)}',
              textDirection: TextDirection.ltr,
              style: QuantTheme.tabularNumberStyle(
                color: priceColor,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ),
          InfoExplainBox(
            title: 'مؤشر القوة النسبية RSI (14)',
            benefit:
                'يقيس سرعة وحجم تغير السعر لكشف التشبع الشرائي (>70) والبيعي (<30).',
            howToUse:
                'القيم بين 48 و 68 مثالية لصعود صحي، وتحت 35 تشير لاقتراب قاع ارتدادي.',
            accentColor: QuantTheme.cyan,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: QuantTheme.cyan.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: QuantTheme.cyan.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                'RSI: ${candle.rsi.toStringAsFixed(1)}',
                textDirection: TextDirection.ltr,
                style: QuantTheme.tabularNumberStyle(
                  color: QuantTheme.cyan,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          InfoExplainBox(
            title: 'نسبة ثقة الذكاء الاصطناعي (AI %)',
            benefit:
                'احتمالية صعود السعر خلال الشموع القادمة وفق نموذج LightGBM المدرب.',
            howToUse:
                'كلما تجاوزت النسبة العتبة المحددة مع إجماع الفريمات زادت جودة الصفقة.',
            accentColor: aiColor,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: aiColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: aiColor.withValues(alpha: 0.5)),
              ),
              child: Text(
                'ثقة AI: ${aiPct.toStringAsFixed(1)}%',
                style: QuantTheme.tabularNumberStyle(
                  color: aiColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          InfoExplainBox(
            title: 'علامة نقطة النصيحة الدلالية (★)',
            benefit:
                'تحدد السعر الدقيق الذي ينصح المستشار الكمي بالشراء أو البيع عنده على الشارت.',
            howToUse:
                'راقب وصول الشموع إلى هذا الخط النجمي وتأكيد المستطيل العلوي قبل تنفيذ الأمر.',
            accentColor: QuantTheme.amber,
            child: _legendDot('★ نقطة النصيحة', QuantTheme.amber),
          ),
          InfoExplainBox(
            title: 'المتوسط السريع EMA 20',
            benefit:
                'يتتبع الاتجاه قصير المدى للأسعار ويعمل كدعم متحرك في الصعود.',
            howToUse: 'بقاء السعر فوق EMA 20 يؤكد استمرار الزخم الإيجابي.',
            accentColor: const Color(0xFF29B6F6),
            child: _legendDot('EMA 20', const Color(0xFF29B6F6)),
          ),
          InfoExplainBox(
            title: 'المتوسط المتوسط EMA 50',
            benefit:
                'يحدد الاتجاه العام متوسط المدى ويفصل بين المسار الصاعد والهابط.',
            howToUse:
                'تقاطع EMA 20 فوق EMA 50 يعطي تأكيداً هيكلياً للاتجاه الصاعد.',
            accentColor: const Color(0xFFFFA726),
            child: _legendDot('EMA 50', const Color(0xFFFFA726)),
          ),
          InfoExplainBox(
            title: 'رمز القاع (◆ قاع)',
            benefit: 'يرصد مناطق الدعم السفلي والتشبع البيعي والانحراف الإيجابي.',
            howToUse:
                'يدل على منطقة ارتداد محتملة؛ انتظر شمعة تأكيد خضراء قبل الشراء.',
            accentColor: QuantTheme.cyan,
            child: _legendDot('◆ قاع', QuantTheme.cyan),
          ),
          InfoExplainBox(
            title: 'رمز القمة المحظورة (✕ قمة)',
            benefit:
                'يحذرك من الشراء في مناطق المقاومة والتشبع الشرائي المفرط.',
            howToUse: 'تجنب الدخول الفوري عند ظهور هذا الرمز وانتظر هدوء السعر.',
            accentColor: QuantTheme.amber,
            child: _legendDot('✕ قمة', QuantTheme.amber),
          ),
          InfoExplainBox(
            title: 'الخريطة الحرارية لثقة AI',
            benefit:
                'شريط بصري أسفل الشموع يوضح تطور ثقة الذكاء الاصطناعي عبر الزمن.',
            howToUse:
                'الأعمدة الخضراء الطويلة تعني زخماً صاعداً متواصلاً، والزرقاء تعني ضعف الزخم.',
            accentColor: QuantTheme.emerald,
            child: _legendDot('خريطة AI الحرارية', QuantTheme.emerald),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6.5,
            height: 6.5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(double p) {
    if (p >= 1000) return p.toStringAsFixed(2);
    if (p >= 1) return p.toStringAsFixed(4);
    if (p >= 0.01) return p.toStringAsFixed(5);
    return p.toStringAsFixed(7);
  }
}