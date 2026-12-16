import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../../quant_theme.dart';
import '../info_explain_box.dart';
import 'superchart_models.dart';
import 'superchart_painters.dart';

class SuperchartTopToolbar extends StatelessWidget {
  final Set<String>? visibleTools;
  final VoidCallback? onEditTools;
  final SuperchartConfig config;
  final ValueChanged<SuperchartConfig> onConfigChanged;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onResetView;
  final bool isFullscreen;
  final VoidCallback onToggleFullscreen;

  const SuperchartTopToolbar({
    super.key,
    required this.config,
    this.visibleTools,
    this.onEditTools,
    required this.onConfigChanged,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onResetView,
    required this.isFullscreen,
    required this.onToggleFullscreen,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: QuantTheme.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: QuantTheme.line),
      ),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (onEditTools != null) OutlinedButton.icon(onPressed: onEditTools,
                icon: const Icon(Icons.tune, size: 16), label: const Text('تنسيق المساعدات')),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: QuantTheme.raised,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: QuantTheme.line),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<ChartCandleStyle>(
                    value: config.candleStyle,
                    isDense: true,
                    dropdownColor: QuantTheme.raised,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: QuantTheme.cyan,
                    ),
                    style: const TextStyle(
                      color: QuantTheme.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                    items: ChartCandleStyle.values
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(s.labelAr),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        onConfigChanged(config.copyWith(candleStyle: val));
                      }
                    },
                  ),
                ),
              ),
              if (visibleTools == null || visibleTools!.contains('showEma'))
              _toggleChip(
                label: 'EMA 20/50',
                active: config.showEma,
                color: const Color(0xFF29B6F6),
                onTap: () =>
                    onConfigChanged(config.copyWith(showEma: !config.showEma)),
              ),
              if (visibleTools == null || visibleTools!.contains('showBollinger'))
              _toggleChip(
                label: 'Bollinger',
                active: config.showBollinger,
                color: QuantTheme.violet,
                onTap: () => onConfigChanged(
                  config.copyWith(showBollinger: !config.showBollinger),
                ),
              ),
              if (visibleTools == null || visibleTools!.contains('showVolumeProfile'))
              _toggleChip(
                label: 'Volume Profile',
                active: config.showVolumeProfile,
                color: QuantTheme.amber,
                onTap: () => onConfigChanged(
                  config.copyWith(showVolumeProfile: !config.showVolumeProfile),
                ),
              ),
              if (visibleTools == null || visibleTools!.contains('showTradeZones'))
              _toggleChip(
                label: 'مناطق الصفقة',
                active: config.showTradeZones,
                color: QuantTheme.emerald,
                onTap: () => onConfigChanged(
                  config.copyWith(showTradeZones: !config.showTradeZones),
                ),
              ),
              if (visibleTools == null || visibleTools!.contains('showSignals'))
              _toggleChip(
                label: 'إشارات AI',
                active: config.showSignals,
                color: QuantTheme.cyan,
                onTap: () => onConfigChanged(
                  config.copyWith(showSignals: !config.showSignals),
                ),
              ),
              if (visibleTools == null || visibleTools!.contains('showMyTrades'))
              _toggleChip(
                label: 'صفقاتي',
                active: config.showMyTrades,
                color: QuantTheme.amber,
                onTap: () => onConfigChanged(
                  config.copyWith(showMyTrades: !config.showMyTrades),
                ),
              ),
              if (visibleTools == null || visibleTools!.contains('showVolumePane'))
              _toggleChip(
                label: 'Volume',
                active: config.showVolumePane,
                color: QuantTheme.textSecondary,
                onTap: () => onConfigChanged(
                  config.copyWith(showVolumePane: !config.showVolumePane),
                ),
              ),
              if (visibleTools == null || visibleTools!.contains('showRsiPane'))
              _toggleChip(
                label: 'RSI (14)',
                active: config.showRsiPane,
                color: QuantTheme.violet,
                onTap: () => onConfigChanged(
                  config.copyWith(showRsiPane: !config.showRsiPane),
                ),
              ),
              if (visibleTools == null || visibleTools!.contains('showAiHeatmap'))
              _toggleChip(
                label: 'AI Heatmap',
                active: config.showAiHeatmap,
                color: QuantTheme.emerald,
                onTap: () => onConfigChanged(
                  config.copyWith(showAiHeatmap: !config.showAiHeatmap),
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _iconAction(
                tooltip: 'تكبير الشموع (Zoom In)',
                icon: Icons.zoom_in_rounded,
                onPressed: onZoomIn,
              ),
              const SizedBox(width: 4),
              _iconAction(
                tooltip: 'تصغير الشموع (Zoom Out)',
                icon: Icons.zoom_out_rounded,
                onPressed: onZoomOut,
              ),
              const SizedBox(width: 4),
              _iconAction(
                tooltip: 'إعادة ضبط العرض والعودة لآخر شمعة',
                icon: Icons.center_focus_strong_rounded,
                onPressed: onResetView,
              ),
              const SizedBox(width: 6),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onToggleFullscreen,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: QuantTheme.pillBadgeDecoration(
                    QuantTheme.cyan,
                    radius: 8,
                    fillAlpha: 0.14,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isFullscreen
                            ? Icons.fullscreen_exit_rounded
                            : Icons.fullscreen_rounded,
                        size: 16,
                        color: QuantTheme.cyan,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isFullscreen ? 'إغلاق الموسّع' : 'ملء الشاشة',
                        style: const TextStyle(
                          color: QuantTheme.cyan,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _toggleChip({
    required String label,
    required bool active,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.16) : QuantTheme.surface,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: active ? color.withValues(alpha: 0.55) : QuantTheme.line,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: active ? color : QuantTheme.muted,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: active ? color : QuantTheme.muted,
                fontSize: 11,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconAction({
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: QuantTheme.raised,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: QuantTheme.line),
          ),
          child: Icon(icon, size: 16, color: QuantTheme.textSecondary),
        ),
      ),
    );
  }
}

