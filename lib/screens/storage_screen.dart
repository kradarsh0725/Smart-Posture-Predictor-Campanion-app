/// Storage Screen
/// Shows cap flash memory usage (queried via SPACE command) and lists
/// all downloaded CSV files stored on the phone with share/delete/multi-select options.
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/app_provider.dart';
import '../services/ble_service.dart';
import '../theme/app_theme.dart';

/// Cap storage and local CSV files management screen.
class StorageScreen extends StatefulWidget {
  const StorageScreen({super.key});

  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  bool _loadingSpace = false;

  bool _selectionMode = false;
  final Set<String> _selectedPaths = {};


  void _enterSelectionMode(String firstPath) {
    setState(() {
      _selectionMode = true;
      _selectedPaths.add(firstPath);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectionMode = false;
      _selectedPaths.clear();
    });
  }

  void _toggleSelection(String path) {
    setState(() {
      if (_selectedPaths.contains(path)) {
        _selectedPaths.remove(path);
        if (_selectedPaths.isEmpty) _selectionMode = false;
      } else {
        _selectedPaths.add(path);
      }
    });
  }

  void _selectAll(List<FileSystemEntity> files) {
    setState(() {
      _selectedPaths
        ..clear()
        ..addAll(files.map((f) => f.path));
    });
  }

  void _deselectAll() => setState(() => _selectedPaths.clear());


