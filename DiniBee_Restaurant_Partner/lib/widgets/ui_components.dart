import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/settings/state/settings_provider.dart';
import '../features/session/state/owner_session_provider.dart';
import '../core/network/api_config.dart';

import '../core/app_theme.dart';
import '../models/app_models.dart';

class PageFrame extends StatelessWidget {
  const PageFrame({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 20),
    this.scrollable = true,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: scrollable ? SingleChildScrollView(child: content) : content,
      ),
    );
  }
}

class AppHeader extends StatelessWidget {
  const AppHeader({
    required this.title,
    this.subtitle,
    this.showBack = false,
    this.leading,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool showBack;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 430;
    final heading = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (leading != null)
          Padding(padding: const EdgeInsets.only(right: 8), child: leading!)
        else if (showBack)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: showBack || leading != null ? 5 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: narrow ? 2 : null,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ),
        if (!narrow)
          ...actions.map((action) => Padding(
            padding: const EdgeInsets.only(left: 4), child: action,
          )),
      ],
    );
    if (!narrow || actions.isEmpty) return heading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading,
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 6,
          runSpacing: 6,
          children: actions,
        ),
      ],
    );
  }
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.backgroundColor,
    this.borderColor,
    this.radius = 12,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color effectiveBg;
    if (backgroundColor == null || backgroundColor == AppColors.surface) {
      effectiveBg = isDark ? AppColors.darkSurface : AppColors.surface;
    } else if (isDark && (backgroundColor == AppColors.peachSoft || backgroundColor == const Color(0xFFFFF8F4))) {
      effectiveBg = const Color(0xFF2A2421);
    } else {
      effectiveBg = backgroundColor!;
    }

    Color effectiveBorder;
    if (borderColor == null || borderColor == AppColors.border) {
      effectiveBorder = isDark ? AppColors.darkBorder : AppColors.border;
    } else if (isDark && (borderColor == AppColors.peach || borderColor == const Color(0xFFFFF1EA))) {
      effectiveBorder = const Color(0xFF4A3528);
    } else {
      effectiveBorder = borderColor!;
    }

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: effectiveBorder),
    );

    if (onTap == null) {
      return Material(
        color: effectiveBg,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      );
    }

    return Material(
      color: effectiveBg,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    required this.icon,
    required this.color,
    this.background,
    this.size = 38,
    this.iconSize = 20,
    super.key,
  });

  final IconData icon;
  final Color color;
  final Color? background;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.caption,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String? caption;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppIconBadge(icon: icon, color: color, size: 24, iconSize: 13),
              if (caption != null)
                Flexible(
                  child: Text(
                    caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkMuted : AppColors.body,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkText : AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, this.action, this.onAction, super.key});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(foregroundColor: AppColors.primary, visualDensity: VisualDensity.compact),
            child: Text(action!, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          ),
      ],
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({required this.label, required this.color, required this.background, this.icon, super.key});

  factory StatusPill.reservation(ReservationStatus status) => StatusPill(
        label: status.label,
        color: status.color,
        background: status.background,
      );

  final String label;
  final Color color;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: 13),
            const SizedBox(width: 4),
          ],
          Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class ReservationListTile extends StatelessWidget {
  const ReservationListTile({required this.reservation, this.onTap, this.compact = false, super.key});

  final Reservation reservation;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: compact ? 9 : 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 60,
                  child: Text(
                    reservation.time,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkText : AppColors.ink,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    reservation.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkText : AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                StatusPill.reservation(reservation.status),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 17,
                  color: AppColors.body,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 5,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusPill(
                  label: reservation.type.label,
                  color: reservation.type.color,
                  background: reservation.type.color.withValues(alpha: 0.10),
                  icon: reservation.type.icon,
                ),
                _InlineReservationFact(
                  icon: Icons.groups_2_outlined,
                  value: '${reservation.guests} Guests',
                ),
                _InlineReservationFact(
                  icon: Icons.table_restaurant_outlined,
                  value: '${reservation.table} · ${reservation.area}',
                ),
                _InlineReservationFact(
                  icon: Icons.payments_outlined,
                  value: reservation.paymentStatus.label,
                  color: reservation.paymentStatus.color,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineReservationFact extends StatelessWidget {
  const _InlineReservationFact({
    required this.icon,
    required this.value,
    this.color = AppColors.body,
  });

  final IconData icon;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(value, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({required this.label, required this.onPressed, this.icon, this.expanded = true, super.key});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18),
            const SizedBox(width: 7),
          ],
          Text(label),
        ],
      ),
    );
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class EmptySpace extends StatelessWidget {
  const EmptySpace(this.height, {super.key});
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(height: height);
}

