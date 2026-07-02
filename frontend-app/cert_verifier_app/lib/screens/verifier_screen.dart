import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/blockchain_service.dart';
import '../theme/app_theme.dart';

/// ─── Verifier Screen ─────────────────────────────────────────────────────────
/// Public-facing screen for scanning certificate QR codes and verifying
/// their authenticity against the blockchain.
class VerifierScreen extends StatefulWidget {
  const VerifierScreen({super.key});

  @override
  State<VerifierScreen> createState() => _VerifierScreenState();
}

class _VerifierScreenState extends State<VerifierScreen>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  // ─── Services ─────────────────────────────────────────────────────────────
  final _blockchain = BlockchainService();
  final MobileScannerController _cameraController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool _isScanning = true;
  bool _isLoading = false;
  CertificateRecord? _record;
  String? _errorMessage;
  String? _scannedCertId;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _cameraController.stop();
    } else if (state == AppLifecycleState.resumed && _isScanning) {
      _cameraController.start();
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (!_isScanning || _isLoading) return;
    final barcode = capture.barcodes.first;
    final rawValue = barcode.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    // Pause scanning while we query the blockchain
    setState(() {
      _isScanning = false;
      _isLoading = true;
      _record = null;
      _errorMessage = null;
      _scannedCertId = rawValue;
    });
    await _cameraController.stop();

    try {
      final record = await _blockchain
          .getCertificate(rawValue)
          .timeout(const Duration(seconds: 20));
      if (mounted) {
        setState(() {
          _record = record;
          _isLoading = false;
        });
      }
    } on BlockchainException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Network error: $e';
          _isLoading = false;
        });
      }
    }
  }

  // ─── Reset / Re-scan ──────────────────────────────────────────────────────
  Future<void> _rescan() async {
    setState(() {
      _isScanning = true;
      _record = null;
      _errorMessage = null;
      _scannedCertId = null;
      _isLoading = false;
    });
    await _cameraController.start();
  }

  // ─── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _isLoading
                  ? _buildLoadingState()
                  : (_record != null || _errorMessage != null)
                      ? _buildResultState()
                      : _buildScannerState(),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Header ───────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.emerald, width: 1.5),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Icon(Icons.qr_code_scanner,
                color: AppColors.emerald, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('CREDENTIAL VERIFIER',
                    style: AppTextStyles.cardTitle),
                const SizedBox(height: 2),
                Text('Scan QR to authenticate',
                    style: AppTextStyles.bodyText.copyWith(fontSize: 13)),
              ],
            ),
          ),
          if (!_isScanning && !_isLoading)
            GestureDetector(
              onTap: _rescan,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.cardBorder),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(Icons.refresh,
                    color: AppColors.textSecondary, size: 18),
              ),
            ),
        ],
      ),
    );
  }

  // ─── Scanner State ────────────────────────────────────────────────────────
  Widget _buildScannerState() {
    return Column(
      children: [
        const SizedBox(height: 20),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: _cameraController,
                    onDetect: _onDetect,
                  ),
                  _buildScanOverlay(),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _buildScanInstruction(),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildScanOverlay() {
    return CustomPaint(
      painter: _ScanFramePainter(),
      child: Container(),
    );
  }

  Widget _buildScanInstruction() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.textMuted, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Position the certificate QR code within the frame. '
              'Verification occurs instantly once detected.',
              style: AppTextStyles.bodyText.copyWith(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Loading State ────────────────────────────────────────────────────────
  Widget _buildLoadingState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.cardBorder),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Center(
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.emerald),
              ),
            ),
            const SizedBox(height: 24),
            const Text('QUERYING BLOCKCHAIN',
                style: AppTextStyles.cardTitle),
            const SizedBox(height: 8),
            Text(
              'Connecting to Polygon Amoy Testnet…',
              style: AppTextStyles.bodyText.copyWith(fontSize: 12),
              textAlign: TextAlign.center,
            ),
            if (_scannedCertId != null) ...[
              const SizedBox(height: 16),
              _certIdChip(_scannedCertId!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _certIdChip(String certId) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        certId.length > 36 ? '${certId.substring(0, 16)}…' : certId,
        style: const TextStyle(
          fontSize: 11,
          fontFamily: 'monospace',
          color: AppColors.textMuted,
        ),
      ),
    );
  }

  // ─── Result State ─────────────────────────────────────────────────────────
  Widget _buildResultState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        children: [
          if (_record != null && _record!.isValid)
            _buildVerifiedCard(_record!)
          else if (_record != null && !_record!.isValid)
            _buildRevokedCard(_record!)
          else
            _buildInvalidCard(),
          const SizedBox(height: 20),
          _buildRescanButton(),
        ],
      ),
    );
  }

  // ─── Verified Card ────────────────────────────────────────────────────────
  Widget _buildVerifiedCard(CertificateRecord record) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(
            color: AppColors.emerald.withValues(alpha: 0.5), width: 1.5),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: AppColors.emerald.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Verified Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            decoration: BoxDecoration(
              color: AppColors.emerald.withValues(alpha: 0.12),
              border: Border(
                  bottom: BorderSide(
                      color: AppColors.emerald.withValues(alpha: 0.3))),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.emerald.withValues(alpha: 0.2),
                    border: Border.all(color: AppColors.emerald, width: 1.5),
                  ),
                  child: const Icon(Icons.check,
                      color: AppColors.emerald, size: 16),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('VERIFIED ACADEMIC RECORD',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.emerald,
                          letterSpacing: 1.0,
                        )),
                    Text(
                      'Authenticated on Polygon Amoy Blockchain',
                      style: AppTextStyles.bodyText.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Credential Details
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _detailRow(
                  icon: Icons.person,
                  label: 'STUDENT NAME',
                  value: record.studentName,
                ),
                _divider(),
                _detailRow(
                  icon: Icons.tag,
                  label: 'REGISTRATION NO.',
                  value: record.regNumber,
                ),
                _divider(),
                _detailRow(
                  icon: Icons.account_balance_outlined,
                  label: 'DEPARTMENT',
                  value: record.department,
                ),
                _divider(),
                _detailRow(
                  icon: Icons.calendar_today_outlined,
                  label: 'ISSUE DATE',
                  value: _formatDate(record.issueDate),
                ),
                _divider(),
                _detailRow(
                  icon: Icons.link,
                  label: 'IPFS DOCUMENT',
                  value: record.ipfsHash.isEmpty
                      ? 'N/A'
                      : '${record.ipfsHash.substring(0, 12)}…',
                  valueColor: AppColors.emerald,
                ),
              ],
            ),
          ),
          // Status footer
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              border: const Border(top: BorderSide(color: AppColors.cardBorder)),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(4),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.emerald,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'VALID • IMMUTABLE BLOCKCHAIN RECORD',
                  style: AppTextStyles.fieldLabel
                      .copyWith(color: AppColors.emerald),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Revoked Card ─────────────────────────────────────────────────────────
  Widget _buildRevokedCard(CertificateRecord record) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(
            color: AppColors.crimson.withValues(alpha: 0.5), width: 1.5),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: AppColors.crimson.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            decoration: BoxDecoration(
              color: AppColors.crimson.withValues(alpha: 0.12),
              border: Border(
                  bottom: BorderSide(
                      color: AppColors.crimson.withValues(alpha: 0.3))),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.crimson.withValues(alpha: 0.2),
                    border:
                        Border.all(color: AppColors.crimson, width: 1.5),
                  ),
                  child: const Icon(Icons.block,
                      color: AppColors.crimson, size: 16),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('CERTIFICATE REVOKED',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.crimson,
                          letterSpacing: 1.0,
                        )),
                    Text(
                      'This credential has been invalidated',
                      style: AppTextStyles.bodyText.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _detailRow(
                    icon: Icons.person,
                    label: 'STUDENT NAME',
                    value: record.studentName),
                _divider(),
                _detailRow(
                    icon: Icons.tag,
                    label: 'REG NUMBER',
                    value: record.regNumber),
                _divider(),
                _detailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'ORIGINAL ISSUE DATE',
                    value: _formatDate(record.issueDate)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Invalid / Not Found Card ─────────────────────────────────────────────
  Widget _buildInvalidCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.crimson.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.crimson.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.crimson, width: 1.5),
            ),
            child: const Icon(Icons.close, color: AppColors.crimson, size: 28),
          ),
          const SizedBox(height: 20),
          const Text('VERIFICATION FAILED',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.crimson,
                letterSpacing: 1.2,
              )),
          const SizedBox(height: 10),
          Text(
            _errorMessage ?? 'Certificate could not be verified.',
            style: AppTextStyles.bodyText,
            textAlign: TextAlign.center,
          ),
          if (_scannedCertId != null) ...[
            const SizedBox(height: 16),
            _certIdChip(_scannedCertId!),
          ],
        ],
      ),
    );
  }

  Widget _buildRescanButton() {
    return ElevatedButton.icon(
      onPressed: _rescan,
      icon: const Icon(Icons.qr_code_scanner, size: 18),
      label: const Text('SCAN ANOTHER CERTIFICATE'),
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────
  Widget _detailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.fieldLabel),
                const SizedBox(height: 3),
                Text(value,
                    style: AppTextStyles.fieldValue.copyWith(
                      color: valueColor ?? AppColors.textPrimary,
                      fontSize: 14,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return const Divider(color: AppColors.cardBorder, height: 1);
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final local = dt.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController.dispose();
    _blockchain.dispose();
    super.dispose();
  }
}

/// Paints a scan-frame overlay (corner brackets) on the camera viewport.
class _ScanFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.emerald
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    final dimPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    const frameSize = 220.0;
    final left = (size.width - frameSize) / 2;
    final top = (size.height - frameSize) / 2;
    final right = left + frameSize;
    final bottom = top + frameSize;

    // Dim overlay around the scan frame
    canvas.drawRect(Rect.fromLTRB(0, 0, size.width, top), dimPaint);
    canvas.drawRect(Rect.fromLTRB(0, bottom, size.width, size.height), dimPaint);
    canvas.drawRect(Rect.fromLTRB(0, top, left, bottom), dimPaint);
    canvas.drawRect(Rect.fromLTRB(right, top, size.width, bottom), dimPaint);

    // Corner brackets
    const len = 28.0;
    // Top-left
    canvas.drawLine(Offset(left, top + len), Offset(left, top), paint);
    canvas.drawLine(Offset(left, top), Offset(left + len, top), paint);
    // Top-right
    canvas.drawLine(Offset(right - len, top), Offset(right, top), paint);
    canvas.drawLine(Offset(right, top), Offset(right, top + len), paint);
    // Bottom-left
    canvas.drawLine(Offset(left, bottom - len), Offset(left, bottom), paint);
    canvas.drawLine(Offset(left, bottom), Offset(left + len, bottom), paint);
    // Bottom-right
    canvas.drawLine(Offset(right - len, bottom), Offset(right, bottom), paint);
    canvas.drawLine(Offset(right, bottom), Offset(right, bottom - len), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
