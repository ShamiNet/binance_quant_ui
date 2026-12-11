import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/coin_report.dart';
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
          const Center(child: Text(
          'لا توجد بيانات شموع كافية للرسم البياني',
          style: TextStyle(color: Colors.white54),
          )),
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
        const SizedBox(height: 5),
        _buildAdvisorySlot(),
        const SizedBox(height: 5),
        SizedBox(
          height: 44,
          child: activeCandle.signal == 'HOLD'
              ? null
              : _buildHoveredSignalExplanationBanner(activeCandle),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 320,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return MouseRegion(
                onHover: (event) {
                  const double rightAxisWidth = 74.0;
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
    Color color = Colors.cyanAccent;

    if (c.signal == 'BUY') {
      title = '▲ إشارة شراء كمي (${(c.aiProb * 100).toStringAsFixed(0)}%)';
      desc = 'الفائدة: توافق نموذج AI مع الاتجاه فوق EMA20 دون تشبع قمة. الاستفادة: نقطة دخول مدروسة مع الالتزام بـ SL و TP1.';
      color = const Color(0xFF00E676);
    } else if (c.signal == 'FILTERED') {
      title = '✕ حظر دخول عند القمة';
      desc = 'الفائدة: رصد نظام حماية القمم تشبعاً أو مقاومة قريبة ومنع الشراء المتأخر. الاستفادة: تجنب الشراء وانتظار تصحيح السعر نحو EMA20.';
      color = Colors.orangeAccent;
    } else if (c.signal == 'BOTTOM') {
      title = '◆ منطقة قاع ارتدادي (Bottom)';
      desc = 'الفائدة: وصول السعر إلى منطقة دعم سفلي أو تشبع بيعي/انحراف إيجابي. الاستفادة: راقب تأكيد ارتداد الشمعة التالية وإجماع MTF قبل الشراء.';
      color = const Color(0xFF00E5FF);
    } else if (c.signal.startsWith('SELL')) {
      title = '▼ إشارة خروج / جني أرباح (${c.signal})';
      desc = 'الفائدة: تحقق الهدف TP أو كسر وقف الخسارة/ضعف الزخم. الاستفادة: تأمين الأرباح المحققة أو حماية رأس المال.';
      color = const Color(0xFFFF5252);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_outline, color: color, size: 15),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$title — $desc',
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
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
    final priceColor = isBull
        ? const Color(0xFF00E676)
        : const Color(0xFFFF5252);

    Color aiColor = Colors.lightBlueAccent;
    if (aiPct >= 62.0) {
      aiColor = const Color(0xFF00E676);
    } else if (aiPct >= 48.0) {
      aiColor = Colors.amberAccent;
    }

    return Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'الوقت: ${candle.time}',
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
        Text(
          'O: ${_fmt(candle.open)}  H: ${_fmt(candle.high)}  L: ${_fmt(candle.low)}  C: ${_fmt(candle.close)}',
          style: TextStyle(
            color: priceColor,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
        ),
        InfoExplainBox(
          title: 'مؤشر القوة النسبية RSI (14)',
          benefit: 'يقيس سرعة وحجم تغير السعر لكشف التشبع الشرائي (>70) والبيعي (<30).',
          howToUse: 'القيم بين 48 و 68 مثالية لصعود صحي، وتحت 35 تشير لاقتراب قاع ارتدادي.',
          accentColor: Colors.cyanAccent,
          child: Text(
            'RSI: ${candle.rsi.toStringAsFixed(1)}',
            style: const TextStyle(color: Colors.cyanAccent, fontSize: 11),
          ),
        ),
        InfoExplainBox(
          title: 'نسبة ثقة الذكاء الاصطناعي (AI %)',
          benefit: 'احتمالية صعود السعر خلال الشموع القادمة وفق نموذج LightGBM المدرب.',
          howToUse: 'كلما تجاوزت النسبة العتبة المحددة مع إجماع الفريمات زادت جودة الصفقة.',
          accentColor: aiColor,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: aiColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: aiColor.withValues(alpha: 0.6)),
            ),
            child: Text(
              'ثقة AI: ${aiPct.toStringAsFixed(1)}%',
              style: TextStyle(
                color: aiColor,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        ),
        InfoExplainBox(
          title: 'علامة نقطة النصيحة الدلالية (★)',
          benefit: 'تحدد السعر الدقيق الذي ينصح المستشار الكمي بالشراء أو البيع عنده على الشارت.',
          howToUse: 'راقب وصول الشموع إلى هذا الخط النجمي وتأكيد المستطيل العلوي قبل تنفيذ الأمر.',
          accentColor: const Color.fromARGB(255, 243, 192, 91),
          child: _legendDot('★ نقطة النصيحة', const Color.fromARGB(255, 243, 192, 91)),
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
          accentColor: const Color(0xFF00E5FF),
          child: _legendDot('◆ قاع', const Color(0xFF00E5FF)),
        ),
        InfoExplainBox(
          title: 'رمز القمة المحظورة (✕ قمة)',
          benefit: 'يحذرك من الشراء في مناطق المقاومة والتشبع الشرائي المفرط.',
          howToUse: 'تجنب الدخول الفوري عند ظهور هذا الرمز وانتظر هدوء السعر.',
          accentColor: Colors.orangeAccent,
          child: _legendDot('✕ قمة', Colors.orangeAccent),
        ),
        InfoExplainBox(
          title: 'الخريطة الحرارية لثقة AI',
          benefit:
              'شريط بصري أسفل الشموع يوضح تطور ثقة الذكاء الاصطناعي عبر الزمن.',
          howToUse: 'الأعمدة الخضراء الطويلة تعني زخماً صاعداً متواصلاً، والزرقاء تعني ضعف الزخم.',
          accentColor: const Color(0xFF00E676),
          child: _legendDot('خريطة AI الحرارية', const Color(0xFF00E676)),
        ),
      ],
    );
  }

  Widget _legendDot(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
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