class SuperchartDrawingDock extends StatelessWidget {
  final ChartDrawingTool activeTool;
  final ValueChanged<ChartDrawingTool> onToolSelected;
  final bool magnetSnap;
  final VoidCallback onToggleMagnet;
  final int drawingsCount;
  final VoidCallback onUndoDrawing;
  final VoidCallback onClearDrawings;

  const SuperchartDrawingDock({
    super.key,
    required this.activeTool,
    required this.onToolSelected,
    required this.magnetSnap,
    required this.onToggleMagnet,
    required this.drawingsCount,
    required this.onUndoDrawing,
    required this.onClearDrawings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: QuantTheme.background,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: QuantTheme.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final tool in ChartDrawingTool.values) ...[
            Tooltip(
              message: tool.labelAr,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => onToolSelected(tool),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: activeTool == tool
                        ? QuantTheme.cyan.withValues(alpha: 0.18)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: activeTool == tool
                          ? QuantTheme.cyan.withValues(alpha: 0.65)
                          : Colors.transparent,
                    ),
                  ),
                  child: Icon(
                    tool.icon,
                    size: 17,
                    color: activeTool == tool
                        ? QuantTheme.cyan
                        : QuantTheme.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Divider(height: 1),
          ),
          Tooltip(
            message: 'مغناطيس OHLC (الالتصاق التلقائي بالقمم والقيعان)',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onToggleMagnet,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: magnetSnap
                      ? QuantTheme.amber.withValues(alpha: 0.18)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: magnetSnap
                        ? QuantTheme.amber.withValues(alpha: 0.6)
                        : Colors.transparent,
                  ),
                ),
                child: Icon(
                  Icons.attractions_rounded,
                  size: 16,
                  color: magnetSnap ? QuantTheme.amber : QuantTheme.muted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Tooltip(
            message: 'تراجع عن آخر رسم',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: drawingsCount > 0 ? onUndoDrawing : null,
              child: SizedBox(
                width: 32,
                height: 30,
                child: Icon(
                  Icons.undo_rounded,
                  size: 16,
                  color: drawingsCount > 0
                      ? QuantTheme.textSecondary
                      : QuantTheme.line,
                ),
              ),
            ),
          ),
          Tooltip(
            message: 'مسح جميع الرسومات ($drawingsCount)',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: drawingsCount > 0 ? onClearDrawings : null,
              child: SizedBox(
                width: 32,
                height: 30,
                child: Icon(
                  Icons.delete_outline_rounded,
                  size: 16,
                  color: drawingsCount > 0
                      ? QuantTheme.crimson
                      : QuantTheme.line,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SuperchartTelemetryStrip extends StatelessWidget {
  final CandlePoint candle;
  final VolumeProfileData volumeProfile;
  final ChartDrawingTool activeTool;
  final int visibleCount;
  final int totalCount;
  final bool isShiftHeld;
  final List<ChartUserTradeMarker> hoveredUserTrades;

  const SuperchartTelemetryStrip({
    super.key,
    required this.candle,
    required this.volumeProfile,
    required this.activeTool,
    required this.visibleCount,
    required this.totalCount,
    this.isShiftHeld = false,
    this.hoveredUserTrades = const [],
  });

  String _fmtVol(double v) {
    if (v >= 1e6) return '${(v / 1e6).toStringAsFixed(2)}M';
    if (v >= 1e3) return '${(v / 1e3).toStringAsFixed(1)}K';
    return v.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final aiPct = (candle.aiProb * 100.0).clamp(0.0, 100.0);
    final isBull = candle.close >= candle.open;
    final priceColor = isBull ? QuantTheme.emerald : QuantTheme.crimson;
    final changePct = candle.open > 0
        ? ((candle.close - candle.open) / candle.open) * 100.0
        : 0.0;

    Color aiColor = QuantTheme.cyan;
    if (aiPct >= 62.0) {
      aiColor = QuantTheme.emerald;
    } else if (aiPct >= 48.0) {
      aiColor = QuantTheme.amber;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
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
              color: priceColor.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: priceColor.withValues(alpha: 0.35)),
            ),
            child: Text(
              'O: ${formatSuperchartPrice(candle.open)}  H: ${formatSuperchartPrice(candle.high)}  L: ${formatSuperchartPrice(candle.low)}  C: ${formatSuperchartPrice(candle.close)} (${changePct >= 0 ? '+' : ''}${changePct.toStringAsFixed(2)}%)',
              textDirection: TextDirection.ltr,
              style: QuantTheme.tabularNumberStyle(
                color: priceColor,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ),
          if (hoveredUserTrades.isNotEmpty)
            for (final t in hoveredUserTrades)
              _pill(
                '★ ${t.isBuy ? 'شراء منفذ' : 'بيع منفذ'}: ${formatSuperchartPrice(t.price)} (\$${t.usdtAmount.toStringAsFixed(2)})',
                t.isBuy ? QuantTheme.amber : QuantTheme.violet,
              ),
          _pill('Vol: ${_fmtVol(candle.volume)}', QuantTheme.textSecondary),
          if (!volumeProfile.isEmpty)
            InfoExplainBox(
              title: 'نقطة التحكم في السيولة (POC)',
              benefit: 'السعر الذي شهد أعلى حجم تداول فعلي في النطاق المرئي ويعمل كجذب سعري قوي.',
              howToUse:
                  'تداول السعر فوق POC يدعم المشترين، وتحته يدعم البائعين.',
              accentColor: QuantTheme.amber,
              child: _pill(
                'POC: ${formatSuperchartPrice(volumeProfile.pocPrice)}',
                QuantTheme.amber,
              ),
            ),
          InfoExplainBox(
            title: 'مؤشر القوة النسبية RSI (14)',
            benefit: 'يقيس سرعة وحجم تغير السعر لكشف التشبع الشرائي (>70) والبيعي (<30).',
            howToUse: 'القيم بين 48 و 68 مثالية لصعود صحي، وتحت 35 تشير لاقتراب قاع ارتدادي.',
            accentColor: QuantTheme.cyan,
            child: _pill(
              'RSI: ${candle.rsi.toStringAsFixed(1)}',
              QuantTheme.cyan,
            ),
          ),
          InfoExplainBox(
            title: 'نسبة ثقة الذكاء الاصطناعي (AI %)',
            benefit: 'احتمالية صعود السعر خلال الشموع القادمة وفق نموذج LightGBM المدرب.',
            howToUse: 'كلما تجاوزت النسبة العتبة المحددة مع إجماع الفريمات زادت جودة الصفقة.',
            accentColor: aiColor,
            child: _pill('ثقة AI: ${aiPct.toStringAsFixed(1)}%', aiColor),
          ),
          if (activeTool != ChartDrawingTool.crosshair)
            _pill(
              'أداة نشطة: ${activeTool.labelAr} (اسحب على الشارت)',
              QuantTheme.cyan,
            )
          else ...[
            _pill('العرض: $visibleCount / $totalCount شمعة', QuantTheme.muted),
            _pill(
              isShiftHeld
                  ? 'Shift نشط: اسحب أو حرّك العجلة للشارت'
                  : 'Shift + سحب/عجلة لتحريك الشارت',
              isShiftHeld ? QuantTheme.cyan : QuantTheme.muted,
            ),
          ],
        ],
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Text(
        text,
        style: QuantTheme.tabularNumberStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
