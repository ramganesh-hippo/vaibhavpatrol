import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../controllers/scan_controller.dart';
import '../../../core/theme/app_theme.dart';

class ScanView extends GetView<ScanController> {
  const ScanView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera
          Obx(() {
            if (controller.scanState.value == ScanState.idle ||
                controller.scanState.value == ScanState.locked) {
              return Container(color: Colors.black);
            }
            return MobileScanner(
              controller: controller.cameraController!,
              onDetect: controller.onScanDetected,
            );
          }),
          _buildOverlay(context),
        ],
      ),
    );
  }

  Widget _buildOverlay(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          _buildTopBar(),
          const Spacer(),
          _buildScanFrame(),
          const SizedBox(height: 24),
          _buildStatusMessage(),
          const Spacer(),
          _buildBottomPanel(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5), shape: BoxShape.circle),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 18),
            ),
          ),
          const Spacer(),
          const Text('Gate Scanner',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          const Spacer(),
          Obx(() => GestureDetector(
                onTap: controller.scanState.value == ScanState.idle ||
                        controller.scanState.value == ScanState.locked
                    ? null
                    : controller.toggleTorch,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: controller.torchOn.value
                        ? AppTheme.warning
                        : Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    controller.torchOn.value
                        ? Icons.flash_on_rounded
                        : Icons.flash_off_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildScanFrame() {
    return Obx(() {
      Color frameColor;
      Widget? centerWidget;

      switch (controller.scanState.value) {
        case ScanState.success:
          frameColor = AppTheme.success;
          centerWidget = const Icon(Icons.check_circle_rounded,
                  color: AppTheme.success, size: 70)
              .animate()
              .scale(duration: 300.ms);
          break;
        case ScanState.error:
          frameColor = AppTheme.error;
          centerWidget =
              const Icon(Icons.cancel_rounded, color: AppTheme.error, size: 70)
                  .animate()
                  .scale(duration: 300.ms);
          break;
        case ScanState.processing:
          frameColor = AppTheme.warning;
          centerWidget = const SizedBox(
            width: 50,
            height: 50,
            child: CircularProgressIndicator(
                color: AppTheme.warning, strokeWidth: 3),
          );
          break;
        case ScanState.locked:
          frameColor = AppTheme.success;
          centerWidget = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_rounded, color: AppTheme.success, size: 60)
                  .animate()
                  .scale(duration: 400.ms, curve: Curves.elasticOut),
              const SizedBox(height: 8),
              const Text('Round\nComplete!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppTheme.success,
                      fontWeight: FontWeight.w800,
                      fontSize: 16)),
            ],
          );
          break;
        default:
          frameColor = Colors.white;
          centerWidget = null;
      }

      return SizedBox(
        width: 260,
        height: 260,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ..._buildCorners(frameColor),
            if (centerWidget != null)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: frameColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: centerWidget,
              ),
            if (controller.scanState.value == ScanState.scanning)
              const _ScanLine(),
          ],
        ),
      );
    });
  }

  Widget _buildStatusMessage() {
    return Obx(() => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            controller.statusMessage.value.isNotEmpty
                ? controller.statusMessage.value
                : _getDefaultMessage(),
            style: TextStyle(
              color: _getStatusColor(),
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ));
  }

  String _getDefaultMessage() {
    switch (controller.scanState.value) {
      case ScanState.locked:
        return 'Round Complete — Slot Locked';
      case ScanState.idle:
        return 'Tap START SCANNING to begin';
      case ScanState.scanning:
        return 'Point camera at QR code';
      default:
        return '';
    }
  }

  Color _getStatusColor() {
    switch (controller.scanState.value) {
      case ScanState.success:
        return AppTheme.success;
      case ScanState.error:
        return AppTheme.error;
      case ScanState.locked:
        return AppTheme.success;
      case ScanState.processing:
        return AppTheme.warning;
      default:
        return Colors.white;
    }
  }

  Widget _buildBottomPanel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          _buildGateProgress(),
          const SizedBox(height: 20),
          _buildActionArea(),
        ],
      ),
    );
  }

  // ✅ Dynamic gate progress using requiredQRCodes from schedule
  Widget _buildGateProgress() {
    return Column(
      children: [
        const Text('GATE SCAN ORDER',
            style: TextStyle(
                color: Colors.white54, fontSize: 11, letterSpacing: 1.5)),
        const SizedBox(height: 14),
        Obx(() {
          final gates = controller.requiredQRCodes;

          if (gates.isEmpty) {
            return const Text('No gates configured',
                style: TextStyle(color: Colors.white54));
          }

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(gates.length, (i) {
                // Check if THIS specific gate was scanned (by qrCodeId)
                final done = controller.currentRoundScans
                    .any((s) => s.qrCodeId == gates[i].id);
                final allDone = controller.roundCompleted.value;
                // In random mode all unscanned gates are "pending"
                final pending = !done && !allDone;

                final colors = [
                  const Color(0xFF42A5F5),
                  const Color(0xFF66BB6A),
                  const Color(0xFFFFA726),
                  const Color(0xFFAB47BC),
                  const Color(0xFFEF5350),
                  const Color(0xFF26C6DA),
                  const Color(0xFF7E57C2),
                  const Color(0xFF9CCC65),
                ];
                final color = colors[i % colors.length];

                return Row(
                  children: [
                    Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: done || allDone
                                ? color
                                : pending
                                    ? color.withValues(alpha: 0.25)
                                    : Colors.white12,
                            shape: BoxShape.circle,
                            border: pending
                                ? Border.all(color: color, width: 2)
                                : null,
                          ),
                          child: Center(
                            child: done || allDone
                                ? const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 20)
                                : Text('${i + 1}',
                                    style: TextStyle(
                                        color: pending ? color : Colors.white38,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 50,
                          child: Text(
                            gates[i].position,
                            style: TextStyle(
                                color: done || pending || allDone
                                    ? color
                                    : Colors.white38,
                                fontSize: 9,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (i < gates.length - 1)
                      Container(
                        width: 20,
                        height: 2,
                        margin: const EdgeInsets.only(bottom: 22),
                        color: done || allDone
                            ? AppTheme.success
                            : Colors.white12,
                      ),
                  ],
                );
              }),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildActionArea() {
    return Obx(() {
      if (controller.scanState.value == ScanState.locked ||
          controller.roundCompleted.value) {
        final total = controller.requiredQRCodes.length;
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          decoration: BoxDecoration(
            color: AppTheme.success.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.success.withValues(alpha: 0.4)),
          ),
          child: Column(
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_rounded, color: AppTheme.success, size: 20),
                  SizedBox(width: 8),
                  Text('Round Complete — Slot Locked',
                      style: TextStyle(
                          color: AppTheme.success,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'All $total gates scanned!\nScan again at next scheduled time.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppTheme.success.withValues(alpha: 0.8), fontSize: 11),
              ),
            ],
          ),
        );
      }

      if (controller.scanState.value == ScanState.idle) {
        return GestureDetector(
          onTap: controller.startScanning,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text('START SCANNING',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    fontSize: 15)),
          ),
        );
      }

      if (!controller.isWithinSchedule.value) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
          decoration: BoxDecoration(
            color: AppTheme.error.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.schedule_rounded, color: AppTheme.error, size: 18),
              SizedBox(width: 8),
              Text('Outside scheduled patrol time',
                  style: TextStyle(
                      color: AppTheme.error, fontWeight: FontWeight.w600)),
            ],
          ),
        );
      }

      return Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
        decoration: BoxDecoration(
          color: AppTheme.success.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.success.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                  color: AppTheme.success, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Obx(() => Text(
                  controller.activeSlot.value != null
                      ? 'Active: ${controller.activeSlot.value!.startTime} – ${controller.activeSlot.value!.endTime}'
                      : 'Scanning active',
                  style: const TextStyle(
                      color: AppTheme.success,
                      fontWeight: FontWeight.w600,
                      fontSize: 13),
                )),
          ],
        ),
      );
    });
  }

  List<Widget> _buildCorners(Color color) {
    const size = 30.0;
    const thickness = 4.0;
    return [
      Positioned(
          top: 0,
          left: 0,
          child: _Corner(
              color: color, size: size, thickness: thickness, position: 0)),
      Positioned(
          top: 0,
          right: 0,
          child: _Corner(
              color: color, size: size, thickness: thickness, position: 1)),
      Positioned(
          bottom: 0,
          left: 0,
          child: _Corner(
              color: color, size: size, thickness: thickness, position: 2)),
      Positioned(
          bottom: 0,
          right: 0,
          child: _Corner(
              color: color, size: size, thickness: thickness, position: 3)),
    ];
  }
}

