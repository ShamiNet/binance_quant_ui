import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/assistant_focus.dart';

/// وحدة تحكم مركزية في إظهار مستطيلات الشرح:
/// تفعّل الشرح عند الضغط المطول على مفتاح Ctrl أو عند تشغيل مفتاح (وضع الشرح) في رأس الصفحة.
class ExplainModeController {
  static final ValueNotifier<bool> switchEnabled = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> ctrlHeld = ValueNotifier<bool>(false);
  static bool _listenerRegistered = false;

  static void ensureInitialized() {
    if (_listenerRegistered) return;
    _listenerRegistered = true;
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  static bool _handleKeyEvent(KeyEvent event) {
    final keys = HardwareKeyboard.instance.logicalKeysPressed;
    final isCtrl = keys.contains(LogicalKeyboardKey.controlLeft) ||
        keys.contains(LogicalKeyboardKey.controlRight);
    if (ctrlHeld.value != isCtrl) {
      ctrlHeld.value = isCtrl;
    }
    return false;
  }

  static bool get isActive => switchEnabled.value || ctrlHeld.value;
}

class InfoExplainBox extends StatefulWidget {
  final String title;
  final String benefit;
  final String howToUse;
  final Color accentColor;
  final Widget child;
  final bool showHelpIcon;

  const InfoExplainBox({
    super.key,
    required this.title,
    required this.benefit,
    required this.howToUse,
    this.accentColor = Colors.cyanAccent,
    required this.child,
    this.showHelpIcon = false,
  });

  @override
  State<InfoExplainBox> createState() => _InfoExplainBoxState();
}

class _InfoExplainBoxState extends State<InfoExplainBox> {
  @override
  void initState() {
    super.initState();
    ExplainModeController.ensureInitialized();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ExplainModeController.switchEnabled,
        ExplainModeController.ctrlHeld,
      ]),
      builder: (context, _) {
        final active = ExplainModeController.isActive;
        if (!active) {
          return widget.child;
        }

        return MouseRegion(
          onEnter: (_) {
            AssistantFocus.title = widget.title;
            AssistantFocus.help = '${widget.benefit}\n${widget.howToUse}';
          },
          onExit: (_) {
            if (AssistantFocus.title == widget.title) {
              AssistantFocus.title = '';
              AssistantFocus.help = '';
            }
          },
          child: Tooltip(
          waitDuration: const Duration(milliseconds: 120),
          showDuration: const Duration(seconds: 15),
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF0C1220),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.accentColor.withValues(alpha: 0.85),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.75),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          richMessage: TextSpan(
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.55,
              color: Colors.white,
            ),
            children: [
              TextSpan(
                text: '📘 ${widget.title}\n',
                style: TextStyle(
                  color: widget.accentColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                ),
              ),
              const TextSpan(
                text: '• ما فائدته؟ ',
                style: TextStyle(
                  color: Colors.amberAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextSpan(text: '${widget.benefit}\n'),
              const TextSpan(
                text: '• كيف تستفيد منه كمبتدئ؟ ',
                style: TextStyle(
                  color: Color(0xFF00E676),
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextSpan(text: widget.howToUse),
            ],
          ),
          child: widget.showHelpIcon
              ? Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: widget.accentColor.withValues(alpha: 0.45),
                          width: 1,
                        ),
                      ),
                      child: widget.child,
                    ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E1525),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: widget.accentColor.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.help_outline, size: 12, color: widget.accentColor),
                            const SizedBox(width: 3),
                            Text(
                              'مرّر للشرح',
                              style: TextStyle(
                                color: widget.accentColor,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : widget.child,
          ),
        );
      },
    );
  }
}
