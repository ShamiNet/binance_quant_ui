import 'package:flutter/material.dart';

class InfoExplainBox extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final tooltipWidget = Tooltip(
      waitDuration: const Duration(milliseconds: 220),
      showDuration: const Duration(seconds: 12),
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1422),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.75),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      richMessage: TextSpan(
        style: const TextStyle(fontSize: 12, height: 1.45, color: Colors.white),
        children: [
          TextSpan(
            text: '📌 $title\n',
            style: TextStyle(
              color: accentColor,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const TextSpan(
            text: '• الفائدة: ',
            style: TextStyle(
              color: Colors.amberAccent,
              fontWeight: FontWeight.bold,
            ),
          ),
          TextSpan(text: '$benefit\n'),
          const TextSpan(
            text: '• كيفية الاستفادة: ',
            style: TextStyle(
              color: Color(0xFF00E676),
              fontWeight: FontWeight.bold,
            ),
          ),
          TextSpan(text: howToUse),
        ],
      ),
      child: showHelpIcon
          ? Stack(
              clipBehavior: Clip.none,
              children: [
                child,
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF101624).withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.info_outline, size: 12, color: accentColor),
                        const SizedBox(width: 3),
                        Text(
                          'شرح',
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : child,
    );

    return tooltipWidget;
  }
}
