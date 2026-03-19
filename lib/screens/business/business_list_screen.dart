import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';

import 'dart:convert';

import '../../providers/app_state.dart';
import '../../models/models.dart';
import '../../utils/helpers.dart';
import '../../widgets/shared_widgets.dart';
import 'business_detail_screen.dart';
import 'business_form_screen.dart';

class BusinessListScreen extends StatelessWidget {
  const BusinessListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final businesses = appState.businesses;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Business',
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0f172a),
          ),
        ),
        centerTitle: false,
        actions: [
          // Backup button
          IconButton(
            onPressed: () => _performBackup(context, appState),
            icon: const Icon(Icons.cloud_upload_outlined, size: 21,
                color: Color(0xFF64748b)),
            tooltip: 'Backup data',
          ),
          // Restore button
          IconButton(
            onPressed: () => _showRestoreDialog(context, appState),
            icon: const Icon(Icons.cloud_download_outlined, size: 21,
                color: Color(0xFF64748b)),
            tooltip: 'Restore data',
          ),
        ],
      ),
      body: businesses.isEmpty || (businesses.length == 1 && businesses.first.name.isEmpty)
          ? _buildEmptyState(context)
          : _buildList(context, businesses, appState),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: AccentButton(
            label: 'Add New Business',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const BusinessFormScreen(),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _performBackup(BuildContext context, AppState appState) async {
    try {
      final jsonStr = appState.exportBackupJson();
      final now = DateTime.now();
      final bizName = appState.activeBusiness.name.isNotEmpty
          ? appState.activeBusiness.name.replaceAll(RegExp(r'[^\w\s-]'), '').replaceAll(' ', '_')
          : 'OpenHood';
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(now);
      final fileName = 'Backup_${bizName}_$timestamp.json';

      final dir = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${dir.path}/openhood_backups');
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      final file = File('${backupDir.path}/$fileName');
      await file.writeAsString(jsonStr);

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Invoice App Backup - $timestamp',
      );

      await appState.setLastBackupTimestamp(now.toIso8601String());

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup saved: $fileName'),
            backgroundColor: const Color(0xFF059669),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup failed: $e'),
            backgroundColor: const Color(0xFFdc2626),
          ),
        );
      }
    }
  }

  Future<void> _showRestoreDialog(BuildContext context, AppState appState) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null) return;

    if (!context.mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Restore Backup?',
            style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600)),
        content: const Text(
          'This will replace all current data with the backup. This action cannot be undone.',
          style: TextStyle(fontFamily: 'Inter', fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Inter')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFdc2626)),
            child: const Text('Restore',
                style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;

    try {
      final jsonStr = await File(path).readAsString();
      final success = await appState.importBackupJson(jsonStr);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? 'Data restored successfully!' : 'Invalid backup file'),
            backgroundColor: success ? const Color(0xFF059669) : const Color(0xFFdc2626),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e'), backgroundColor: const Color(0xFFdc2626)),
        );
      }
    }
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFf1f5f9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.business_outlined,
                size: 40,
                color: Color(0xFF94a3b8),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No Businesses Yet',
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1e293b),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first business to start creating invoices and quotes.',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 14,
                color: const Color(0xFF64748b),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, List<BusinessProfile> businesses, AppState appState) {
    // Show last backup banner if available
    final lastBackup = appState.lastBackupTimestamp;
    String? backupLabel;
    if (lastBackup != null && lastBackup.isNotEmpty) {
      try {
        final dt = DateTime.parse(lastBackup);
        backupLabel = 'Last backup: ${DateFormat('MMM d, yyyy - h:mm a').format(dt)}';
      } catch (_) {
        backupLabel = 'Last backup: $lastBackup';
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        if (backupLabel != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFf0fdf4),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle, size: 14, color: Color(0xFF16a34a)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    backupLabel,
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 11,
                        fontWeight: FontWeight.w500, color: Color(0xFF16a34a)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        ...businesses.asMap().entries.map((entry) {
          final biz = entry.value;
          final isActive = biz.id == appState.activeBusinessId;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _BusinessCard(business: biz, isActive: isActive),
          );
        }),
      ],
    );
  }
}

class _BusinessCard extends StatelessWidget {
  final BusinessProfile business;
  final bool isActive;

  const _BusinessCard({required this.business, this.isActive = false});

  @override
  Widget build(BuildContext context) {
    final accentHex = business.accentColor.isNotEmpty
        ? business.accentColor
        : DEFAULT_ACCENT;
    final accentColor = _hexToColor(accentHex);
    final currencyInfo = CURRENCIES[business.currency];
    final currencyLabel = currencyInfo != null
        ? '${business.currency} (${currencyInfo.symbol})'
        : business.currency;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BusinessDetailScreen(businessId: business.id),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFe2e8f0)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Logo or initial avatar
            _buildAvatar(accentColor),
            const SizedBox(width: 14),
            // Name and currency
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    business.name.isNotEmpty ? business.name : 'Unnamed Business',
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1e293b),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        currencyLabel,
                        style: TextStyle(fontFamily: 'Inter',
                          fontSize: 13,
                          color: const Color(0xFF64748b),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Accent color dot
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (isActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Active',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 10,
                        fontWeight: FontWeight.w700, color: Color(0xFF059669))),
              )
            else
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF94a3b8),
                size: 22,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(Color accentColor) {
    if (business.logo.isNotEmpty) {
      try {
        final bytes = base64Decode(business.logo);
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            width: 44,
            height: 44,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _initialAvatar(accentColor),
          ),
        );
      } catch (_) {
        return _initialAvatar(accentColor);
      }
    }
    return _initialAvatar(accentColor);
  }

  Widget _initialAvatar(Color accentColor) {
    final initial = business.name.isNotEmpty
        ? business.name[0].toUpperCase()
        : 'B';
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: accentColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: accentColor,
        ),
      ),
    );
  }
}

Color _hexToColor(String hex) {
  final h = hex.replaceAll('#', '');
  if (h.length == 6) {
    return Color(int.parse('FF$h', radix: 16));
  }
  return const Color(0xFF6366f1);
}