class _Corner extends StatelessWidget {
  final Color color;
  final double size;
  final double thickness;
  final int position;
  const _Corner(
      {required this.color,
      required this.size,
      required this.thickness,
      required this.position});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(size, size),
        painter: _CornerPainter(
            color: color, thickness: thickness, position: position),
      );
}

class _CornerPainter extends CustomPainter {
  final Color color;
  final double thickness;
  final int position;
  _CornerPainter(
      {required this.color, required this.thickness, required this.position});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    switch (position) {
      case 0:
        canvas.drawLine(Offset(0, size.height), const Offset(0, 0), paint);
        canvas.drawLine(const Offset(0, 0), Offset(size.width, 0), paint);
        break;
      case 1:
        canvas.drawLine(const Offset(0, 0), Offset(size.width, 0), paint);
        canvas.drawLine(
            Offset(size.width, 0), Offset(size.width, size.height), paint);
        break;
      case 2:
        canvas.drawLine(const Offset(0, 0), Offset(0, size.height), paint);
        canvas.drawLine(
            Offset(0, size.height), Offset(size.width, size.height), paint);
        break;
      case 3:
        canvas.drawLine(
            Offset(size.width, 0), Offset(size.width, size.height), paint);
        canvas.drawLine(
            Offset(0, size.height), Offset(size.width, size.height), paint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScanLine extends StatefulWidget {
  const _ScanLine();
  @override
  State<_ScanLine> createState() => _ScanLineState();
}

class _ScanLineState extends State<_ScanLine>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);
    _animation = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (_, __) => Positioned(
        top: _animation.value * 255,
        left: 10,
        right: 10,
        child: Container(
          height: 2,
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [
              Colors.transparent,
              AppTheme.accent,
              AppTheme.accent,
              Colors.transparent,
            ]),
          ),
        ),
      ),
    );
  }
}
