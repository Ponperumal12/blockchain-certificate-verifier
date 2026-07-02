import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:uuid/uuid.dart';
import '../services/blockchain_service.dart';
import '../services/ipfs_service.dart';
import '../theme/app_theme.dart';

/// ─── Issuer Screen ───────────────────────────────────────────────────────────
/// Used by college admins to issue certificates on-chain.
class IssuerScreen extends StatefulWidget {
  const IssuerScreen({super.key});

  @override
  State<IssuerScreen> createState() => _IssuerScreenState();
}

class _IssuerScreenState extends State<IssuerScreen>
    with AutomaticKeepAliveClientMixin {
  // ─── Form ─────────────────────────────────────────────────────────────────
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _regCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();

  // ─── Services ─────────────────────────────────────────────────────────────
  final _blockchain = BlockchainService();
  final _ipfs = IpfsService();
  final _uuid = const Uuid();

  // ─── State ────────────────────────────────────────────────────────────────
  File? _pickedFile;
  String? _pickedFileName;
  bool _isLoading = false;
  String _statusMessage = '';
  String? _issuedCertId;   // non-null means success — shows QR
  String? _errorMessage;

  // ─── Step Tracking ────────────────────────────────────────────────────────
  int _currentStep = 0; // 0=idle, 1=uploading to IPFS, 2=sending tx, 3=done

  @override
  bool get wantKeepAlive => true;

  // ─── File Picker ──────────────────────────────────────────────────────────
  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: false,
    );
    if (result != null &&
        result.files.isNotEmpty &&
        result.files.first.path != null) {
      setState(() {
        _pickedFile = File(result.files.first.path!);
        _pickedFileName = result.files.first.name;
      });
    }
  }

  // ─── Submit ───────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pickedFile == null) {
      _showSnack('Please attach the student\'s PDF certificate.');
      return;
    }

    setState(() {
      _isLoading = true;
      _issuedCertId = null;
      _errorMessage = null;
      _currentStep = 1;
      _statusMessage = 'Uploading certificate to IPFS…';
    });

    try {
      // Step 1: Upload PDF to IPFS via Pinata
      final ipfsHash = await _ipfs.uploadFile(_pickedFile!);

      setState(() {
        _currentStep = 2;
        _statusMessage = 'Broadcasting transaction to Polygon Amoy…';
      });

      // Step 2: Generate unique Certificate ID
      final certId = _uuid.v4();

      // Step 3: Issue certificate on-chain
      final txHash = await _blockchain.issueCertificate(
        certId: certId,
        studentName: _nameCtrl.text.trim(),
        regNumber: _regCtrl.text.trim(),
        department: _deptCtrl.text.trim(),
        ipfsHash: ipfsHash,
      );

      setState(() {
        _currentStep = 3;
        _issuedCertId = certId;
        _statusMessage = 'Tx: $txHash';
        _isLoading = false;
      });
    } on IpfsException catch (e) {
      setState(() {
        _errorMessage = 'IPFS Upload Failed: ${e.message}';
        _isLoading = false;
        _currentStep = 0;
      });
    } on BlockchainException catch (e) {
      setState(() {
        _errorMessage = 'Blockchain Error: ${e.message}';
        _isLoading = false;
        _currentStep = 0;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Unexpected error: $e';
        _isLoading = false;
        _currentStep = 0;
      });
    }
  }

  void _reset() {
    _formKey.currentState?.reset();
    _nameCtrl.clear();
    _regCtrl.clear();
    _deptCtrl.clear();
    setState(() {
      _pickedFile = null;
      _pickedFileName = null;
      _issuedCertId = null;
      _errorMessage = null;
      _currentStep = 0;
      _statusMessage = '';
    });
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg, style: const TextStyle(color: AppColors.textPrimary)),
          backgroundColor: AppColors.surface,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      );
  }

  // ─── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            _buildHeader(),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_issuedCertId != null) ...[
                      _buildSuccessCard(),
                    ] else ...[
                      _buildForm(),
                      const SizedBox(height: 20),
                      if (_errorMessage != null) _buildErrorCard(),
                      _buildSubmitButton(),
                      if (_isLoading) _buildProgressIndicator(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Header ───────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(20),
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
                border: Border.all(color: AppColors.gold, width: 1.5),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(Icons.workspace_premium,
                  color: AppColors.gold, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ACADEMIC REGISTRY',
                      style: AppTextStyles.cardTitle),
                  const SizedBox(height: 2),
                  Text('Issue Verified Credential',
                      style: AppTextStyles.bodyText.copyWith(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Form ─────────────────────────────────────────────────────────────────
  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel('STUDENT INFORMATION'),
          const SizedBox(height: 12),
          _buildField(
            controller: _nameCtrl,
            label: 'Student Full Name',
            hint: 'e.g. Ananya Krishnamurti',
            icon: Icons.person_outline,
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Name is required' : null,
          ),
          const SizedBox(height: 14),
          _buildField(
            controller: _regCtrl,
            label: 'Registration Number',
            hint: 'e.g. REG2024CS001',
            icon: Icons.tag,
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Reg. number is required' : null,
          ),
          const SizedBox(height: 14),
          _buildField(
            controller: _deptCtrl,
            label: 'Department',
            hint: 'e.g. Computer Science & Engineering',
            icon: Icons.account_balance_outlined,
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Department is required' : null,
          ),
          const SizedBox(height: 24),
          _sectionLabel('CERTIFICATE DOCUMENT'),
          const SizedBox(height: 12),
          _buildFilePicker(),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      style: AppTextStyles.fieldValue,
      decoration: InputDecoration(
        labelText: label.toUpperCase(),
        hintText: hint,
        prefixIcon: Icon(icon, size: 18, color: AppColors.textMuted),
      ),
    );
  }

  Widget _buildFilePicker() {
    final hasFile = _pickedFile != null;
    return GestureDetector(
      onTap: _isLoading ? null : _pickFile,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          border: Border.all(
            color: hasFile ? AppColors.emerald : AppColors.cardBorder,
            width: hasFile ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Icon(
              hasFile ? Icons.picture_as_pdf : Icons.upload_file_outlined,
              color: hasFile ? AppColors.emerald : AppColors.textMuted,
              size: 22,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasFile ? _pickedFileName! : 'Attach PDF Certificate',
                    style: AppTextStyles.fieldValue.copyWith(
                      color: hasFile
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (hasFile)
                    Text('Tap to change',
                        style: AppTextStyles.bodyText.copyWith(fontSize: 11)),
                ],
              ),
            ),
            if (!hasFile)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.cardBorder),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: const Text('BROWSE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 1.2,
                    )),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          color: AppColors.gold,
          margin: const EdgeInsets.only(right: 10),
        ),
        Text(text, style: AppTextStyles.cardTitle),
      ],
    );
  }

  // ─── Submit Button ────────────────────────────────────────────────────────
  Widget _buildSubmitButton() {
    return ElevatedButton.icon(
      onPressed: _isLoading ? null : _submit,
      icon: const Icon(Icons.verified_outlined, size: 18),
      label: const Text('ISSUE CERTIFICATE ON BLOCKCHAIN'),
    );
  }

  // ─── Progress Indicator ───────────────────────────────────────────────────
  Widget _buildProgressIndicator() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.gold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_statusMessage,
                    style: AppTextStyles.bodyText
                        .copyWith(color: AppColors.textPrimary)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildStepRow(),
        ],
      ),
    );
  }

  Widget _buildStepRow() {
    final steps = [
      'Validating',
      'IPFS Upload',
      'Blockchain Tx',
    ];
    return Row(
      children: List.generate(steps.length, (i) {
        final done = _currentStep > i + 1;
        final active = _currentStep == i + 1;
        return Expanded(
          child: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done
                      ? AppColors.emerald
                      : active
                          ? AppColors.gold
                          : AppColors.cardBorder,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  steps[i],
                  style: TextStyle(
                    fontSize: 10,
                    color: done || active
                        ? AppColors.textSecondary
                        : AppColors.textMuted,
                    fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  // ─── Error Card ───────────────────────────────────────────────────────────
  Widget _buildErrorCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.crimson.withValues(alpha: 0.08),
        border: Border.all(color: AppColors.crimson.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.crimson, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(_errorMessage!,
                style: AppTextStyles.bodyText.copyWith(color: AppColors.crimson)),
          ),
        ],
      ),
    );
  }

  // ─── Success + QR Card ────────────────────────────────────────────────────
  Widget _buildSuccessCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Gold diploma border wrapper
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.gold, width: 1.5),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(2),
              ),
              child: Column(
                children: [
                  // Header
                  const Text('VERIFIED CREDENTIAL ISSUED',
                      style: AppTextStyles.cardTitle,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 4),
                  Text(
                    'Polygon Amoy Testnet • Immutable Record',
                    style: AppTextStyles.bodyText.copyWith(fontSize: 11),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // Emerald QR Code
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      border: Border.all(color: AppColors.emerald, width: 1.5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: QrImageView(
                      data: _issuedCertId!,
                      version: QrVersions.auto,
                      size: 200,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: AppColors.emerald,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: AppColors.textPrimary,
                      ),
                      backgroundColor: AppColors.cardBg,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Cert ID
                  _infoRow('CERTIFICATE ID', _issuedCertId!.toUpperCase()),
                  const SizedBox(height: 8),
                  _infoRow('STUDENT NAME', _nameCtrl.text.trim()),
                  const SizedBox(height: 8),
                  _infoRow('REG NUMBER', _regCtrl.text.trim()),
                  const SizedBox(height: 8),
                  _infoRow('DEPARTMENT', _deptCtrl.text.trim()),

                  // Decorative gold corner accents
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _cornerAccent(true),
                      _cornerAccent(false),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        // Success badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.emerald.withValues(alpha: 0.1),
            border: Border.all(color: AppColors.emerald.withValues(alpha: 0.4)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified, color: AppColors.emerald, size: 18),
              const SizedBox(width: 8),
              Text(
                'CERTIFICATE ANCHORED ON BLOCKCHAIN',
                style: AppTextStyles.fieldLabel
                    .copyWith(color: AppColors.emerald, letterSpacing: 0.8),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: _reset,
          icon: const Icon(Icons.add_circle_outline,
              color: AppColors.textSecondary, size: 16),
          label: Text('Issue Another Certificate',
              style: AppTextStyles.bodyText
                  .copyWith(color: AppColors.textSecondary)),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(label, style: AppTextStyles.fieldLabel),
        ),
        Expanded(
          child: Text(value,
              style: AppTextStyles.fieldValue.copyWith(fontSize: 13),
              overflow: TextOverflow.ellipsis,
              maxLines: 2),
        ),
      ],
    );
  }

  Widget _cornerAccent(bool isLeft) {
    return SizedBox(
      width: 20,
      height: 20,
      child: CustomPaint(painter: _CornerAccentPainter(isLeft: isLeft)),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _regCtrl.dispose();
    _deptCtrl.dispose();
    _blockchain.dispose();
    super.dispose();
  }
}

/// Paints a small L-shaped gold corner accent — diploma aesthetic.
class _CornerAccentPainter extends CustomPainter {
  final bool isLeft;
  const _CornerAccentPainter({required this.isLeft});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.7)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final path = Path();
    if (isLeft) {
      path.moveTo(0, size.height);
      path.lineTo(0, 0);
      path.lineTo(size.width, 0);
    } else {
      path.moveTo(0, 0);
      path.lineTo(size.width, 0);
      path.lineTo(size.width, size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