class SettingTile extends StatelessWidget {
  const SettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.color = AppColors.primary,
    this.trailing,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? AppColors.darkText : AppColors.ink;
    final subtitleColor = isDark ? AppColors.darkMuted : AppColors.muted;
    final chevronColor = isDark ? AppColors.darkMuted : AppColors.body;

    return Material(
      color: Colors.transparent,
      type: MaterialType.transparency,
      child: ListTile(
        onTap: onTap,
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        leading: AppIconBadge(icon: icon, color: color, size: 34, iconSize: 17),
        title: Text(title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: titleColor)),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 12.5, color: subtitleColor), maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: trailing ?? Icon(Icons.chevron_right_rounded, size: 18, color: chevronColor),
      ),
    );
  }
}

class LabelField extends StatelessWidget {
  const LabelField({
    required this.label,
    this.controller,
    this.hint,
    this.initialValue,
    this.keyboardType,
    this.maxLines = 1,
    this.readOnly = false,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.onSaved,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? initialValue;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool readOnly;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function(String?)? onSaved;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: isDark ? AppColors.darkBody : AppColors.body,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          initialValue: controller == null ? initialValue : null,
          keyboardType: keyboardType,
          maxLines: maxLines,
          readOnly: readOnly,
          validator: validator,
          onChanged: onChanged,
          onSaved: onSaved,
          decoration: InputDecoration(hintText: hint, suffixIcon: suffixIcon),
        ),
      ],
    );
  }
}

void showAppMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class RestaurantLogo extends StatelessWidget {
  const RestaurantLogo({this.radius = 21, super.key});

  final double radius;

  @override
  Widget build(BuildContext context) {
    final restaurant = context.watch<SettingsProvider>().restaurant;
    final token = context.watch<OwnerSessionProvider>().token;
    String rawLogoUrl = restaurant?['logoUrl']?.toString().trim() ?? '';
    // The backend can return logo uploads as restaurant documents even when
    // the top-level logoUrl field has not yet been populated.
    if (rawLogoUrl.isEmpty && restaurant?['documents'] is List) {
      for (final doc in (restaurant!['documents'] as List).reversed) {
        if (doc is Map && doc['documentType']?.toString().toUpperCase() == 'LOGO') {
          rawLogoUrl = doc['fileUrl']?.toString().trim() ?? '';
          if (rawLogoUrl.isNotEmpty) break;
        }
      }
    }

    Widget fallback() => CircleAvatar(
          radius: radius,
          backgroundImage: const AssetImage('assets/images/restaurant.png'),
          backgroundColor: AppColors.surface,
        );

    if (rawLogoUrl.isEmpty) return fallback();

    final apiUri = Uri.parse(ApiConfig.baseUrl);
    final origin = '${apiUri.scheme}://${apiUri.host}${apiUri.hasPort ? ':${apiUri.port}' : ''}';
    final resolvedLogoUrl = rawLogoUrl.startsWith('http://') || rawLogoUrl.startsWith('https://')
        ? rawLogoUrl
        : '$origin${rawLogoUrl.startsWith('/') ? '' : '/'}$rawLogoUrl';

    return ClipOval(
      child: Image.network(
        resolvedLogoUrl,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        headers: token == null || token.isEmpty
            ? null
            : <String, String>{'Authorization': 'Bearer $token'},
        errorBuilder: (_, __, ___) => fallback(),
      ),
    );
  }
}
