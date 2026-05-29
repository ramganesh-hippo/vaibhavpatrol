import 'dart:js_interop';
import 'dart:ui' as ui;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:web/web.dart' as web;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../modules/owner/controllers/qr_controller.dart';
import '../../data/models/app_models.dart';
import '../../widgets/app_snackbar.dart';

class WebQRView extends StatelessWidget {
  const WebQRView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<QRController>();
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('QR Code Management',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary)),
              const SizedBox(width: 12),
              Obx(() => Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${ctrl.totalLocations} locations · ${ctrl.totalQRCount} gates',
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w600),
                    ),
                  )),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showAddLocationDialog(context, ctrl),
                icon: const Icon(Icons.add_location_alt_rounded, size: 18),
                label: const Text('Add Location'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Obx(() {
              if (ctrl.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              if (ctrl.locations.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_off_outlined,
                          size: 56,
                          color: AppTheme.textSecondary
                              .withValues(alpha: 0.4)),
                      const SizedBox(height: 12),
                      const Text('No locations yet',
                          style: TextStyle(
                              fontSize: 15,
                              color: AppTheme.textSecondary)),
                      const SizedBox(height: 8),
                      const Text(
                          'Add a location to start managing QR codes',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary)),
                    ],
                  ),
                );
              }
              return ListView.builder(
                itemCount: ctrl.locations.length,
                itemBuilder: (_, i) => _LocationSection(
                  key: ValueKey(ctrl.locations[i].id),
                  location: ctrl.locations[i],
                  ctrl: ctrl,
                  colorIndex: i,
                  parentContext: context,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  void _showAddLocationDialog(BuildContext context, QRController ctrl) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddLocationDialog(ctrl: ctrl),
    );
  }
}

// ─── Add Location Dialog ──────────────────────────────────────────────────────

class _AddLocationDialog extends StatefulWidget {
  final QRController ctrl;
  const _AddLocationDialog({required this.ctrl});

  @override
  State<_AddLocationDialog> createState() => _AddLocationDialogState();
}

