import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/models.dart';

// ─── Color Constants ─────────────────────────────────────────────────────────

const Color _slate50 = Color(0xFFF8FAFC);
const Color _slate100 = Color(0xFFF1F5F9);
const Color _slate200 = Color(0xFFE2E8F0);
const Color _slate400 = Color(0xFF94A3B8);
const Color _slate500 = Color(0xFF64748B);
const Color _slate600 = Color(0xFF475569);
const Color _slate800 = Color(0xFF1E293B);
const Color _slate900 = Color(0xFF0F172A);

// ─── 1. AppInput ─────────────────────────────────────────────────────────────

class AppInput extends StatefulWidget {
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? placeholder;
  final TextInputType? keyboardType;
  final IconData? icon;
  final int maxLines;
  final TextCapitalization textCapitalization;

  const AppInput({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.placeholder,
    this.keyboardType,
    this.icon,
    this.maxLines = 1,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  State<AppInput> createState() => _AppInputState();
}

class _AppInputState extends State<AppInput> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant AppInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only sync from parent when the field does NOT have focus.
    // When focused, the controller is the source of truth (user is typing).
    if (!_focusNode.hasFocus && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).primaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label.toUpperCase(),
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _slate500,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _controller,
          focusNode: _focusNode,
          onChanged: widget.onChanged,
          keyboardType: widget.keyboardType,
          maxLines: widget.maxLines,
          textCapitalization: widget.textCapitalization,
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 14,
            color: _slate900,
          ),
          decoration: InputDecoration(
            hintText: widget.placeholder,
            hintStyle: TextStyle(fontFamily: 'Inter',
              fontSize: 14,
              color: _slate400,
            ),
            filled: true,
            fillColor: _slate50,
            prefixIcon: widget.icon != null
                ? Icon(widget.icon, size: 18, color: _slate400)
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _slate200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _slate200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: accent, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── 2. AppTextArea ──────────────────────────────────────────────────────────

class AppTextArea extends StatelessWidget {
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? placeholder;
  final int maxLines;

  const AppTextArea({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.placeholder,
    this.maxLines = 4,
  });

  @override
  Widget build(BuildContext context) {
    return AppInput(
      label: label,
      value: value,
      onChanged: onChanged,
      placeholder: placeholder,
      maxLines: maxLines,
    );
  }
}

// ─── 3. AddressFields ────────────────────────────────────────────────────────

class AddressFields extends StatefulWidget {
  final Address address;
  final ValueChanged<Address> onChanged;

  const AddressFields({
    super.key,
    required this.address,
    required this.onChanged,
  });

  @override
  State<AddressFields> createState() => _AddressFieldsState();
}

class _AddressFieldsState extends State<AddressFields> {
  bool _loading = false;

  Future<void> _lookupPincode(String zip) async {
    if (zip.length < 5 || zip.length > 6) return;
    setState(() => _loading = true);
    try {
      final uri = Uri.parse('https://api.zippopotam.us/in/$zip');
      final response = await HttpClient().getUrl(uri).then((r) => r.close());
      if (response.statusCode == 200) {
        final body = await response.transform(const Utf8Decoder()).join();
        final data = json.decode(body) as Map<String, dynamic>;
        final places = data['places'] as List?;
        if (places != null && places.isNotEmpty) {
          final place = places[0] as Map<String, dynamic>;
          final state = place['state'] as String? ?? '';
          final country = data['country'] as String? ?? '';
          widget.onChanged(widget.address.copyWith(
            zip: zip,
            state: state,
            country: country,
          ));
        }
      }
    } catch (_) {
      // Silently fail — pincode lookup is best-effort
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final address = widget.address;
    void onChanged(Address a) => widget.onChanged(a);

    return Column(
      children: [
        AppInput(
          label: 'Address Line 1',
          value: address.line1,
          onChanged: (v) => onChanged(address.copyWith(line1: v)),
          placeholder: 'Street address',
          icon: Icons.location_on_outlined,
        ),
        const SizedBox(height: 12),
        AppInput(
          label: 'Address Line 2',
          value: address.line2,
          onChanged: (v) => onChanged(address.copyWith(line2: v)),
          placeholder: 'Apt, suite, etc.',
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AppInput(
                label: 'City',
                value: address.city,
                onChanged: (v) => onChanged(address.copyWith(city: v)),
                placeholder: 'City',
                textCapitalization: TextCapitalization.words,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppInput(
                label: 'State',
                value: address.state,
                onChanged: (v) => onChanged(address.copyWith(state: v)),
                placeholder: 'State',
                textCapitalization: TextCapitalization.words,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AppInput(
                label: 'ZIP / Pincode',
                value: address.zip,
                onChanged: (v) {
                  onChanged(address.copyWith(zip: v));
                  if (v.length >= 5 && v.length <= 6 && RegExp(r'^\d+$').hasMatch(v)) {
                    _lookupPincode(v);
                  }
                },
                placeholder: 'ZIP',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppInput(
                label: 'Country',
                value: address.country,
                onChanged: (v) => onChanged(address.copyWith(country: v)),
                placeholder: 'Country',
                textCapitalization: TextCapitalization.words,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─── 4. AppCard ──────────────────────────────────────────────────────────────

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _slate200.withOpacity(0.8)),
        boxShadow: [
          BoxShadow(
            color: _slate200.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ─── 5. SectionLabel ─────────────────────────────────────────────────────────

class SectionLabel extends StatelessWidget {
  final String text;

  const SectionLabel({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: _slate400,
        letterSpacing: 1.4,
      ),
    );
  }
}

// ─── 6. StatusPill ───────────────────────────────────────────────────────────

class StatusPill extends StatelessWidget {
  final String status;

  const StatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final colors = _statusColors(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        status,
        style: TextStyle(fontFamily: 'Inter',
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: colors.$2,
        ),
      ),
    );
  }

  (Color bg, Color fg) _statusColors(String status) {
    switch (status) {
      case 'Draft':
        return (const Color(0xFFF1F5F9), const Color(0xFF64748B)); // slate
      case 'Sent':
        return (const Color(0xFFDBEAFE), const Color(0xFF2563EB)); // blue
      case 'Paid':
      case 'Accepted':
        return (const Color(0xFFD1FAE5), const Color(0xFF059669)); // emerald
      case 'Overdue':
      case 'Declined':
        return (const Color(0xFFFEE2E2), const Color(0xFFDC2626)); // red
      default:
        return (const Color(0xFFF1F5F9), const Color(0xFF64748B));
    }
  }
}

// ─── 7. PageHeader ───────────────────────────────────────────────────────────

class PageHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? leading;
  final List<Widget>? actions;

  const PageHeader({
    super.key,
    required this.title,
    this.leading,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: preferredSize.height +
              MediaQuery.of(context).padding.top,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.8),
            border: const Border(
              bottom: BorderSide(color: _slate200),
            ),
          ),
          child: Row(
            children: [
              if (leading != null)
                leading!
              else
                const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _slate900,
                  ),
                ),
              ),
              if (actions != null) ...actions!,
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── 8. DetailRow ────────────────────────────────────────────────────────────

class DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;

  const DetailRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: _slate400),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: _slate500,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 14,
                    color: _slate800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 9. AccentButton ─────────────────────────────────────────────────────────

class AccentButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  const AccentButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  @override
  State<AccentButton> createState() => _AccentButtonState();
}

class _AccentButtonState extends State<AccentButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).primaryColor;

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onPressed();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: accent.withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, color: Colors.white, size: 18),
                const SizedBox(width: 8),
              ],
              Text(
                widget.label,
                style: TextStyle(fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── 10. DangerButton ────────────────────────────────────────────────────────

class DangerButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  const DangerButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    const dangerColor = Color(0xFFDC2626);

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: dangerColor,
          side: const BorderSide(color: dangerColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: dangerColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
