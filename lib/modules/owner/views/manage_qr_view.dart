import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:gallery_saver_plus/gallery_saver.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../controllers/qr_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/app_models.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/app_snackbar.dart';

class ManageQRView extends GetView<QRController> {
  const ManageQRView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GradientAppBar(
        title: 'QR Code Manager',
        actions: [
          IconButton(
            onPressed: () => _showAddLocationDialog(context),
            icon: const Icon(Icons.add_rounded, color: Colors.white),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(
          children: [
            _buildHeader(),
            Expanded(
              child: controller.locations.isEmpty
                  ? EmptyState(
                      icon: Icons.location_on_rounded,
                      title: 'No Locations Yet',
                      subtitle:
                          'Add a location first, then generate QR codes for it',
                      actionLabel: 'Add Location',
                      onAction: () => _showAddLocationDialog(context),
                    )
                  : _buildList(context),
            ),
          ],
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddLocationDialog(context),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add_location_rounded, color: Colors.white),
        label: const Text('Add Location',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
          child:
              const Icon(Icons.qr_code_rounded, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Text(
              //   '${controller.totalLocations} Location(s) · ${controller.totalQRCount} QR Code(s)',
              //   style: const TextStyle(
              //       color: Colors.white,
              //       fontWeight: FontWeight.w800,
              //       fontSize: 15),
              // ),
              Text(
                'Each location has multiple QR checkpoints',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildList(BuildContext context) {
    return Obx(() => ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
          itemCount: controller.locations.length,
          itemBuilder: (_, i) {
            return _LocationSection(
              key: ValueKey(controller.locations[i].id),
              location: controller.locations[i],
              index: i,
              controller: controller,
              onAddQR: () => _showAddQRDialog(context, controller.locations[i]),
            )
                .animate()
                .slideY(begin: 0.1)
                .fadeIn(delay: Duration(milliseconds: i * 80));
          },
        ));
  }

  // ✅ Add Location dialog — all controllers in _AddLocationDialogState
  void _showAddLocationDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddLocationDialog(controller: controller),
    );
  }

  // ✅ Add QR dialog — all controllers in _AddQRDialogState
  void _showAddQRDialog(BuildContext context, LocationModel location) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddQRDialog(controller: controller, location: location),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Add Location Dialog — StatefulWidget so controllers live in State
// ═══════════════════════════════════════════════════════════════════════
class _AddLocationDialog extends StatefulWidget {
  final QRController controller;
  const _AddLocationDialog({required this.controller});

  @override
  State<_AddLocationDialog> createState() => _AddLocationDialogState();
}

class _AddLocationDialogState extends State<_AddLocationDialog> {
  // ✅ Controllers live in State — never disposed until widget disposed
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(children: [
        Icon(Icons.add_location_rounded, color: AppTheme.primary),
        SizedBox(width: 10),
        Text('Add Location',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ]),
      content: Column(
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
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _desc,
            decoration: InputDecoration(
              labelText: 'Description (optional)',
              prefixIcon: const Icon(Icons.description_outlined),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isEmpty) {
              AppSnackbar.warning('Required', 'Enter location name');
              return;
            }
            final desc = _desc.text.trim();
            // ✅ Close first, THEN save — no controller access after pop
            Navigator.of(context).pop();
            widget.controller.addLocation(name, desc);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Add', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Add QR Dialog — StatefulWidget so controllers live in State
// ═══════════════════════════════════════════════════════════════════════
class _AddQRDialog extends StatefulWidget {
  final QRController controller;
  final LocationModel location;
  const _AddQRDialog({required this.controller, required this.location});

  @override
  State<_AddQRDialog> createState() => _AddQRDialogState();
}

class _AddQRDialogState extends State<_AddQRDialog> {
  // ✅ RxList — reactive, no setState needed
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
        widget.controller.getQRsForLocation(widget.location.id).length;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(children: [
        const Icon(Icons.qr_code_rounded, color: AppTheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add QR Codes',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text('Location: ${widget.location.name}',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary)),
            ],
          ),
        ),
      ]),
      content: SizedBox(
        width: double.maxFinite,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.55,
          ),
          child: SingleChildScrollView(
            child: Obx(() => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info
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

                    // Entries
                    for (int i = 0; i < _names.length; i++)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppTheme.divider),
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
                                          fontWeight: FontWeight.w800)),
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
                                  child: const Icon(Icons.close_rounded,
                                      size: 18, color: AppTheme.error),
                                ),
                            ]),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _names[i],
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: 'Checkpoint Name *',
                                hintText: 'e.g. Gate 1, Entry Point',
                                isDense: true,
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _descs[i],
                              decoration: InputDecoration(
                                labelText: 'Description (optional)',
                                isDense: true,
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Add more
                    GestureDetector(
                      onTap: _addEntry,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppTheme.primary),
                          borderRadius: BorderRadius.circular(10),
                          color: AppTheme.primary.withValues(alpha: 0.05),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_rounded,
                                color: AppTheme.primary, size: 18),
                            SizedBox(width: 6),
                            Text('Add Another Checkpoint',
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
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final hasEmpty = _names.any((c) => c.text.trim().isEmpty);
            if (hasEmpty) {
              AppSnackbar.warning(
                  'Required', 'Enter a name for every checkpoint');
              return;
            }
            // ✅ Read values BEFORE popping (controllers still valid)
            final names = _names.map((c) => c.text.trim()).toList();
            final descs = _descs.map((c) => c.text.trim()).toList();
            // Close dialog — dispose() called by Flutter automatically
            Navigator.of(context).pop();
            // Generate after dialog fully closed
            widget.controller
                .generateQRsForLocation(widget.location, names, descs);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child:
              const Text('Generate QRs', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Edit QR Dialog
// ═══════════════════════════════════════════════════════════════════════
class _EditQRDialog extends StatefulWidget {
  final QRController controller;
  final QRCodeModel qr;
  const _EditQRDialog({required this.controller, required this.qr});

  @override
  State<_EditQRDialog> createState() => _EditQRDialogState();
}

class _EditQRDialogState extends State<_EditQRDialog> {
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Edit Checkpoint',
          style: TextStyle(fontWeight: FontWeight.w800)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Name *',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _desc,
            decoration: InputDecoration(
              labelText: 'Description (optional)',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isEmpty) return;
            final desc = _desc.text.trim();
            Navigator.of(context).pop();
            widget.controller.updateQRName(widget.qr, name, desc);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Save', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Location Section
// ═══════════════════════════════════════════════════════════════════════
class _LocationSection extends StatefulWidget {
  final LocationModel location;
  final int index;
  final QRController controller;
  final VoidCallback onAddQR;

  const _LocationSection({
    required Key key,
    required this.location,
    required this.index,
    required this.controller,
    required this.onAddQR,
  }) : super(key: key);

  @override
  State<_LocationSection> createState() => _LocationSectionState();
}

class _LocationSectionState extends State<_LocationSection> {
  // ✅ Reactive — no setState needed
  final _expanded = true.obs;

  @override
  Widget build(BuildContext context) {
    final color = widget.controller.getLocationColor(widget.index);

    return Obx(() {
      final qrs = widget.controller.getQRsForLocation(widget.location.id);

      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
                color: color.withValues(alpha: 0.1),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Column(
          children: [
            // Header
            GestureDetector(
              onTap: () => _expanded.value = !_expanded.value,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.vertical(
                    top: const Radius.circular(18),
                    bottom: _expanded.value
                        ? Radius.zero
                        : const Radius.circular(18),
                  ),
                ),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                    child: const Icon(Icons.location_on_rounded,
                        color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.location.name,
                            style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w800,
                                fontSize: 16)),
                        if (widget.location.description != null &&
                            widget.location.description!.isNotEmpty)
                          Text(widget.location.description!,
                              style: const TextStyle(
                                  fontSize: 11, color: AppTheme.textSecondary)),
                        Text('${qrs.length} QR code(s)',
                            style: TextStyle(
                                fontSize: 11,
                                color: color.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onAddQR,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(20)),
                      child: const Row(children: [
                        Icon(Icons.add_rounded, color: Colors.white, size: 14),
                        SizedBox(width: 4),
                        Text('Add QR',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () =>
                        widget.controller.deleteLocation(widget.location),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                          color: AppTheme.error.withValues(alpha: 0.1),
                          shape: BoxShape.circle),
                      child: const Icon(Icons.delete_outline_rounded,
                          color: AppTheme.error, size: 16),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded.value
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: color,
                    size: 20,
                  ),
                ]),
              ),
            ),

            // QR list
            if (_expanded.value) ...[
              if (qrs.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Column(children: [
                      Icon(Icons.qr_code_rounded,
                          color: color.withValues(alpha: 0.3), size: 40),
                      const SizedBox(height: 8),
                      Text('No QR codes yet',
                          style: TextStyle(
                              color: color.withValues(alpha: 0.6),
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: widget.onAddQR,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(20)),
                          child: const Text('Generate QR Codes',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12)),
                        ),
                      ),
                    ]),
                  ),
                )
              else
                Column(
                  children: qrs
                      .asMap()
                      .entries
                      .map((e) => _QRCodeItem(
                            // ✅ Stable key = qr.id
                            key: ValueKey(e.value.id),
                            qr: e.value,
                            index: e.key,
                            color: widget.controller.getQRColor(e.key),
                            controller: widget.controller,
                          ))
                      .toList(),
                ),
            ],
          ],
        ),
      );
    });
  }
}

