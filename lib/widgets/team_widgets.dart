import 'package:flutter/material.dart';

import 'design_widgets.dart';

abstract final class TeamTheme {
  static const background = Color(0xFFF6F3FA);
  static const border = Color(0xFFECE6F3);
  static const ink = Color(0xFF1F1233);
  static const muted = Color(0xFF6B6280);
  static const good = Color(0xFF12915A);
  static const goodSoft = Color(0xFFE3F5EC);
  static const warn = Color(0xFFB26A00);
  static const warnSoft = Color(0xFFFFF3DC);
  static const bad = Color(0xFFC23B3B);
  static const badSoft = Color(0xFFFBE6E6);
  static const neutralSoft = Color(0xFFF0ECF5);

  static const heading = TextStyle(
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w600,
    fontSize: 15,
    color: ink,
  );

  static (Color, Color) attendanceColors(int? percent) {
    if (percent == null) return (muted, neutralSoft);
    if (percent >= 75) return (good, goodSoft);
    if (percent >= 50) return (warn, warnSoft);
    return (bad, badSoft);
  }

  static AppBar appBar(String title, {List<Widget>? actions}) => AppBar(
    backgroundColor: QuizColors.darkPurple,
    foregroundColor: Colors.white,
    elevation: 0,
    centerTitle: false,
    title: Text(
      title,
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
        fontSize: 18,
      ),
    ),
    actions: actions,
  );

  static InputDecoration field(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, size: 20),
    filled: true,
    fillColor: neutralSoft,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: QuizColors.purple, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: bad),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: bad, width: 1.5),
    ),
  );
}

class TeamCard extends StatelessWidget {
  const TeamCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: TeamTheme.border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0F53009C),
          offset: Offset(0, 4),
          blurRadius: 14,
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

class TeamNotice extends StatelessWidget {
  const TeamNotice({
    super.key,
    required this.open,
    required this.text,
    this.action,
  });

  final bool open;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final color = open ? TeamTheme.good : TeamTheme.warn;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: open ? TeamTheme.goodSoft : TeamTheme.warnSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            open ? Icons.edit_calendar_rounded : Icons.lock_clock_rounded,
            color: color,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12.5, height: 1.4, color: color),
            ),
          ),
          if (action != null) ...[const SizedBox(width: 10), action!],
        ],
      ),
    );
  }
}

class TeamAvatar extends StatelessWidget {
  const TeamAvatar(this.name, {super.key, this.size = 44});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF7A2BC4), QuizColors.purple],
      ),
    ),
    child: Text(
      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
      style: TextStyle(
        color: Colors.white,
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
        fontSize: size * 0.4,
      ),
    ),
  );
}