  Future<void> _refreshStorage() async {
    final ble = context.read<BleService>();
    if (ble.state != BleConnectionState.ready) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cap not ready. Connect first.'),
          backgroundColor: AppColors.accentAmber,
        ),
      );
      return;
    }
    setState(() => _loadingSpace = true);
    await context.read<AppProvider>().refreshStorage();
    setState(() => _loadingSpace = false);

    final provider = context.read<AppProvider>();
    if (provider.storageRaw == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✗ Cap is not connected — no response from cap'),
          backgroundColor: AppColors.accentRed,
        ),
      );
    }
  }


  Future<void> _shareFile(String path) async {
    await Share.shareXFiles([XFile(path)], text: 'PostureCap export');
  }

  Future<void> _deleteSingleFile(File file) async {
    final confirm = await _showDeleteDialog(
      title: 'Delete file?',
      message: 'Delete ${file.uri.pathSegments.last}?',
    );
    if (confirm == true) {
      await file.delete();
      await context.read<AppProvider>().refreshCsvFiles();
    }
  }


  Future<void> _deleteSelected() async {
    if (_selectedPaths.isEmpty) return;
    final count = _selectedPaths.length;
    final confirm = await _showDeleteDialog(
      title: 'Delete $count file${count > 1 ? 's' : ''}?',
      message: count == 1
          ? 'Delete the selected file?'
          : 'Delete all $count selected files? This cannot be undone.',
    );
    if (confirm != true) return;

    for (final path in List.of(_selectedPaths)) {
      try { await File(path).delete(); } catch (_) {}
    }
    _exitSelectionMode();
    await context.read<AppProvider>().refreshCsvFiles();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$count file${count > 1 ? 's' : ''} deleted'),
          backgroundColor: AppColors.accentRed,
        ),
      );
    }
  }

  Future<void> _deleteAllFiles(List<FileSystemEntity> files) async {
    if (files.isEmpty) return;
    final confirm = await _showDeleteDialog(
      title: 'Delete all ${files.length} files?',
      message:
          'This will permanently remove all exported CSV files from your phone.',
    );
    if (confirm != true) return;

    for (final f in files) {
      try { await File(f.path).delete(); } catch (_) {}
    }
    _exitSelectionMode();
    await context.read<AppProvider>().refreshCsvFiles();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('${files.length} file${files.length > 1 ? 's' : ''} deleted'),
          backgroundColor: AppColors.accentRed,
        ),
      );
    }
  }

  Future<bool?> _showDeleteDialog({
    required String title,
    required String message,
  }) =>
      showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentRed),
              child: const Text('Delete'),
            ),
          ],
        ),
      );


  @override
  Widget build(BuildContext context) {
    final isDark    = Theme.of(context).brightness == Brightness.dark;
    final provider  = context.watch<AppProvider>();
    final files     = provider.csvFiles;

    final usedKb  = provider.storageUsedKb;
    final totalKb = provider.storageTotalKb;
    final freeKb  = provider.storageFreeKb;
    final ratio   = totalKb > 0 ? (usedKb / totalKb).clamp(0.0, 1.0) : 0.0;

    Color barColor;
    if (ratio < 0.5)      barColor = AppColors.accentGreen;
    else if (ratio < 0.8) barColor = AppColors.accentAmber;
    else                  barColor = AppColors.accentRed;

    final allSelected =
        files.isNotEmpty && _selectedPaths.length == files.length;

    return PopScope(
      canPop: !_selectionMode,
      onPopInvoked: (didPop) {
        if (!didPop) _exitSelectionMode();
      },
      child: Scaffold(
        backgroundColor:
            isDark ? AppColors.darkBackground : AppColors.lightBackground,
        appBar: _selectionMode
            ? _buildSelectionAppBar(files, allSelected)
            : _buildNormalAppBar(files),
        body: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(
                  20, 20, 20, _selectionMode ? 96 : 20),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildStorageCard(
                  isDark: isDark,
                  ratio: ratio,
                  barColor: barColor,
                  usedKb: usedKb,
                  totalKb: totalKb,
                  freeKb: freeKb,
                  hasData: provider.storageRaw != null,
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Text(
                      'EXPORTED FILES (${files.length})',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: AppColors.primaryViolet,
                      ),
                    ),
                    const Spacer(),
                    if (!_selectionMode && files.isNotEmpty)
                      TextButton.icon(
                        onPressed: () =>
                            _enterSelectionMode(files.first.path),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryPurple,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.checklist_rounded,
                            size: 14),
                        label: const Text('Select',
                            style: TextStyle(fontSize: 12)),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                if (files.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Text(
                        'No CSV files yet.\nExport data from the Log screen.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? AppColors.textMuted
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    ),
                  )
                else
                  ...files.asMap().entries.map((entry) {
                    final file = File(entry.value.path);
                    final path = file.path;
                    return _CsvFileRow(
                      file: file,
                      isDark: isDark,
                      index: entry.key,
                      selectionMode: _selectionMode,
                      isSelected: _selectedPaths.contains(path),
                      onTap: _selectionMode
                          ? () => _toggleSelection(path)
                          : null,
                      onLongPress: _selectionMode
                          ? null
                          : () => _enterSelectionMode(path),
                      onShare: () => _shareFile(path),
                      onDelete: () => _deleteSingleFile(file),
                    );
                  }),
              ],
            ),

            if (_selectionMode)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildSelectionBar(isDark),
              ),
          ],
        ),
      ),
    );
  }


  AppBar _buildNormalAppBar(List<FileSystemEntity> files) {
    return AppBar(
      title: const Text('Cap Storage'),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        if (files.isNotEmpty)
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (v) {
              if (v == 'delete_all') _deleteAllFiles(files);
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'delete_all',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_rounded,
                        color: AppColors.accentRed, size: 18),
                    SizedBox(width: 8),
                    Text('Delete all files',
                        style: TextStyle(color: AppColors.accentRed)),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }


  AppBar _buildSelectionAppBar(
      List<FileSystemEntity> files, bool allSelected) {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close_rounded),
        onPressed: _exitSelectionMode,
        tooltip: 'Cancel',
      ),
      title: Text(
        _selectedPaths.isEmpty
            ? 'Select files'
            : '${_selectedPaths.length} selected',
      ),
      actions: [
        TextButton(
          onPressed:
              allSelected ? _deselectAll : () => _selectAll(files),
          child: Text(
            allSelected ? 'Deselect all' : 'Select all',
            style: const TextStyle(
              color: AppColors.primaryPurple,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }


  Widget _buildSelectionBar(bool isDark) {
    final count = _selectedPaths.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            width: 0.5,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: count == 0 ? null : _deleteSelected,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  count == 0 ? Colors.grey : AppColors.accentRed,
              disabledBackgroundColor: Colors.grey.withOpacity(0.3),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.delete_rounded, size: 18),
            label: Text(
              count == 0
                  ? 'Select files to delete'
                  : 'Delete $count file${count > 1 ? 's' : ''}',
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }


  Widget _buildStorageCard({
    required bool isDark,
    required double ratio,
    required Color barColor,
    required int usedKb,
    required int totalKb,
    required int freeKb,
    required bool hasData,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Cap Flash Memory',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.textPrimaryLight,
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _loadingSpace ? null : _refreshStorage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: _loadingSpace
                    ? const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, size: 14),
                label: const Text('Update',
                    style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 12,
              backgroundColor:
                  isDark ? AppColors.darkBorder : AppColors.lightBorder,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 10),
          if (!hasData)
            Text(
              'Tap Update to query cap storage',
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? AppColors.textMuted
                    : AppColors.textSecondaryLight,
              ),
            )
          else ...[
            Row(
              children: [
                Text(
                  'Used: ${_fmtKb(usedKb)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: barColor,
                  ),
                ),
                Text(
                  ' / ${_fmtKb(totalKb)} total',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? AppColors.textSecondary
                        : AppColors.textSecondaryLight,
                  ),
                ),
                const Spacer(),
                Text(
                  '${(ratio * 100).toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.textMuted
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              'Free: ${_fmtKb(freeKb)}',
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? AppColors.textMuted
                    : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  String _fmtKb(int kb) {
    if (kb < 1024) return '$kb KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}

// CSV File Row Widget

class _CsvFileRow extends StatelessWidget {
  final File file;
  final bool isDark;
  final int index;
  final bool selectionMode;
  final bool isSelected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  const _CsvFileRow({
    required this.file,
    required this.isDark,
    required this.index,
    required this.selectionMode,
    required this.isSelected,
    required this.onShare,
    required this.onDelete,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final name    = file.uri.pathSegments.last;
    final stat    = file.statSync();
    final size    = '${(stat.size / 1024).toStringAsFixed(1)} KB';
    final dateStr = DateFormat('dd MMM yyyy').format(stat.modified);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.primaryPurple.withOpacity(0.12)
            : (isDark ? AppColors.darkCard : AppColors.lightCard),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? AppColors.primaryPurple.withOpacity(0.5)
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          width: isSelected ? 1.5 : 0.5,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Leading: animated checkbox OR file icon
              if (selectionMode)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryPurple
                          : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryPurple
                            : (isDark
                                ? AppColors.textMuted
                                : AppColors.textSecondaryLight),
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 14)
                        : null,
                  ),
                )
              else
                Container(
                  width: 36,
                  height: 36,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: AppColors.accentGreen.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(Icons.table_chart_outlined,
                      color: AppColors.accentGreen, size: 18),
                ),

              // File info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.textPrimary
                            : AppColors.textPrimaryLight,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '$size · $dateStr',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? AppColors.textSecondary
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),

              // Trailing: share + delete (only in normal mode)
              if (!selectionMode)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: onShare,
                      icon: const Icon(Icons.ios_share_rounded,
                          size: 18),
                      color: AppColors.accentCyan,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                          minWidth: 32, minHeight: 32),
                    ),
                    IconButton(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 18),
                      color: AppColors.accentRed,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                          minWidth: 32, minHeight: 32),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: (index * 60).ms).slideX(begin: 0.1);
  }
}
