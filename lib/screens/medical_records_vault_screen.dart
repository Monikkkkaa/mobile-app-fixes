import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/services/auth_service.dart';

class VaultCategoryDef {
  final String key;
  final String label;
  final IconData icon;

  const VaultCategoryDef({
    required this.key,
    required this.label,
    required this.icon,
  });
}

const List<VaultCategoryDef> kVaultCategories = [
  VaultCategoryDef(key: 'bloodTests', label: 'Blood Tests', icon: Icons.science_outlined),
  VaultCategoryDef(key: 'healthCheckups', label: 'Health Checkups', icon: Icons.health_and_safety_outlined),
  VaultCategoryDef(key: 'specializedLabReports', label: 'Specialized Lab Reports', icon: Icons.biotech_outlined),
  VaultCategoryDef(key: 'xRays', label: 'X-Rays', icon: Icons.camera_rounded),
  VaultCategoryDef(key: 'ctScans', label: 'CT Scans', icon: Icons.scanner_outlined),
  VaultCategoryDef(key: 'mri', label: 'MRI', icon: Icons.medical_information_outlined),
  VaultCategoryDef(key: 'petScans', label: 'PET Scans', icon: Icons.camera_alt_outlined),
  VaultCategoryDef(key: 'ultrasound', label: 'Ultrasound', icon: Icons.waves_outlined),
  VaultCategoryDef(key: 'prescriptions', label: 'Prescriptions', icon: Icons.receipt_long_outlined),
  VaultCategoryDef(key: 'dischargeSummaries', label: 'Discharge Summaries', icon: Icons.article_outlined),
  VaultCategoryDef(key: 'surgeryReports', label: 'Surgery Reports', icon: Icons.healing_outlined),
  VaultCategoryDef(key: 'vaccinationRecords', label: 'Vaccination Records', icon: Icons.vaccines_outlined),
  VaultCategoryDef(key: 'diabetesRecords', label: 'Diabetes Records', icon: Icons.bloodtype_outlined),
  VaultCategoryDef(key: 'bpLogs', label: 'BP Logs', icon: Icons.favorite_outline),
  VaultCategoryDef(key: 'cardiacReports', label: 'Cardiac Reports', icon: Icons.monitor_heart_outlined),
  VaultCategoryDef(key: 'cancerTreatmentRecords', label: 'Cancer Treatment Records', icon: Icons.medication_liquid_outlined),
];

class MedicalRecordsVaultScreen extends StatefulWidget {
  final String? initialCategoryKey;

  const MedicalRecordsVaultScreen({
    super.key,
    this.initialCategoryKey,
  });

  @override
  State<MedicalRecordsVaultScreen> createState() => _MedicalRecordsVaultScreenState();
}