class _AddLocationDialogState extends State<_AddLocationDialog> {
  late final TextEditingController _name;
  late final TextEditingController _desc;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _desc = TextEditingController();
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(children: [
        Icon(Icons.add_location_rounded, color: AppTheme.primary),
        SizedBox(width: 10),
        Text('Add Location',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ]),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Location Name *',
                hintText: 'e.g. Block A, Parking Zone',
                prefixIcon: const Icon(Icons.location_on_rounded),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _desc,
              decoration: InputDecoration(
                labelText: 'Description (optional)',
                prefixIcon: const Icon(Icons.description_outlined),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isEmpty) {
              AppSnackbar.warning('Required', 'Enter location name');
              return;
            }
            Navigator.of(context).pop();
            widget.ctrl.addLocation(name, _desc.text.trim());
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Add', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

// ─── Location Section ─────────────────────────────────────────────────────────

class _LocationSection extends StatefulWidget {
  final LocationModel location;
  final QRController ctrl;
  final int colorIndex;
  final BuildContext parentContext;

  const _LocationSection({
    required super.key,
    required this.location,
    required this.ctrl,
    required this.colorIndex,
    required this.parentContext,
  });

  @override
  State<_LocationSection> createState() => _LocationSectionState();
}

class _LocationSectionState extends State<_LocationSection> {
  // Stable keys keyed by QR id — persisted across rebuilds
  final Map<String, GlobalKey<_QRTileState>> _tileKeys = {};
  bool _downloadingAll = false;

  GlobalKey<_QRTileState> _keyFor(String qrId) =>
      _tileKeys.putIfAbsent(qrId, () => GlobalKey<_QRTileState>());

  /// Captures every QR tile as a PNG, then builds a multi-page PDF
  /// (one QR per page) and triggers a browser download.
  Future<void> _downloadAll() async {
    final qrs = widget.ctrl.getQRsForLocation(widget.location.id);
    if (qrs.isEmpty) return;

    setState(() => _downloadingAll = true);
    AppSnackbar.info(
        'Preparing PDF', 'Generating ${qrs.length}-page PDF…');

    try {
      final pdf = pw.Document();

      for (int i = 0; i < qrs.length; i++) {
        final qr = qrs[i];
        final key = _tileKeys[qr.id];

        // Capture the RepaintBoundary inside the tile (not the tile root)
        final boundary = key?.currentState?.getRenderBoundary();
        if (boundary == null) continue;

        final image = await boundary.toImage(pixelRatio: 5.0);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData == null) continue;
        final pngBytes = byteData.buffer.asUint8List();

        final pdfImage = pw.MemoryImage(pngBytes);
        final qrColor =
            PdfColor.fromInt(widget.ctrl.getQRColor(i).toARGB32());

        pdf.addPage(pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (pw.Context ctx) {
            return pw.Center(
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  // Location title
                  pw.Text(
                    'Vaibhav Patrol — ${qr.locationName}',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: qrColor,
                    ),
                  ),
                  pw.SizedBox(height: 24),
                  // QR image box
                  pw.Container(
                    padding: const pw.EdgeInsets.all(20),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                          color: PdfColors.grey300, width: 1),
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(12)),
                    ),
                    child: pw.Image(pdfImage, width: 340, height: 340),
                  ),
                  pw.SizedBox(height: 20),
                  // Gate name
                  pw.Text(
                    qr.position,
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: qrColor,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  // Checkpoint number
                  pw.Text(
                    'Checkpoint #${i + 1}',
                    style: const pw.TextStyle(
                      fontSize: 13,
                      color: PdfColors.grey600,
                    ),
                  ),
                  pw.SizedBox(height: 16),
                  // Page number
                  pw.Text(
                    '${i + 1} / ${qrs.length}',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey400,
                    ),
                  ),
                ],
              ),
            );
          },
        ));
      }

      final pdfBytes = await pdf.save();

      // Trigger browser download via blob
      final fileName =
          'VaibhavPatrol_${widget.location.name}_QRCodes'
              .replaceAll(RegExp(r'[^\w\-]'), '_');
      final blob = web.Blob(
        [pdfBytes.toJS as JSAny].toJS,
        web.BlobPropertyBag(type: 'application/pdf'),
      );
      final url = web.URL.createObjectURL(blob);
      final anchor =
          web.document.createElement('a') as web.HTMLAnchorElement;
      anchor.href = url;
      anchor.download = '$fileName.pdf';
      web.document.body!.appendChild(anchor);
      anchor.click();
      web.document.body!.removeChild(anchor);
      web.URL.revokeObjectURL(url);

      AppSnackbar.success('PDF Downloaded ✅',
          '${qrs.length}-page PDF for ${widget.location.name} saved');
    } catch (e) {
      AppSnackbar.error('Error', 'PDF generation failed: $e');
    } finally {
      setState(() => _downloadingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.ctrl.getLocationColor(widget.colorIndex);
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          // ── Header ──
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.05),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(
                  bottom:
                      BorderSide(color: color.withValues(alpha: 0.15))),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.location_on_rounded,
                      color: color, size: 18),
                ),
                const SizedBox(width: 10),
                // Name — takes all remaining space before the action buttons
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.location.name,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: color),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      if (widget.location.description != null &&
                          widget.location.description!.isNotEmpty)
                        Text(widget.location.description!,
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Gate count badge
                Obx(() {
                  final count =
                      widget.ctrl.getQRsForLocation(widget.location.id).length;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20)),
                    child: Text('$count gate${count == 1 ? '' : 's'}',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: color)),
                  );
                }),
                const SizedBox(width: 8),
                // Download All button
                Obx(() {
                  final count =
                      widget.ctrl.getQRsForLocation(widget.location.id).length;
                  if (count == 0) return const SizedBox.shrink();
                  return Tooltip(
                    message: 'Download All QR Codes',
                    child: InkWell(
                      onTap: _downloadingAll ? null : _downloadAll,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: AppTheme.success
                                  .withValues(alpha: 0.3)),
                        ),
                        child: _downloadingAll
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.success))
                            : const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.download_for_offline_rounded,
                                      color: AppTheme.success, size: 15),
                                  SizedBox(width: 5),
                                  Text('All QRs',
                                      style: TextStyle(
                                          color: AppTheme.success,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700)),
                                ],
                              ),
                      ),
                    ),
                  );
                }),
                const SizedBox(width: 8),
                // Add Gates button
                ElevatedButton.icon(
                  onPressed: () => _showAddGatesDialog(
                      widget.parentContext,
                      widget.location,
                      widget.ctrl,
                      color),
                  icon: const Icon(Icons.qr_code_2_rounded, size: 14),
                  label: const Text('Add Gates',
                      style: TextStyle(fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 7),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded,
                      color: AppTheme.error.withValues(alpha: 0.7),
                      size: 18),
                  onPressed: () =>
                      widget.ctrl.deleteLocation(widget.location),
                  tooltip: 'Delete Location',
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
          // ── QR grid ──
          Obx(() {
            final qrs =
                widget.ctrl.getQRsForLocation(widget.location.id);
            if (qrs.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No gates added. Click "Add Gates" to generate QR codes.',
                    style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary
                            .withValues(alpha: 0.8)),
                  ),
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: qrs
                    .asMap()
                    .entries
                    .map((e) => _QRTile(
                          key: _keyFor(e.value.id),
                          qr: e.value,
                          index: e.key,
                          ctrl: widget.ctrl,
                          color: widget.ctrl.getQRColor(e.key),
                          parentContext: widget.parentContext,
                        ))
                    .toList(),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _showAddGatesDialog(BuildContext context, LocationModel loc,
      QRController ctrl, Color color) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _AddGatesDialog(ctrl: ctrl, location: loc, color: color),
    );
  }
}

