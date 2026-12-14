// Widget dung lai o nhieu man hinh: card, o so lieu, tieu de nhom, o cai dat.

import 'package:flutter/material.dart';

/// Card nen chung, co the bam duoc, co vien mem.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    final Widget body = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? t.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: borderColor ?? t.colorScheme.outlineVariant.withOpacity(0.4),
        ),
      ),
      child: child,
    );
    if (onTap == null) return body;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: body,
      ),
    );
  }
}

/// O hien mot so lieu: bieu tuong, nhan nho, gia tri lon.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.valueKey,
    this.accent,
    this.danger = false,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final String value;

  /// Key gan truc tiep vao Text gia tri (de test tim thay).
  final Key? valueKey;
  final Color? accent;
  final bool danger;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    final Color tone = danger
        ? t.colorScheme.error
        : (highlight ? (accent ?? t.colorScheme.primary) : t.colorScheme.onSurface);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 16, color: t.colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.textTheme.labelSmall?.copyWith(
                    color: t.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              key: valueKey,
              style: t.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: tone,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tieu de mot nhom noi dung, co the kem nut ben phai.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: t.textTheme.labelSmall?.copyWith(
                color: t.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// Nhan trang thai ngan (GPS, dang chay, cho...).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.compact = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null)
            Icon(icon, size: 13, color: color)
          else
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          const SizedBox(width: 6),
          Text(
            label,
            style: t.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// O trong danh sach cai dat: bieu tuong trong o tron, tieu de, mo ta, mui ten.
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.danger = false,
    this.tint,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool danger;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    final Color color = danger ? t.colorScheme.error : (tint ?? t.colorScheme.primary);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 21, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: t.textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                      color: danger ? t.colorScheme.error : null,
                    ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: t.textTheme.bodySmall?.copyWith(
                        color: t.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: t.colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

/// Dong "nhan - gia tri" de doc nhanh thong tin.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.valueKey,
    this.valueColor,
    this.monospace = false,
  });

  final String label;
  final String value;
  final Key? valueKey;
  final Color? valueColor;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              key: valueKey,
              textAlign: TextAlign.right,
              style: t.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: valueColor,
                fontFamily: monospace ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sac thai cua khung thong bao.
enum NoticeTone { info, success, warning, error }

/// Khung thong bao mot doan: bieu tuong + chu.
/// - [filled] true: nen mau nhat + vien mau (thong bao loi, canh bao, ket qua).
/// - [filled] false: chi la card thuong kem bieu tuong (ghi chu huong dan).
class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.message,
    this.title,
    this.icon,
    this.tone = NoticeTone.info,
    this.filled = false,
    this.margin,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  });

  final String message;
  final String? title;
  final IconData? icon;
  final NoticeTone tone;
  final bool filled;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry padding;

  static IconData _defaultIcon(NoticeTone tone) {
    switch (tone) {
      case NoticeTone.info:
        return Icons.info_outline;
      case NoticeTone.success:
        return Icons.check_circle_outline;
      case NoticeTone.warning:
        return Icons.warning_amber_rounded;
      case NoticeTone.error:
        return Icons.error_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    final Color color = switch (tone) {
      NoticeTone.error => t.colorScheme.error,
      NoticeTone.warning => const Color(0xFFF0A63C),
      NoticeTone.success || NoticeTone.info => t.colorScheme.primary,
    };
    final Widget body = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon ?? _defaultIcon(tone), size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (title != null) ...<Widget>[
                Text(
                  title!,
                  style: t.textTheme.titleSmall?.copyWith(color: filled ? color : null),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                message,
                style: t.textTheme.bodySmall?.copyWith(
                  color: filled ? color : t.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final Widget card = filled
        ? AppCard(
            color: color.withOpacity(0.10),
            borderColor: color.withOpacity(0.32),
            padding: padding,
            child: body,
          )
        : AppCard(padding: padding, child: body);
    if (margin == null) return card;
    return Padding(padding: margin!, child: card);
  }
}

/// Card mo ta ngan + cac nut hanh dong rong het be ngang.
class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.message,
    this.title,
    this.actions = const <Widget>[],
    this.spacing = 10,
  });

  final String message;
  final String? title;
  final List<Widget> actions;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (title != null) ...<Widget>[
            Text(title!, style: t.textTheme.titleMedium?.copyWith(fontSize: 15)),
            const SizedBox(height: 4),
          ],
          Text(
            message,
            style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
          for (int i = 0; i < actions.length; i++) ...<Widget>[
            SizedBox(height: i == 0 ? 12 : spacing),
            SizedBox(width: double.infinity, child: actions[i]),
          ],
        ],
      ),
    );
  }
}

/// Card thong tin: cac dong (thuong la [InfoRow]) ngan nhau bang duong ke.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.rows,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    this.color,
  });

  final List<Widget> rows;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    return AppCard(
      padding: padding,
      color: color,
      child: Column(
        children: <Widget>[
          for (int i = 0; i < rows.length; i++) ...<Widget>[
            if (i > 0)
              Divider(height: 1, color: t.colorScheme.outlineVariant.withOpacity(0.3)),
            rows[i],
          ],
        ],
      ),
    );
  }
}

/// Trang thai rong: bieu tuong, tieu de, mo ta.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
  });

  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: t.colorScheme.primary.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: t.colorScheme.primary),
            ),
            const SizedBox(height: 16),
            Text(title, style: t.textTheme.titleMedium, textAlign: TextAlign.center),
            if (message != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