class _MedicalRecordsVaultScreenState extends State<MedicalRecordsVaultScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _profile = {};
  String? _uploadingCategoryKey;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profileData = await AuthService.instance.getProfile();
      if (mounted) {
        setState(() {
          _profile = profileData;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  List<String> _getCategoryUrls(String key) {
    final val = _profile[key];
    if (val is List) {
      return val.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    return [];
  }

  String _formatUrl(String rawUrl) {
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }
    final cleanPath = rawUrl.startsWith('/') ? rawUrl : '/$rawUrl';
    return '${AppConfig.baseUrl}$cleanPath';
  }

  Future<void> _uploadFileForCategory(VaultCategoryDef cat) async {
    if (_uploadingCategoryKey != null) return;

    final file = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      allowMultiple: false,
      withData: true,
    );

    if (!mounted || file == null || file.files.isEmpty) return;

    final selected = file.files.single;
    final bytes = selected.bytes;
    final path = selected.path;
    final name = selected.name;

    if (!_isValidDocumentExtension(name)) {
      _showInvalidFileAlert();
      return;
    }

    if ((bytes == null || bytes.isEmpty) && (path == null || path.isEmpty)) {
      _showSnack('Selected file cannot be accessed on this device.');
      return;
    }

    setState(() => _uploadingCategoryKey = cat.key);
    _showSnack('Uploading file for ${cat.label}...');

    try {
      final token = await AuthService.instance.ensureAccessToken();
      final response = await ApiClient.instance.uploadFile(
        filePath: path,
        fileBytes: bytes,
        fileName: name,
        type: 'aadhaar', // Document upload type
        token: token,
      );

      final data = response['data'];
      String? newUrl;
      if (data is Map<String, dynamic> && data['url'] is String) {
        newUrl = data['url'] as String;
      }

      if (newUrl == null || newUrl.isEmpty) {
        throw Exception('Server did not return a valid file URL');
      }

      String fullUrl = newUrl.startsWith('http') ? newUrl : '${AppConfig.baseUrl}$newUrl';

      // Update local & backend profile
      final currentUrls = _getCategoryUrls(cat.key);
      final updatedUrls = [...currentUrls, fullUrl];

      await AuthService.instance.updateProfile({
        cat.key: updatedUrls,
      });

      if (!mounted) return;
      _showSnack('${cat.label} document uploaded successfully!');
      await _loadProfile();
    } catch (e) {
      if (!mounted) return;
      _showSnack('Upload failed: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _uploadingCategoryKey = null);
      }
    }
  }

  Future<void> _deleteFileFromCategory(VaultCategoryDef cat, String targetUrl) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Document'),
        content: Text('Are you sure you want to remove this file from ${cat.label}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final currentUrls = _getCategoryUrls(cat.key);
      final updatedUrls = currentUrls.where((u) => u != targetUrl).toList();

      await AuthService.instance.updateProfile({
        cat.key: updatedUrls,
      });

      if (!mounted) return;
      _showSnack('File removed from ${cat.label}');
      await _loadProfile();
    } catch (e) {
      if (!mounted) return;
      _showSnack('Failed to remove file: ${e.toString()}');
    }
  }

  void _openFileViewer(String rawUrl, String label) {
    final fullUrl = _formatUrl(rawUrl);
    final isImage = rawUrl.toLowerCase().endsWith('.png') ||
        rawUrl.toLowerCase().endsWith('.jpg') ||
        rawUrl.toLowerCase().endsWith('.jpeg') ||
        rawUrl.toLowerCase().endsWith('.webp');

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: const Color(0xFF0F172A),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            if (isImage)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.6,
                ),
                child: SingleChildScrollView(
                  child: Image.network(
                    fullUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Icon(Icons.broken_image, size: 48, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('Failed to load image', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.picture_as_pdf, size: 56, color: Colors.redAccent),
                    const SizedBox(height: 12),
                    const Text(
                      'Document file stored on server',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    SelectableText(
                      fullUrl,
                      style: TextStyle(fontSize: 12, color: Colors.blue.shade700),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.grey.shade50,
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isValidDocumentExtension(String fileName) {
    final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
    return const {'pdf', 'png', 'jpg', 'jpeg', 'webp'}.contains(ext);
  }

  void _showInvalidFileAlert() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange),
            SizedBox(width: 8),
            Text('Invalid File Format'),
          ],
        ),
        content: const Text(
          'Only PDF, PNG, JPG, JPEG, and WebP files are allowed to be uploaded.',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Medical Records Vault',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _loadProfile,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
                        const SizedBox(height: 12),
                        Text(
                          'Failed to load records: $_error',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _loadProfile,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadProfile,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header description card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0EA5E9).withOpacity(0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.folder_shared_outlined,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Digital Vault',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Upload & view lab test reports, prescriptions, X-rays, and medical documents.',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Section Title
                        const Text(
                          'Record Categories',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Vault Cards List
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: kVaultCategories.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final cat = kVaultCategories[index];
                            final urls = _getCategoryUrls(cat.key);
                            final isUploading = _uploadingCategoryKey == cat.key;
                            return _buildCategoryCard(cat, urls, isUploading);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildCategoryCard(
    VaultCategoryDef cat,
    List<String> urls,
    bool isUploading,
  ) {
    final hasFiles = urls.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header of Category Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Icon(cat.icon, size: 20, color: const Color(0xFF0F172A)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    cat.label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: hasFiles ? const Color(0xFFF3E8FF) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${urls.length}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: hasFiles ? const Color(0xFF9333EA) : const Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Content Box (dashed style feel)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFCBD5E1),
                  style: BorderStyle.solid,
                ),
              ),
              child: isUploading
                  ? const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: Column(
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Uploading document...',
                            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    )
                  : !hasFiles
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.insert_drive_file_outlined,
                              size: 32,
                              color: Color(0xFF94A3B8),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'No files uploaded',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF94A3B8),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 10),
                            InkWell(
                              onTap: () => _uploadFileForCategory(cat),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFFCBD5E1)),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.upload_file,
                                      size: 16,
                                      color: Color(0xFF0284C7),
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Upload File',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0284C7),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: urls.map((url) {
                                return _buildFileChip(cat, url);
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () => _uploadFileForCategory(cat),
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('Add File', style: TextStyle(fontSize: 12)),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF0284C7),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            ),
                          ],
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileChip(VaultCategoryDef cat, String url) {
    final fileName = url.split('/').last;
    final isImage = url.toLowerCase().endsWith('.png') ||
        url.toLowerCase().endsWith('.jpg') ||
        url.toLowerCase().endsWith('.jpeg') ||
        url.toLowerCase().endsWith('.webp');

    return InkWell(
      onTap: () => _openFileViewer(url, cat.label),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isImage ? Icons.image : Icons.picture_as_pdf,
              size: 16,
              color: isImage ? const Color(0xFF0284C7) : const Color(0xFFEF4444),
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                fileName,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () => _deleteFileFromCategory(cat, url),
              child: const Icon(
                Icons.close,
                size: 14,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