// ═══════════════════════════════════════════════════════════════════════
// QR Code Item — GlobalKey in State (stable)
// ═══════════════════════════════════════════════════════════════════════
class _QRCodeItem extends StatefulWidget {
  final QRCodeModel qr;
  final int index;
  final Color color;
  final QRController controller;

  const _QRCodeItem({
    required Key key,
    required this.qr,
    required this.index,
    required this.color,
    required this.controller,
  }) : super(key: key);

  @override
  State<_QRCodeItem> createState() => _QRCodeItemState();
}

class _QRCodeItemState extends State<_QRCodeItem> {
  // ✅ GlobalKey in State — created once, never duplicated
  final GlobalKey _qrKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    final qr = widget.qr;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        // Header row
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Center(
                child: Text('${widget.index + 1}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(qr.position,
                      style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                  if (qr.description != null && qr.description!.isNotEmpty)
                    Text(qr.description!,
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.textSecondary)),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded, color: color, size: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              onSelected: (val) {
                if (val == 'edit') {
                  showDialog(
                    context: context,
                    builder: (_) =>
                        _EditQRDialog(controller: widget.controller, qr: qr),
                  );
                } else if (val == 'regenerate') {
                  widget.controller.regenerateQRCode(qr);
                } else if (val == 'download') {
                  _downloadQR(context);
                } else if (val == 'delete') {
                  widget.controller.deleteQRCode(qr);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                    value: 'edit',
                    child: Row(children: [
                      Icon(Icons.edit_rounded,
                          size: 16, color: AppTheme.primary),
                      SizedBox(width: 8),
                      Text('Edit')
                    ])),
                const PopupMenuItem(
                    value: 'download',
                    child: Row(children: [
                      Icon(Icons.download_rounded,
                          size: 16, color: AppTheme.success),
                      SizedBox(width: 8),
                      Text('Download')
                    ])),
                const PopupMenuItem(
                    value: 'regenerate',
                    child: Row(children: [
                      Icon(Icons.refresh_rounded,
                          size: 16, color: AppTheme.warning),
                      SizedBox(width: 8),
                      Text('Regenerate')
                    ])),
                const PopupMenuItem(
                    value: 'delete',
                    child: Row(children: [
                      Icon(Icons.delete_outline_rounded,
                          size: 16, color: AppTheme.error),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: AppTheme.error))
                    ])),
              ],
            ),
          ]),
        ),

        // QR image
        RepaintBoundary(
          key: _qrKey,
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(children: [
              Text('GuardTrack — ${qr.locationName}',
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w700, fontSize: 11)),
              const SizedBox(height: 6),
              QrImageView(
                data: qr.qrData,
                version: QrVersions.auto,
                size: 130,
                eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: color),
                dataModuleStyle: QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square, color: color),
              ),
              const SizedBox(height: 4),
              Text(qr.position,
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w700, fontSize: 11)),
              Text('Checkpoint #${widget.index + 1}',
                  style: const TextStyle(
                      fontSize: 10, color: AppTheme.textSecondary)),
            ]),
          ),
        ),

        // Download
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: GestureDetector(
            onTap: () => _downloadQR(context),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.download_rounded, color: color, size: 16),
                  const SizedBox(width: 6),
                  Text('Download QR',
                      style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                          fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Future<void> _downloadQR(BuildContext context) async {
    try {
      if (Platform.isAndroid) {
        final p = await Permission.photos.request();
        final s = await Permission.storage.request();
        if (!p.isGranted && !s.isGranted) {
          AppSnackbar.error('Permission Denied', 'Allow storage permission');
          return;
        }
      }
      AppSnackbar.info('Saving', 'Saving ${widget.qr.position} QR...');
      final boundary =
          _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        AppSnackbar.error('Error', 'Could not capture QR');
        return;
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final name = 'guardtrack_${widget.qr.locationName}_${widget.qr.position}'
          .replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      final file = File('${dir.path}/$name.png');
      await file.writeAsBytes(bytes);
      final result = await GallerySaver.saveImage(file.path,
          albumName: 'GuardTrack QR Codes');
      if (result == true) {
        AppSnackbar.success(
            'Saved ✅', '${widget.qr.position} saved to gallery');
      } else {
        AppSnackbar.error('Failed', 'Could not save');
      }
    } catch (e) {
      AppSnackbar.error('Error', 'Download failed: $e');
    }
  }
}
