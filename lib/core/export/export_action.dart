import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../services/report_downloader.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'export_models.dart';
import 'pdf_exporter.dart';
import 'xlsx_exporter.dart';

/// Muestra un panel unificado con Imprimir / Exportar PDF / Exportar Excel (.xlsx).
/// [buildDocument] debe devolver el documento completo listo para exportar.
Future<void> showExportDialog({
  required BuildContext context,
  required Future<ExportDocument> Function(ExportAction action) buildDocument,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) => _ExportSheet(
      parentContext: context,
      buildDocument: buildDocument,
    ),
  );
}

/// Botón reutilizable de cabecera "Imprimir / Exportar".
class ExportMenuButton extends StatelessWidget {
  const ExportMenuButton({
    super.key,
    required this.onPressed,
    this.compact = false,
    this.label = 'Imprimir / Exportar',
  });

  final VoidCallback? onPressed;
  final bool compact;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return IconButton(
        tooltip: label,
        onPressed: onPressed,
        icon: const Icon(Icons.print_outlined, size: 20),
        style: IconButton.styleFrom(
          foregroundColor: AppTheme.petroleum,
          side: const BorderSide(color: AppTheme.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.print_outlined, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.petroleum,
        side: const BorderSide(color: AppTheme.border),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
    );
  }
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({
    required this.parentContext,
    required this.buildDocument,
  });
  final BuildContext parentContext;
  final Future<ExportDocument> Function(ExportAction action) buildDocument;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  ExportAction? _busy;

  Future<void> _run(ExportAction action) async {
    if (_busy != null) return;
    setState(() => _busy = action);
    try {
      final doc = await widget.buildDocument(action);
      final safeBase = _safeFileName(doc.fileBaseName);
      switch (action) {
        case ExportAction.print:
          await Printing.layoutPdf(
            name: '$safeBase.pdf',
            onLayout: (_) async => PdfExporter.build(doc),
          );
          if (!mounted) return;
          Navigator.of(context).maybePop();
          break;
        case ExportAction.pdf:
          final bytes = await PdfExporter.build(doc);
          final result = await saveReportBytes(
            bytes,
            '$safeBase.pdf',
            mimeType: 'application/pdf',
          );
          if (!mounted) return;
          Navigator.of(context).maybePop();
          _notify('PDF generado: $result');
          break;
        case ExportAction.xlsx:
          final Uint8List bytes = XlsxExporter.build(doc);
          final result = await saveReportBytes(
            bytes,
            '$safeBase.xlsx',
            mimeType:
                'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          );
          if (!mounted) return;
          Navigator.of(context).maybePop();
          _notify('Excel generado: $result');
          break;
      }
    } catch (e) {
      if (!mounted) return;
      _notify('No se pudo completar la exportación: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  void _notify(String message, {bool error = false}) {
    showAppSnackBar(widget.parentContext, message, error: error);
  }

  String _safeFileName(String name) {
    final cleaned = name
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), '_');
    return cleaned.isEmpty ? 'documento_macsa' : cleaned;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewPadding.bottom;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 16 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Row(
              children: [
                Icon(Icons.print_outlined, color: AppTheme.petroleum),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Imprimir / Exportar',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.petroleum,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Elige cómo deseas generar el documento. Incluye los datos visibles del módulo con formato corporativo Grupo Macsa.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.inkMuted, height: 1.35),
            ),
            const SizedBox(height: 16),
            _OptionTile(
              icon: Icons.print_rounded,
              color: AppTheme.petroleum,
              title: 'Imprimir',
              subtitle: 'Abre la vista previa e imprime directamente.',
              loading: _busy == ExportAction.print,
              disabled: _busy != null && _busy != ExportAction.print,
              onTap: () => _run(ExportAction.print),
            ),
            const SizedBox(height: 10),
            _OptionTile(
              icon: Icons.picture_as_pdf_outlined,
              color: const Color(0xFFB91C1C),
              title: 'Exportar PDF',
              subtitle: 'Genera un PDF descargable y compartible.',
              loading: _busy == ExportAction.pdf,
              disabled: _busy != null && _busy != ExportAction.pdf,
              onTap: () => _run(ExportAction.pdf),
            ),
            const SizedBox(height: 10),
            _OptionTile(
              icon: Icons.table_view_outlined,
              color: const Color(0xFF166534),
              title: 'Exportar Excel (.xlsx)',
              subtitle: 'Genera un archivo Excel con datos y columnas completas.',
              loading: _busy == ExportAction.xlsx,
              disabled: _busy != null && _busy != ExportAction.xlsx,
              onTap: () => _run(ExportAction.xlsx),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.loading = false,
    this.disabled = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool loading;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = disabled ? AppTheme.inkMuted : color;
    return InkWell(
      onTap: (loading || disabled) ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: disabled ? const Color(0xFFF8FAFC) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: effectiveColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: loading
                  ? Padding(
                      padding: const EdgeInsets.all(12),
                      child: CircularProgressIndicator(strokeWidth: 2, color: effectiveColor),
                    )
                  : Icon(icon, color: effectiveColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: disabled ? AppTheme.inkMuted : AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted, height: 1.3),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: disabled ? AppTheme.border : AppTheme.inkMuted),
          ],
        ),
      ),
    );
  }
}
