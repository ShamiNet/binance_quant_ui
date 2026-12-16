import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/coin_report.dart';
import '../services/live_chart_candles.dart';
import '../services/chart_tools_preferences.dart';
import 'package:flutter/foundation.dart';
import '../models/guard_status.dart';
import '../models/trade_record.dart';
import '../quant_theme.dart';
import 'chart/superchart_math.dart';
import 'chart/superchart_models.dart';
import 'chart/superchart_overlay_painter.dart';
import 'chart/superchart_painters.dart';
import 'chart/superchart_toolbars.dart';

class CandlestickChartWidget extends StatefulWidget {
  final List<CandlePoint> candles;
  final ValueListenable<LiveCandleSnapshot?>? liveCandles;
  final ChartToolsStore? toolsStore;
  final String symbol;
  final String timeframe;
  final List<ExecutedTradeRecord> userTrades;
  final List<GuardedPosition> activePositions;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final TradeAdvisoryData? advisory;
  final Widget? advisoryBanner;

  const CandlestickChartWidget({
    super.key,
    required this.candles,
    this.liveCandles,
    this.toolsStore,
    this.symbol = '',
    this.timeframe = '1h',
    this.userTrades = const [],
    this.activePositions = const [],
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
  List<ComputedCandle> _computedSeries = const [];
  final ValueNotifier<int> _chartRevision = ValueNotifier(0);
  List<ChartUserTradeMarker> _matchedUserTrades = const [];
  SuperchartConfig _config = const SuperchartConfig();
  late final ChartToolsStore _toolsStore;
  Set<String> _visibleTools = ChartToolsPreferences.labels.keys.toSet();
  Future<void> _savingTools = Future.value();
  bool _toolsEdited = false;

  Future<void> _restoreTools() async {
    final value = await _toolsStore.load();
    if (!mounted || _toolsEdited) return;
    setState(() { _visibleTools = value.visible; _config = value.apply(_config); });
    _notifyChartRevision();
  }

  void _notifyChartRevision() {
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _chartRevision.value++; });
  }

  void _saveTools() {
    _toolsEdited = true;
    final value = ChartToolsPreferences.fromConfig(_config, _visibleTools);
    _savingTools = _savingTools.then((_) => _toolsStore.save(value)).catchError((Object error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ إعدادات المساعدات؛ ستبقى مطبقة في الجلسة الحالية.')));
    });
  }