// ─── Add Gates Dialog ─────────────────────────────────────────────────────────

class _AddGatesDialog extends StatefulWidget {
  final QRController ctrl;
  final LocationModel location;
  final Color color;
  const _AddGatesDialog(
      {required this.ctrl, required this.location, required this.color});

  @override
  State<_AddGatesDialog> createState() => _AddGatesDialogState();
}

class _AddGatesDialogState extends State<_AddGatesDialog> {
  final RxList<TextEditingController> _names =
      <TextEditingController>[].obs;
  final RxList<TextEditingController> _descs =
      <TextEditingController>[].obs;

  @override
  void initState() {
    super.initState();
    _addEntry();
  }

  @override
  void dispose() {
    for (final c in _names) {
      c.dispose();
    }
    for (final c in _descs) {
      c.dispose();
    }
    super.dispose();
  }

  void _addEntry() {
    _names.add(TextEditingController());
    _descs.add(TextEditingController());
  }

  void _removeEntry(int i) {
    _names[i].dispose();
    _descs[i].dispose();
    _names.removeAt(i);
    _descs.removeAt(i);
  }

  @override
  Widget build(BuildContext context) {
    final existing =
        widget.ctrl.getQRsForLocation(widget.location.id).length;

    return AlertDialog(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(children: [
        const Icon(Icons.qr_code_rounded, color: AppTheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add Gates',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
              Text('Location: ${widget.location.name}',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary)),
            ],
          ),
        ),
      ]),
      content: SizedBox(
        width: 480,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.55,
          ),
          child: SingleChildScrollView(
            child: Obx(() => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(children: [
                        const Icon(Icons.info_rounded,
                            color: AppTheme.primary, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${_names.length} QR(s) will be generated'
                            '${existing > 0 ? ' · $existing existing' : ''}',
                            style: const TextStyle(
                                color: AppTheme.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    for (int i = 0; i < _names.length; i++)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          border:
                              Border.all(color: AppTheme.divider),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: const BoxDecoration(
                                    color: AppTheme.primary,
                                    shape: BoxShape.circle),
                                child: Center(
                                  child: Text('${i + 1}',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight:
                                              FontWeight.w800)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text('Checkpoint',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12)),
                              const Spacer(),
                              if (_names.length > 1)
                                GestureDetector(
                                  onTap: () => _removeEntry(i),
                                  child: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: AppTheme.error),
                                ),
                            ]),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _names[i],
                              textCapitalization:
                                  TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: 'Gate Name *',
                                hintText: 'e.g. Main Door, Back Gate',
                                isDense: true,
                                border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(8)),
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _descs[i],
                              decoration: InputDecoration(
                                labelText: 'Description (optional)',
                                isDense: true,
                                border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(8)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    GestureDetector(
                      onTap: _addEntry,
                      child: Container(
                        width: double.infinity,
                        padding:
                            const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppTheme.primary),
                          borderRadius: BorderRadius.circular(10),
                          color: AppTheme.primary
                              .withValues(alpha: 0.05),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_rounded,
                                color: AppTheme.primary, size: 18),
                            SizedBox(width: 6),
                            Text('Add Another Gate',
                                style: TextStyle(
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ],
                )),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            final hasEmpty =
                _names.any((c) => c.text.trim().isEmpty);
            if (hasEmpty) {
              AppSnackbar.warning(
                  'Required', 'Enter a name for every gate');
              return;
            }
            final names =
                _names.map((c) => c.text.trim()).toList();
            final descs =
                _descs.map((c) => c.text.trim()).toList();
            Navigator.of(context).pop();
            widget.ctrl
                .generateQRsForLocation(widget.location, names, descs);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Generate QR Codes',
              style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

// ─── Edit Checkpoint Dialog ───────────────────────────────────────────────────

class _EditCheckpointDialog extends StatefulWidget {
  final QRController ctrl;
  final QRCodeModel qr;
  const _EditCheckpointDialog({required this.ctrl, required this.qr});

  @override
  State<_EditCheckpointDialog> createState() =>
      _EditCheckpointDialogState();
}

class _EditCheckpointDialogState extends State<_EditCheckpointDialog> {
  late final TextEditingController _name;
  late final TextEditingController _desc;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.qr.position);
    _desc = TextEditingController(text: widget.qr.description ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Edit Checkpoint',
          style: TextStyle(fontWeight: FontWeight.w800)),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Name *',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _desc,
              decoration: InputDecoration(
                labelText: 'Description (optional)',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isEmpty) {
              AppSnackbar.warning('Required', 'Enter checkpoint name');
              return;
            }
            Navigator.of(context).pop();
            widget.ctrl
                .updateQRName(widget.qr, name, _desc.text.trim());
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Save', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

// ─── QR Code Tile ─────────────────────────────────────────────────────────────

class _QRTile extends StatefulWidget {
  final QRCodeModel qr;
  final int index;
  final QRController ctrl;
  final Color color;
  final BuildContext parentContext;

  const _QRTile({
    required super.key,
    required this.qr,
    required this.index,
    required this.ctrl,
    required this.color,
    required this.parentContext,
  });

  @override
  State<_QRTile> createState() => _QRTileState();
}

class _QRTileState extends State<_QRTile> {
  final GlobalKey _qrKey = GlobalKey();

  /// Exposes the RepaintBoundary's render object so the parent location
  /// section can capture this tile's QR image for PDF generation.
  RenderRepaintBoundary? getRenderBoundary() =>
      _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

  /// Public so _LocationSectionState can call it for single download
  Future<void> downloadQR() => _downloadQR();

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    final qr = widget.qr;

    return Container(
      width: 188,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: 0.07),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Header row ──
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 4, 4),
            child: Row(children: [
              Container(
                width: 26,
                height: 26,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle),
                child: Center(
                  child: Text('${widget.index + 1}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 11)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(qr.position,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: color),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    if (qr.description != null &&
                        qr.description!.isNotEmpty)
                      Text(qr.description!,
                          style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              // ── Popup menu ──
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded, color: color, size: 18),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                onSelected: (val) {
                  if (val == 'edit') {
                    showDialog(
                      context: widget.parentContext,
                      builder: (_) => _EditCheckpointDialog(
                          ctrl: widget.ctrl, qr: qr),
                    );
                  } else if (val == 'download') {
                    _downloadQR();
                  } else if (val == 'regenerate') {
                    widget.ctrl.regenerateQRCode(qr);
                  } else if (val == 'delete') {
                    widget.ctrl.deleteQRCode(qr);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                      value: 'edit',
                      child: Row(children: [
                        Icon(Icons.edit_rounded,
                            size: 16, color: AppTheme.primary),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ])),
                  PopupMenuItem(
                      value: 'download',
                      child: Row(children: [
                        Icon(Icons.download_rounded,
                            size: 16, color: AppTheme.success),
                        SizedBox(width: 8),
                        Text('Download QR'),
                      ])),
                  PopupMenuItem(
                      value: 'regenerate',
                      child: Row(children: [
                        Icon(Icons.refresh_rounded,
                            size: 16, color: AppTheme.warning),
                        SizedBox(width: 8),
                        Text('Regenerate'),
                      ])),
                  PopupMenuItem(
                      value: 'delete',
                      child: Row(children: [
                        Icon(Icons.delete_outline_rounded,
                            size: 16, color: AppTheme.error),
                        SizedBox(width: 8),
                        Text('Delete',
                            style: TextStyle(color: AppTheme.error)),
                      ])),
                ],
              ),
            ]),
          ),

          // ── QR image (wrapped in RepaintBoundary for download) ──
          RepaintBoundary(
            key: _qrKey,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              child: Column(children: [
                Text('Vaibhav Patrol — ${qr.locationName}',
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 9),
                    textAlign: TextAlign.center),
                const SizedBox(height: 4),
                QrImageView(
                  data: qr.qrData,
                  version: QrVersions.auto,
                  size: 130,
                  eyeStyle: QrEyeStyle(
                      eyeShape: QrEyeShape.square, color: color),
                  dataModuleStyle: QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: color),
                ),
                const SizedBox(height: 4),
                Text(qr.position,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 10),
                    textAlign: TextAlign.center),
                Text('Checkpoint #${widget.index + 1}',
                    style: const TextStyle(
                        fontSize: 9, color: AppTheme.textSecondary)),
              ]),
            ),
          ),

          // ── Download button ──
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
            child: GestureDetector(
              onTap: _downloadQR,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.download_rounded, color: color, size: 14),
                    const SizedBox(width: 5),
                    Text('Download QR',
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w600,
                            fontSize: 11)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadQR() async {
    try {
      AppSnackbar.info(
          'Downloading', 'Preparing ${widget.qr.position} QR…');
      final boundary = _qrKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        AppSnackbar.error('Error', 'Could not capture QR image');
        return;
      }
      final image = await boundary.toImage(pixelRatio: 4.0);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();

      final fileName =
          'VaibhavPatrol_${widget.qr.locationName}_${widget.qr.position}'
              .replaceAll(RegExp(r'[^\w\-]'), '_');
      final blob = web.Blob(
        [bytes.toJS as JSAny].toJS,
        web.BlobPropertyBag(type: 'image/png'),
      );
      final url = web.URL.createObjectURL(blob);
      final anchor =
          web.document.createElement('a') as web.HTMLAnchorElement;
      anchor.href = url;
      anchor.download = '$fileName.png';
      web.document.body!.appendChild(anchor);
      anchor.click();
      web.document.body!.removeChild(anchor);
      web.URL.revokeObjectURL(url);

      AppSnackbar.success('Downloaded ✅',
          '${widget.qr.position} QR saved to your downloads');
    } catch (e) {
      AppSnackbar.error('Error', 'Download failed: $e');
    }
  }
}