  Future<void> _editTools() async {
    final visible = _visibleTools.toSet();
    var config = _config;
    final saved = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, update) => AlertDialog(
      title: const Text('تنسيق مساعدات الشارت'),
      content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('اختر الأدوات الظاهرة في الشريط، ثم شغّل رسم كل أداة أو أوقفه. إخفاء الأداة يخفي رسمها أيضًا. يُحفظ الاختيار تلقائيًا بعد الضغط على حفظ.'),
        for (final entry in ChartToolsPreferences.labels.entries)
          Row(children: [Expanded(child: CheckboxListTile(contentPadding: EdgeInsets.zero, title: Text(entry.value),
            value: visible.contains(entry.key), onChanged: (value) => update(() { if (value == true) { visible.add(entry.key); } else { visible.remove(entry.key); } }))),
            Switch(value: visible.contains(entry.key) && (ChartToolsPreferences.fromConfig(config, visible).enabled[entry.key] ?? false),
              onChanged: !visible.contains(entry.key) ? null : (value) => update(() {
                final enabled = Map<String, bool>.from(ChartToolsPreferences.fromConfig(config, visible).enabled)..[entry.key] = value;
                config = ChartToolsPreferences(visible: ChartToolsPreferences.labels.keys.toSet(), enabled: enabled).apply(config);
              })),
          ]),
        TextButton(onPressed: () => update(() { visible.clear(); config = const SuperchartConfig(); }), child: const Text('إخفاء الكل')),
        TextButton(onPressed: () => update(() { visible.addAll(ChartToolsPreferences.labels.keys); config = const SuperchartConfig(); }), child: const Text('استعادة الافتراضي')),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ'))],
    )));
    if (saved != true || !mounted) return;
    setState(() { _visibleTools = visible; _config = ChartToolsPreferences.fromConfig(config, visible).apply(config); });
    _notifyChartRevision();
    _saveTools();
  }

  ChartDrawingTool _activeTool = ChartDrawingTool.crosshair;

  final List<ChartDrawing> _drawings = [];
  ChartDrawing? _draftDrawing;
  String? _selectedDrawingId;

  int _visibleCount = 90;
  int _rightOffset = 0;
  int? _hoveredVisibleIndex;
  double? _cursorY;
  double _panRemainderPx = 0.0;
  bool _isShiftHeld = false;
  bool _isDraggingChart = false;

  @override
  void initState() {
    super.initState();
    _toolsStore = widget.toolsStore ?? ChartToolsStore();
    _restoreTools();
    _isShiftHeld = HardwareKeyboard.instance.isShiftPressed;
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    widget.liveCandles?.addListener(_liveChanged);
    _recomputeSeries();
  }

  void _liveChanged() { if (mounted) setState(_recomputeSeries); }

  bool _handleKeyEvent(KeyEvent event) {
    final pressed = HardwareKeyboard.instance.isShiftPressed;
    if (pressed != _isShiftHeld && mounted) {
      setState(() => _isShiftHeld = pressed);
    }
    return false;
  }

  @override
  void didUpdateWidget(covariant CandlestickChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.liveCandles != widget.liveCandles) {
      oldWidget.liveCandles?.removeListener(_liveChanged);
      widget.liveCandles?.addListener(_liveChanged);
    }
    if (SuperchartMath.normalizeSymbol(oldWidget.symbol) !=
            SuperchartMath.normalizeSymbol(widget.symbol) ||
        oldWidget.timeframe.trim() != widget.timeframe.trim()) {
      _drawings.clear();
      _draftDrawing = null;
      _selectedDrawingId = null;
      _hoveredVisibleIndex = null;
      _cursorY = null;
      _isDraggingChart = false;
    }
    if (oldWidget.liveCandles != widget.liveCandles ||
        !identical(oldWidget.candles, widget.candles) ||
        oldWidget.candles.length != widget.candles.length ||
        !identical(oldWidget.userTrades, widget.userTrades) ||
        oldWidget.userTrades.length != widget.userTrades.length ||
        !identical(oldWidget.activePositions, widget.activePositions) ||
        oldWidget.activePositions.length != widget.activePositions.length ||
        oldWidget.symbol != widget.symbol ||
        oldWidget.timeframe != widget.timeframe) {
      _recomputeSeries();
    }
  }

  @override
  void dispose() {
    widget.liveCandles?.removeListener(_liveChanged);
    _chartRevision.dispose();
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    super.dispose();
  }

  void _recomputeSeries() {
    final candles = mergeLiveCandles(widget.candles, widget.liveCandles?.value, widget.symbol, widget.timeframe);
    _computedSeries = SuperchartMath.computeSeries(candles);
    _remapDrawingAnchors();
    _matchedUserTrades = widget.symbol.isEmpty
        ? const []
        : SuperchartMath.matchUserTradesToCandles(
            candles: candles,
            symbol: widget.symbol,
            timeframe: widget.timeframe,
            trades: widget.userTrades,
            activePositions: widget.activePositions,
          );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _chartRevision.value++;
    });
    final int total = _computedSeries.length;
    if (total == 0) {
      _visibleCount = 90;
      _rightOffset = 0;
      return;
    }
    final int minVis = math.min(20, total);
    final int maxVis = math.max(20, total);
    _visibleCount = _visibleCount.clamp(minVis, maxVis).toInt();
    final int maxOffset = math.max(0, total - _visibleCount);
    _rightOffset = _rightOffset.clamp(0, maxOffset).toInt();
  }

  void _remapDrawingAnchors() {
    final indices = <int, int>{};
    for (final candle in _computedSeries) {
      final timestamp = SuperchartMath.candleEpochMs(candle.raw.timestamp);
      if (timestamp > 0) indices[timestamp] = candle.globalIndex;
    }
    ChartAnchor? remapAnchor(ChartAnchor anchor) {
      final index = indices[anchor.candleTimestampMs];
      if (index == null) return null;
      return ChartAnchor(
        candleIndex: index,
        candleTimestampMs: anchor.candleTimestampMs,
        price: anchor.price,
      );
    }

    ChartDrawing? remapDrawing(ChartDrawing drawing) {
      final start = remapAnchor(drawing.start);
      final end = drawing.end == null ? null : remapAnchor(drawing.end!);
      // Missing candles must never inherit another candle's index.
      if (start == null || (drawing.end != null && end == null)) return null;
      return drawing.copyWith(start: start, end: end);
    }

    final remapped = _drawings
        .map(remapDrawing)
        .whereType<ChartDrawing>()
        .toList();
    _drawings
      ..clear()
      ..addAll(remapped);
    if (_draftDrawing != null) _draftDrawing = remapDrawing(_draftDrawing!);
    if (!_drawings.any((drawing) => drawing.id == _selectedDrawingId)) {
      _selectedDrawingId = null;
    }
  }

  void _zoomBy(int deltaCandles) {
    final int total = _computedSeries.length;
    if (total <= 10) return;
    final int minVis = math.min(18, total);
    final int nextVis = (_visibleCount + deltaCandles)
        .clamp(minVis, total)
        .toInt();
    final int maxOffset = math.max(0, total - nextVis);
    setState(() {
      _visibleCount = nextVis;
      _rightOffset = _rightOffset.clamp(0, maxOffset).toInt();
    });
  }

  void _resetView() {
    final int total = _computedSeries.length;
    setState(() {
      _visibleCount = math.min(90, math.max(20, total));
      _rightOffset = 0;
      _hoveredVisibleIndex = null;
      _cursorY = null;
    });
  }

  ChartAnchor _buildAnchor(
    Offset localPos,
    SuperchartLayout layout,
    List<ComputedCandle> visibleCandles,
    int startIndex,
  ) {
    final int visIdx = layout.localXToVisibleIndex(localPos.dx);
    final candle = visibleCandles[visIdx];
    final double rawPrice = layout.yToPrice(localPos.dy);

    double snappedPrice = rawPrice;
    if (_config.magnetSnap) {
      final candidates = [
        candle.raw.open,
        candle.raw.high,
        candle.raw.low,
        candle.raw.close,
      ];
      double bestDist = double.infinity;
      for (final p in candidates) {
        final py = layout.priceToY(p);
        final dist = (py - localPos.dy).abs();
        if (dist < 18.0 && dist < bestDist) {
          bestDist = dist;
          snappedPrice = p;
        }
      }
    }

    return ChartAnchor(
      candleIndex: startIndex + visIdx,
      candleTimestampMs: SuperchartMath.candleEpochMs(candle.raw.timestamp),
      price: snappedPrice,
    );
  }

  void _openFullscreenSuperchart() {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.86),
      builder: (dialogCtx) {
        return ValueListenableBuilder<int>(valueListenable: _chartRevision,
          builder: (context, revision, child) => StatefulBuilder(
          builder: (ctx, modalSetState) {
            void syncState(VoidCallback fn) {
              setState(fn);
              modalSetState(() {});
            }

            return Dialog(
              backgroundColor: QuantTheme.surface,
              insetPadding: const EdgeInsets.all(14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: QuantTheme.line),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSuperchartWorkspace(
                      isFullscreen: true,
                      onStateChange: syncState,
                      onToggleFullscreen: () => Navigator.of(dialogCtx).pop(),
                    ),
                  ],
                ),
              ),
            );
          },
        ));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_computedSeries.isEmpty) {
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildAdvisorySlot(),
        const SizedBox(height: 10),
        _buildSuperchartWorkspace(
          isFullscreen: false,
          onStateChange: setState,
          onToggleFullscreen: _openFullscreenSuperchart,
        ),
      ],
    );
  }

  Widget _buildSuperchartWorkspace({
    required bool isFullscreen,
    required void Function(VoidCallback) onStateChange,
    required VoidCallback onToggleFullscreen,
  }) {
    final int total = _computedSeries.length;
    final int effectiveVis = _visibleCount
        .clamp(math.min(18, total), total)
        .toInt();
    final int maxOffset = math.max(0, total - effectiveVis);
    final int effectiveOffset = _rightOffset.clamp(0, maxOffset).toInt();

    final int endIndex = total - effectiveOffset;
    final int startIndex = math.max(0, endIndex - effectiveVis);
    final visibleCandles = _computedSeries.sublist(startIndex, endIndex);

    final volumeProfile = _config.showVolumeProfile
        ? SuperchartMath.computeVolumeProfile(visibleCandles)
        : const VolumeProfileData(
            buckets: [],
            pocPrice: 0,
            vahPrice: 0,
            valPrice: 0,
            maxBucketVolume: 0,
          );

    final int activeGlobalIndex =
        (_hoveredVisibleIndex != null &&
            _hoveredVisibleIndex! >= 0 &&
            _hoveredVisibleIndex! < visibleCandles.length)
        ? startIndex + _hoveredVisibleIndex!
        : startIndex + visibleCandles.length - 1;

    final activeCandle = _computedSeries[activeGlobalIndex].raw;
    final activeUserTrades = _matchedUserTrades
        .where((t) => t.candleIndex == activeGlobalIndex)
        .toList();

    final int activePanes =
        (_config.showVolumePane ? 1 : 0) +
        (_config.showRsiPane ? 1 : 0) +
        (_config.showAiHeatmap ? 1 : 0);
    final double normalHeight = 340.0 + (activePanes * 32.0);
    final bool shiftActive =
        _isShiftHeld || HardwareKeyboard.instance.isShiftPressed;

    final MouseCursor chartCursor;
    if (_activeTool != ChartDrawingTool.crosshair) {
      chartCursor = SystemMouseCursors.click;
    } else if (_isDraggingChart) {
      chartCursor = SystemMouseCursors.grabbing;
    } else if (shiftActive) {
      chartCursor = SystemMouseCursors.grab;
    } else {
      chartCursor = SystemMouseCursors.precise;
    }

    final bool enablePanGesture =
        _activeTool != ChartDrawingTool.crosshair || shiftActive;

    final chartArea = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SuperchartDrawingDock(
          activeTool: _activeTool,
          onToolSelected: (tool) => onStateChange(() {
            _activeTool = tool;
            _draftDrawing = null;
          }),
          magnetSnap: _config.magnetSnap,
          onToggleMagnet: () => onStateChange(() {
            _config = _config.copyWith(magnetSnap: !_config.magnetSnap);
          }),
          drawingsCount: _drawings.length,
          onUndoDrawing: () => onStateChange(() {
            if (_drawings.isNotEmpty) {
              _drawings.removeLast();
              _selectedDrawingId = null;
            }
          }),
          onClearDrawings: () => onStateChange(() {
            _drawings.clear();
            _draftDrawing = null;
            _selectedDrawingId = null;
          }),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(6, 8, 4, 6),
            decoration: BoxDecoration(
              color: QuantTheme.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: shiftActive
                    ? QuantTheme.cyan.withValues(alpha: 0.65)
                    : QuantTheme.line,
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final canvasSize = Size(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                final layout = SuperchartLayout.compute(
                  size: canvasSize,
                  visibleCandles: visibleCandles,
                  startIndex: startIndex,
                  config: _config,
                  entryPrice: widget.entryPrice,
                  stopLoss: widget.stopLoss,
                  takeProfit1: widget.takeProfit1,
                  takeProfit2: widget.takeProfit2,
                  advisory: widget.advisory,
                );

                return Listener(
                  onPointerSignal: (signal) {
                    if (signal is PointerScrollEvent) {
                      final bool hasShift =
                          HardwareKeyboard.instance.isShiftPressed ||
                          _isShiftHeld;
                      if (!hasShift) return;
                      GestureBinding.instance.pointerSignalResolver.register(
                        signal,
                        (PointerSignalEvent event) {
                          if (event is! PointerScrollEvent) return;
                          final double rawDelta =
                              event.scrollDelta.dy.abs() >=
                                  event.scrollDelta.dx.abs()
                              ? event.scrollDelta.dy
                              : event.scrollDelta.dx;
                          if (rawDelta == 0) return;
                          final int delta = rawDelta > 0 ? 10 : -10;
                          onStateChange(() {
                            final int minVis = math.min(18, total);
                            final int nextVis = (_visibleCount + delta)
                                .clamp(minVis, total)
                                .toInt();
                            final int nextMaxOff = math.max(0, total - nextVis);
                            _visibleCount = nextVis;
                            _rightOffset = _rightOffset
                                .clamp(0, nextMaxOff)
                                .toInt();
                          });
                        },
                      );
                    }
                  },
                  child: MouseRegion(
                    cursor: chartCursor,
                    onHover: (event) {
                      final int visIdx = layout.localXToVisibleIndex(
                        event.localPosition.dx,
                      );
                      final bool pressedNow =
                          HardwareKeyboard.instance.isShiftPressed;
                      onStateChange(() {
                        _isShiftHeld = pressedNow;
                        _hoveredVisibleIndex = visIdx;
                        _cursorY = event.localPosition.dy;
                        if (_draftDrawing != null) {
                          final anchor = _buildAnchor(
                            event.localPosition,
                            layout,
                            visibleCandles,
                            startIndex,
                          );
                          _draftDrawing = _draftDrawing!.copyWith(end: anchor);
                        }
                      });
                    },
                    onExit: (_) {
                      onStateChange(() {
                        _hoveredVisibleIndex = null;
                        _cursorY = null;
                        _isDraggingChart = false;
                      });
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onDoubleTap: () => onStateChange(() {
                        _visibleCount = math.min(90, math.max(20, total));
                        _rightOffset = 0;
                      }),
                      onTapDown: (details) {
                        if (_activeTool == ChartDrawingTool.crosshair) return;
                        final anchor = _buildAnchor(
                          details.localPosition,
                          layout,
                          visibleCandles,
                          startIndex,
                        );
                        onStateChange(() {
                          if (_activeTool == ChartDrawingTool.horizontalLine) {
                            final id = DateTime.now().microsecondsSinceEpoch
                                .toString();
                            _drawings.add(
                              ChartDrawing(
                                id: id,
                                tool: ChartDrawingTool.horizontalLine,
                                start: anchor,
                                end: anchor,
                                color: ChartDrawing.defaultColorForTool(
                                  ChartDrawingTool.horizontalLine,
                                ),
                              ),
                            );
                            _selectedDrawingId = id;
                            _activeTool = ChartDrawingTool.crosshair;
                          } else if (_draftDrawing == null) {
                            _draftDrawing = ChartDrawing(
                              id: DateTime.now().microsecondsSinceEpoch
                                  .toString(),
                              tool: _activeTool,
                              start: anchor,
                              end: anchor,
                              color: ChartDrawing.defaultColorForTool(
                                _activeTool,
                              ),
                            );
                          } else {
                            final completed = _draftDrawing!.copyWith(
                              end: anchor,
                            );
                            _drawings.add(completed);
                            _selectedDrawingId = completed.id;
                            _draftDrawing = null;
                            _activeTool = ChartDrawingTool.crosshair;
                          }
                        });
                      },
                      onPanStart: !enablePanGesture
                          ? null
                          : (details) {
                              _panRemainderPx = 0.0;
                              if (_activeTool == ChartDrawingTool.crosshair) {
                                onStateChange(() => _isDraggingChart = true);
                                return;
                              }
                              if (_activeTool ==
                                  ChartDrawingTool.horizontalLine) {
                                return;
                              }
                              final anchor = _buildAnchor(
                                details.localPosition,
                                layout,
                                visibleCandles,
                                startIndex,
                              );
                              onStateChange(() {
                                _draftDrawing = ChartDrawing(
                                  id: DateTime.now().microsecondsSinceEpoch
                                      .toString(),
                                  tool: _activeTool,
                                  start: anchor,
                                  end: anchor,
                                  color: ChartDrawing.defaultColorForTool(
                                    _activeTool,
                                  ),
                                );
                              });
                            },
                      onPanUpdate: !enablePanGesture
                          ? null
                          : (details) {
                              if (_activeTool == ChartDrawingTool.crosshair) {
                                final bool hasShift =
                                    HardwareKeyboard.instance.isShiftPressed ||
                                    _isShiftHeld;
                                if (!hasShift) return;
                                _panRemainderPx += details.delta.dx;
                                final double step = math.max(2.0, layout.stepX);
                                final int candleShift = (_panRemainderPx / step)
                                    .truncate();
                                if (candleShift != 0) {
                                  _panRemainderPx -= candleShift * step;
                                  onStateChange(() {
                                    _rightOffset = (_rightOffset + candleShift)
                                        .clamp(0, maxOffset)
                                        .toInt();
                                  });
                                }
                              } else if (_draftDrawing != null) {
                                final anchor = _buildAnchor(
                                  details.localPosition,
                                  layout,
                                  visibleCandles,
                                  startIndex,
                                );
                                onStateChange(() {
                                  _draftDrawing = _draftDrawing!.copyWith(
                                    end: anchor,
                                  );
                                });
                              }
                            },
                      onPanEnd: !enablePanGesture
                          ? null
                          : (_) {
                              onStateChange(() {
                                _isDraggingChart = false;
                                if (_draftDrawing != null) {
                                  _drawings.add(_draftDrawing!);
                                  _selectedDrawingId = _draftDrawing!.id;
                                  _draftDrawing = null;
                                  _activeTool = ChartDrawingTool.crosshair;
                                }
                              });
                            },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CustomPaint(
                            painter: SuperchartMainPainter(
                              visibleCandles: visibleCandles,
                              startIndex: startIndex,
                              config: _config,
                              volumeProfile: volumeProfile,
                              userTrades: _matchedUserTrades,
                              entryPrice: widget.entryPrice,
                              stopLoss: widget.stopLoss,
                              takeProfit1: widget.takeProfit1,
                              takeProfit2: widget.takeProfit2,
                              advisory: widget.advisory,
                              hoveredVisibleIndex: _hoveredVisibleIndex,
                              cursorY: _cursorY,
                            ),
                          ),
                          CustomPaint(
                            painter: SuperchartOverlayPainter(
                              visibleCandles: visibleCandles,
                              startIndex: startIndex,
                              config: _config,
                              entryPrice: widget.entryPrice,
                              stopLoss: widget.stopLoss,
                              takeProfit1: widget.takeProfit1,
                              takeProfit2: widget.takeProfit2,
                              advisory: widget.advisory,
                              drawings: _drawings,
                              draftDrawing: _draftDrawing,
                              selectedDrawingId: _selectedDrawingId,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SuperchartTopToolbar(
          config: _config,
          visibleTools: _visibleTools,
          onEditTools: _editTools,
          onConfigChanged: (next) { onStateChange(() => _config = next); _saveTools(); },
          onZoomIn: () {
            _zoomBy(-12);
            onStateChange(() {});
          },
          onZoomOut: () {
            _zoomBy(12);
            onStateChange(() {});
          },
          onResetView: () {
            _resetView();
            onStateChange(() {});
          },
          isFullscreen: isFullscreen,
          onToggleFullscreen: onToggleFullscreen,
        ),
        const SizedBox(height: 8),
        const Tooltip(
          message: 'الأخضر BUY: توصية محسوبة على شمعة التقرير الحالي. الفيروزي BOTTOM: قاع محتمل. الكهرماني: شراء منفذ من سجل الصفقات بتوقيت UTC. النصيحة الحالية ليست دليلاً على قرار تاريخي.',
          child: Text(
            '▲ توصية شراء   ◆ قاع محتمل   ★ شراء منفذ | النصيحة المعروضة حالية',
            style: TextStyle(color: QuantTheme.muted, fontSize: 11),
          ),
        ),
        SuperchartTelemetryStrip(
          candle: activeCandle,
          volumeProfile: volumeProfile,
          activeTool: _activeTool,
          visibleCount: visibleCandles.length,
          totalCount: total,
          isShiftHeld: shiftActive,
          hoveredUserTrades: activeUserTrades,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: _buildHoveredSignalExplanationBanner(
            activeCandle,
            activeUserTrades,
          ),
        ),
        const SizedBox(height: 8),
        if (isFullscreen)
          Expanded(child: chartArea)
        else
          SizedBox(height: normalHeight, child: chartArea),
      ],
    );

    return isFullscreen ? Expanded(child: content) : content;
  }

  Widget _buildAdvisorySlot() => LayoutBuilder(
    builder: (context, constraints) => SizedBox(
      height: constraints.maxWidth < 720 ? 285 : 215,
      child: widget.advisoryBanner == null
          ? null
          : SingleChildScrollView(child: widget.advisoryBanner),
    ),
  );

  Widget _buildHoveredSignalExplanationBanner(
    CandlePoint c,
    List<ChartUserTradeMarker> userTradesOnCandle,
  ) {
    if (userTradesOnCandle.isNotEmpty) {
      final t = userTradesOnCandle.last;
      final isBuy = t.isBuy;
      final color = isBuy ? QuantTheme.amber : QuantTheme.violet;
      final actionLabel = isBuy ? '★ شراء منفذ' : '★ صفقتك المنفّذة: بيع فوري';
      final pnlSuffix = (!isBuy && t.realizedPnlPct != null)
          ? ' | النتيجة: ${t.realizedPnlPct! >= 0 ? '+' : ''}${t.realizedPnlPct!.toStringAsFixed(2)}%'
          : '';

      return Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: color.withValues(alpha: 0.65)),
        ),
        child: Row(
          children: [
            Icon(Icons.stars_rounded, color: color, size: 16),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                '$actionLabel | المصدر: سجل التنفيذ | UTC: ${t.timestampUtc} | عند سعر ${formatSuperchartPrice(t.price)}  |  الكمية: ${t.quantity.toStringAsFixed(6)}  |  المبلغ: \$${t.usdtAmount.toStringAsFixed(2)}$pnlSuffix',
                style: TextStyle(
                  color: color,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    if (c.signal == 'HOLD') {
      final totalMatched = _matchedUserTrades.length;
      final targetSym = SuperchartMath.normalizeSymbol(widget.symbol);
      final activePosForSymbol = widget.activePositions
          .where((p) => SuperchartMath.normalizeSymbol(p.symbol) == targetSym)
          .toList();

      String hintText;
      Color hintColor = QuantTheme.muted;
      IconData hintIcon = Icons.insights_rounded;

      if (totalMatched > 0) {
        hintText =
            'يظهر على الشارت ($totalMatched) رمز ★ يحدد الشموع التي نفّذت عندها صفقاتك (استخدم Shift + سحب للرجوع في التاريخ).';
        hintColor = QuantTheme.amber;
        hintIcon = Icons.stars_rounded;
      } else if (activePosForSymbol.isNotEmpty) {
        final pos = activePosForSymbol.first;
        hintText =
            '★ صفقة شراء نشطة عند ${formatSuperchartPrice(pos.entryPrice)} (${pos.createdAt.replaceFirst('T', ' ')}) — اختر فريم 15m أو 1h أو 4h لإظهار شمعة الشراء.';
        hintColor = QuantTheme.amber;
        hintIcon = Icons.stars_rounded;
      } else {
        hintText = '▲ توصية شراء محسوبة • ◆ قاع محتمل • ★ شراء منفذ من السجل. إشارات التقرير الحالي لا تثبت التوصية التاريخية.';
      }

      return Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: QuantTheme.background,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: totalMatched > 0
                ? QuantTheme.amber.withValues(alpha: 0.45)
                : QuantTheme.line,
          ),
        ),
        child: Row(
          children: [
            Icon(hintIcon, color: hintColor, size: 15),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                hintText,
                style: TextStyle(
                  color: hintColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    String title = '';
    String desc = '';
    Color color = QuantTheme.cyan;

    if (c.signal == 'BUY') {
      title =
          '▲ توصية شراء | احتمال AI: ${(c.aiProb * 100).toStringAsFixed(0)}%';
      desc =
          'إشارة BUY محسوبة ضمن التقرير الحالي لهذه الشمعة؛ لا تثبت ما عُرض وقت صفقة قديمة. وقت الشمعة: ${c.time}.';
      color = QuantTheme.emerald;
    } else if (c.signal == 'FILTERED') {
      title = '✕ حظر دخول عند القمة';
      desc = 'رصد نظام حماية القمم تشبعاً أو مقاومة قريبة ومنع الشراء المتأخر — انتظر تصحيح السعر نحو EMA20.';
      color = QuantTheme.amber;
    } else if (c.signal == 'BOTTOM') {
      title = '◆ قاع محتمل (BOTTOM)';
      desc =
          'منطقة مراقبة BOTTOM، وليست توصية شراء. وقت الشمعة: ${c.time}. راقب تأكيد الارتداد وMTF.';
      color = QuantTheme.cyan;
    } else if (c.signal.startsWith('SELL')) {
      title = '▼ إشارة خروج / جني أرباح (${c.signal})';
      desc = 'تحقق الهدف TP أو كسر وقف الخسارة/ضعف الزخم — تأمين الأرباح المحققة أو حماية رأس المال.';
      color = QuantTheme.crimson;
    }

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.55)),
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
