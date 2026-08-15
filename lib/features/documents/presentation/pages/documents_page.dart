import 'dart:io';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:oneid/features/documents/presentation/providers/documents_provider.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';
import 'package:oneid/core/providers/connectivity_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:oneid/core/widgets/skeleton_loader.dart';
import 'package:url_launcher/url_launcher.dart';

class DocumentsPage extends ConsumerStatefulWidget {
  const DocumentsPage({super.key});

  @override
  ConsumerState<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends ConsumerState<DocumentsPage> {
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String? _selectedFamilyMemberId;

  bool _isLoading = false;

  Future<void> _handleRefresh() async {
    setState(() {
      _isLoading = true;
    });
    try {
      await ref.read(documentsProvider.notifier).refreshDocuments();
    } catch (e) {
      debugPrint("Refresh failed: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildSkeletonLoader(bool isDark) {
    return ListView.builder(
      itemCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
            ),
          ),
          child: Row(
            children: [
              // Left side icon placeholder
              const SkeletonLoader(width: 48, height: 48, borderRadius: 12),
              const SizedBox(width: AppSpacing.md),
              // Middle title and subtitle placeholders
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLoader(width: 120, height: 16),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonLoader(width: 180, height: 12),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              // Right category label placeholder
              const SkeletonLoader(width: 50, height: 12, borderRadius: 4),
            ],
          ),
        );
      },
    );
  }

  List<String> get _categories => ['All', 'Identity', 'Finance', 'Travel', 'Education', 'Health'];

  IconData _getIconData(String? iconName) {
    switch (iconName) {
      case 'fingerprint':
        return Icons.fingerprint_rounded;
      case 'wallet':
        return Icons.account_balance_wallet_rounded;
      case 'car':
        return Icons.directions_car_rounded;
      case 'school':
        return Icons.school_rounded;
      case 'health':
        return Icons.health_and_safety_rounded;
      case 'travel':
        return Icons.flight_takeoff_rounded;
      default:
        return Icons.badge_rounded;
    }
  }

  void _showDocumentDetails(BuildContext context, Map<String, dynamic> doc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final color = Color(doc['colorValue'] as int? ?? 0xFF5856D6);
        final icon = _getIconData(doc['iconName'] as String?);

        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              Center(
                child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
               // Premium Card/Document/Image Previews
              if ((doc['docType'] ?? 'Card') == 'Card') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color,
                        color.withValues(alpha: 0.7),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      )
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(icon, color: Colors.white, size: 36),
                          Text(
                            doc['category'].toString().toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.huge),
                      Text(
                        doc['title'] ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        doc['subTitle'] ?? '',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        doc['number'] ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if ((doc['docType'] ?? 'Card') == 'Document') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.description_rounded, color: AppColors.primary, size: 36),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doc['title'] ?? 'Document File',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Number: ${doc['number'] ?? 'N/A'}",
                              style: TextStyle(
                                color: isDark ? Colors.white70 : AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Owner: ${doc['holder'] ?? 'N/A'}",
                              style: TextStyle(
                                color: isDark ? Colors.white54 : AppColors.textSecondary.withValues(alpha: 0.8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if ((doc['docType'] ?? 'Card') == 'Image') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.image_rounded, color: AppColors.success, size: 36),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doc['title'] ?? 'Image Copy',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Locker Copy: Scanned Photo",
                              style: TextStyle(
                                color: isDark ? Colors.white70 : AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Owner: ${doc['holder'] ?? 'N/A'}",
                              style: TextStyle(
                                color: isDark ? Colors.white54 : AppColors.textSecondary.withValues(alpha: 0.8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (doc['localFilePath'] != null || doc['cloudFileUrl'] != null) ...[
                const SizedBox(height: AppSpacing.lg),
                const Text(
                  "Attachment Preview",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: AppSpacing.xs),
                Center(
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: isDark ? Colors.white24 : Colors.black12),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: doc['localFilePath'] != null && File(doc['localFilePath'] as String).existsSync()
                          ? Image.file(
                              File(doc['localFilePath'] as String),
                              fit: BoxFit.cover,
                            )
                          : FutureBuilder<String>(
                              future: () async {
                                final uid = ref.read(authProvider).user?.uid;
                                final docId = doc['id'];
                                final isPdf = (doc['localFilePath']?.toString().toLowerCase().endsWith('.pdf') ?? false) ||
                                              (doc['cloudFileUrl']?.toString().toLowerCase().contains('.pdf') ?? false);
                                final extension = isPdf ? 'pdf' : 'jpg';
                                final objectName = 'users/$uid/documents/$docId/file.$extension';
                                return ref.read(b2StorageServiceProvider).getSecureDownloadUrl(objectName);
                              }(),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting) {
                                  return const Center(child: CircularProgressIndicator());
                                }
                                final freshUrl = snapshot.data ?? '';
                                if (freshUrl.isEmpty) {
                                  return const Center(
                                    child: Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey),
                                  );
                                }
                                final isPdf = freshUrl.toLowerCase().contains('.pdf');
                                if (isPdf) {
                                  return const Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.picture_as_pdf_rounded, size: 48, color: AppColors.error),
                                        SizedBox(height: AppSpacing.xs),
                                        Text("Secure PDF Document", style: TextStyle(fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  );
                                }
                                return Image.network(
                                  freshUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => const Center(
                                    child: Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey),
                                  ),
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return const Center(child: CircularProgressIndicator());
                                  },
                                );
                              },
                            )
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              // Metadata
              Text(
                "Document Details",
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const Divider(height: AppSpacing.xl),
              _buildDetailRow("Card Holder", doc['holder'] ?? 'N/A'),
              _buildDetailRow("Document ID / Number", doc['number'] ?? 'N/A'),
              _buildDetailRow("Issue Date", doc['issueDate'] ?? 'N/A'),
              _buildDetailRow("Expiry Date", doc['expiry'] ?? 'N/A'),
              if (doc['notes'] != null && (doc['notes'] as String).isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                const Divider(height: AppSpacing.md),
                const Text("Notes / Remarks", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500, fontSize: 12)),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    doc['notes'] as String,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: isDark ? Colors.white70 : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _deleteConfirmDialog(context, doc['id']);
                      },
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                      label: const Text("Delete Card", style: TextStyle(color: AppColors.error)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showShareQrDialog(context, doc);
                      },
                      icon: const Icon(Icons.qr_code_2_rounded),
                      label: const Text("Share QR"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _downloadDocumentFile(context, doc);
                  },
                  icon: const Icon(Icons.download_rounded, color: AppColors.primary),
                  label: const Text("Download to Device", style: TextStyle(color: AppColors.primary)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              if (doc['expiry'] != null && doc['expiry'] != 'N/A') ...[
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _syncExpiryToCalendar(doc);
                    },
                    icon: const Icon(Icons.calendar_month_rounded, color: AppColors.primary),
                    label: const Text("Sync Expiry to Calendar", style: TextStyle(color: AppColors.primary)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _showEditDocumentForm(context, doc);
                  },
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text("Edit Card Details"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.verified_user_rounded),
                  label: const Text("Verify NFC Connection"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      );
      },
    );
  }

  void _showShareQrDialog(BuildContext context, Map<String, dynamic> doc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String selectedDuration = "10 Mins";
    final durations = ["10 Mins", "1 Hour", "24 Hours", "Unlimited"];

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          int expiresSeconds = 600;
          int? expirationSeconds;
          final now = DateTime.now();
          if (selectedDuration == "10 Mins") {
            expiresSeconds = 600;
            expirationSeconds = now.add(const Duration(minutes: 10)).millisecondsSinceEpoch ~/ 1000;
          } else if (selectedDuration == "1 Hour") {
            expiresSeconds = 3600;
            expirationSeconds = now.add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
          } else if (selectedDuration == "24 Hours") {
            expiresSeconds = 86400;
            expirationSeconds = now.add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000;
          } else if (selectedDuration == "Unlimited") {
            expiresSeconds = 604800; // S3 standard 7 days max limit
            expirationSeconds = null;
          }

          final uid = ref.read(authProvider).user?.uid;
          final docId = doc['id'];
          final isPdf = (doc['localFilePath']?.toString().toLowerCase().endsWith('.pdf') ?? false) ||
                        (doc['cloudFileUrl']?.toString().toLowerCase().contains('.pdf') ?? false);
          final extension = isPdf ? 'pdf' : 'jpg';
          final objectName = 'users/$uid/documents/$docId/file.$extension';
          final b2Storage = ref.read(b2StorageServiceProvider);

          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Secure Share QR",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(dialogContext),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Access Limit:", style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                      DropdownButton<String>(
                        value: selectedDuration,
                        underline: const SizedBox(),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        items: durations.map((d) {
                          return DropdownMenuItem(value: d, child: Text(d, style: const TextStyle(fontSize: 13)));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              selectedDuration = val;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FutureBuilder<String>(
                    future: b2Storage.getSecureDownloadUrl(objectName, expires: expiresSeconds),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          height: 200,
                          width: 200,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      final b2PresignedUrl = snapshot.data ?? '';
                      final String expiresPart = expirationSeconds != null ? "&expiresAt=$expirationSeconds" : "";
                      final String shareUrl = "https://oneid-d6720.firebaseapp.com/shared/doc?id=${doc['id']}&holder=${Uri.encodeComponent(doc['holder'] ?? 'Owner')}&title=${Uri.encodeComponent(doc['title'] ?? 'Document')}&num=${Uri.encodeComponent(doc['number'] ?? 'N/A')}&watermark=true&fileUrl=${Uri.encodeComponent(b2PresignedUrl)}$expiresPart";
                      final String qrImageUrl = "https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=${Uri.encodeComponent(shareUrl)}";

                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Image.network(
                              qrImageUrl,
                              width: 200,
                              height: 200,
                              errorBuilder: (context, error, stackTrace) => const SizedBox(
                                width: 200,
                                height: 200,
                                child: Center(
                                  child: Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const Text(
                            "Scan to view secure card copy",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            selectedDuration == "Unlimited" 
                                ? "Valid for permanent verification. Discouraged for security."
                                : "Will automatically self-destruct after $selectedDuration.",
                            style: const TextStyle(color: Colors.grey, fontSize: 11),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            "Watermarked anti-copy protection active.",
                            style: TextStyle(color: AppColors.success, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                // ignore: deprecated_member_use
                                Share.share("Scan QR Code to access secure copy of ${doc['title']}: $shareUrl");
                              },
                              icon: const Icon(Icons.share_rounded),
                              label: const Text("Share Link Directly"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _downloadDocumentFile(BuildContext context, Map<String, dynamic> doc) async {
    try {
      final String? localPath = doc['localFilePath'] as String?;
      final String? cloudUrl = doc['cloudFileUrl'] as String?;
      
      File? sourceFile;

      if (localPath != null && File(localPath).existsSync()) {
        sourceFile = File(localPath);
      } else if (cloudUrl != null && cloudUrl.isNotEmpty) {
        final uid = ref.read(authProvider).user?.uid;
        final docId = doc['id'];
        final isPdf = (doc['localFilePath']?.toString().toLowerCase().endsWith('.pdf') ?? false) ||
                      (cloudUrl.toLowerCase().contains('.pdf'));
        final extension = isPdf ? 'pdf' : 'jpg';
        final objectName = 'users/$uid/documents/$docId/file.$extension';
        
        final freshUrl = await ref.read(b2StorageServiceProvider).getSecureDownloadUrl(objectName);

        final tempDir = Directory.systemTemp;
        final tempFile = File("${tempDir.path}/temp_${DateTime.now().millisecondsSinceEpoch}_${doc['title'].toString().replaceAll(RegExp(r'\s+'), '_')}.$extension");
        
        final client = HttpClient();
        final request = await client.getUrl(Uri.parse(freshUrl.isNotEmpty ? freshUrl : cloudUrl));
        final response = await request.close();
        if (response.statusCode == 200) {
          final bytes = await response.fold<List<int>>([], (p, e) => p..addAll(e));
          await tempFile.writeAsBytes(bytes);
          sourceFile = tempFile;
        }
      }

      if (sourceFile == null || !sourceFile.existsSync()) {
        throw Exception("No valid document file found to download.");
      }

      Directory? downloadsDir;
      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
        if (!downloadsDir.existsSync()) {
          downloadsDir = Directory('/sdcard/Download');
        }
      } else if (Platform.isWindows) {
        final home = Platform.environment['USERPROFILE'];
        if (home != null) {
          downloadsDir = Directory("$home\\Downloads");
        }
      }

      if (downloadsDir == null || !downloadsDir.existsSync()) {
        throw Exception("Could not locate public Downloads folder.");
      }

      final fileName = "${doc['title'].toString().replaceAll(RegExp(r'[^\w\s\-]'), '_')}_${DateTime.now().millisecondsSinceEpoch}.${sourceFile.path.split('.').last}";
      final destFile = File("${downloadsDir.path}/$fileName");
      
      await sourceFile.copy(destFile.path);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Document saved to Downloads: $fileName"),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to download document: ${e.toString().contains('permission') ? 'Storage permission denied' : 'Something went wrong. Please try again.'}"),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _syncExpiryToCalendar(Map<String, dynamic> doc) async {
    try {
      final title = doc['title'] ?? 'Document';
      final expiryStr = doc['expiry']?.toString();
      if (expiryStr == null || expiryStr == 'N/A' || expiryStr.isEmpty) return;

      final parts = expiryStr.split('/');
      if (parts.length != 3) return;

      final day = parts[0].padLeft(2, '0');
      final month = parts[1].padLeft(2, '0');
      final year = parts[2];

      final calendarDate = "$year$month${day}T090000Z";

      final String calendarUrl = "https://www.google.com/calendar/render"
          "?action=TEMPLATE"
          "&text=${Uri.encodeComponent('ONEID Expiry Alert: $title')}"
          "&dates=$calendarDate/$calendarDate"
          "&details=${Uri.encodeComponent('Reminder from ONEID App: Your secure document \'$title\' is expiring today! Please open ONEID to update or renew it.')}";

      final url = Uri.parse(calendarUrl);
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint("Failed to launch calendar sync link: $e");
    }
  }

  void _showEditDocumentForm(BuildContext context, Map<String, dynamic> doc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: _AddDocumentForm(
              initialDoc: doc,
              onSave: (title, category, filePath, assignedToUid, assignedToName, docNumber, expiryDate, notes, docType) {
                final updatedDoc = {
                  ...doc,
                  'title': title,
                  'category': category,
                  'localFilePath': filePath ?? doc['localFilePath'],
                  'assignedToUid': assignedToUid,
                  'assignedToName': assignedToName,
                  'number': docNumber,
                  'expiry': expiryDate ?? 'N/A',
                  'notes': notes,
                  'docType': docType,
                };

                ref.read(documentsProvider.notifier).updateDocument(doc['id'].toString(), updatedDoc);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Document updated successfully!"),
                    backgroundColor: AppColors.success,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _deleteConfirmDialog(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Document?"),
        content: const Text("Are you sure you want to permanently delete this card from your secure local vault?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(documentsProvider.notifier).deleteDocument(docId);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Document deleted successfully")),
              );
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final allDocuments = ref.watch(documentsProvider);
    final familyAsync = ref.watch(firestoreFamilyProvider);

    // Apply filtering on loaded Hive docs
    final filteredDocuments = allDocuments.where((doc) {
      final matchesCategory = _selectedCategory == 'All' || doc['category'] == _selectedCategory;
      final matchesSearch = (doc['title'] ?? '').toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (doc['subTitle'] ?? '').toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (doc['number'] ?? '').toString().toLowerCase().contains(_searchQuery.toLowerCase());
      
      bool matchesFamily = true;
      if (_selectedFamilyMemberId == 'self') {
        matchesFamily = doc['assignedToUid'] == null;
      } else if (_selectedFamilyMemberId != null) {
        matchesFamily = doc['assignedToUid'] == _selectedFamilyMemberId;
      }
      
      return matchesCategory && matchesSearch && matchesFamily;
    }).toList();

    final isOffline = ref.watch(isOfflineProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.screen, AppSpacing.screen, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isOffline) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_off_rounded, color: AppColors.warning, size: 18),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          "Offline Mode • Local Vault Cache",
                          style: TextStyle(
                            color: isDark ? Colors.orangeAccent : AppColors.warning,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Vault",
                        style: theme.textTheme.displayLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          fontSize: 32,
                          letterSpacing: -1.0,
                        ),
                      ),
                      Text(
                        "Your secure credential safe",
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                                )
                              : const Icon(Icons.refresh_rounded, color: AppColors.primary, size: 24),
                          onPressed: _isLoading ? null : _handleRefresh,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.add_rounded, color: AppColors.primary, size: 28),
                          onPressed: () {
                            _showAddDocumentOptions(context);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // Search Bar
              TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: "Search documents...",
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: isDark ? AppColors.darkSurface : AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Horizontal Categories
              SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final isSelected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        onSelected: (val) {
                          if (val) {
                            setState(() => _selectedCategory = cat);
                          }
                        },
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
                          fontWeight: FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Family Member Filter Chips
              familyAsync.when(
                data: (members) {
                  if (members.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: AppSpacing.sm),
                              child: ChoiceChip(
                                label: const Text("All Family"),
                                selected: _selectedFamilyMemberId == null,
                                onSelected: (val) {
                                  if (val) setState(() => _selectedFamilyMemberId = null);
                                },
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: _selectedFamilyMemberId == null ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
                                  fontWeight: FontWeight.w600,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(right: AppSpacing.sm),
                              child: ChoiceChip(
                                label: const Text("My Docs"),
                                selected: _selectedFamilyMemberId == 'self',
                                onSelected: (val) {
                                  if (val) setState(() => _selectedFamilyMemberId = 'self');
                                },
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: _selectedFamilyMemberId == 'self' ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
                                  fontWeight: FontWeight.w600,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                            ...members.map((member) {
                              final memberId = member['id']?.toString() ?? member['linkedUid']?.toString() ?? '';
                              if (memberId.isEmpty) return const SizedBox.shrink();
                              final isSelected = _selectedFamilyMemberId == memberId;
                              return Padding(
                                padding: const EdgeInsets.only(right: AppSpacing.sm),
                                child: ChoiceChip(
                                  label: Text("${member['name']}'s Docs"),
                                  selected: isSelected,
                                  onSelected: (val) {
                                    if (val) setState(() => _selectedFamilyMemberId = memberId);
                                  },
                                  selectedColor: AppColors.primary,
                                  labelStyle: TextStyle(
                                    color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
                                    fontWeight: FontWeight.w600,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (err, stack) => const SizedBox.shrink(),
              ),
              const SizedBox(height: AppSpacing.lg),

              Expanded(
                child: _isLoading
                    ? _buildSkeletonLoader(isDark)
                    : (filteredDocuments.isEmpty
                        ? Center(
                            child: Text(
                              "No documents found matching filters",
                              style: TextStyle(color: theme.hintColor),
                            ),
                          )
                        : ListView.builder(
                            itemCount: filteredDocuments.length,
                            physics: const BouncingScrollPhysics(),
                            itemBuilder: (context, index) {
                              final doc = filteredDocuments[index];
                              final color = Color(doc['colorValue'] as int? ?? 0xFF5856D6);
                              final icon = _getIconData(doc['iconName'] as String?);

                              return Card(
                                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                                color: isDark ? AppColors.darkSurface : Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                    color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                                  ),
                                ),
                                child: ListTile(
                                  leading: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(icon, color: color),
                                  ),
                                  title: Text(
                                    doc['title'] ?? '',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    "${doc['subTitle'] ?? ''}${doc['assignedToName'] != null ? ' • Assigned to ${doc['assignedToName']}' : ''}",
                                  ),
                                  trailing: Text(
                                    doc['category'] ?? '',
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  onTap: () => _showDocumentDetails(context, doc),
                                ),
                              );
                            },
                          )),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddDocumentOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: _AddDocumentForm(onSave: (title, category, filePath, assignedToUid, assignedToName, docNumber, expiryDate, notes, docType) {
              final docId = DateTime.now().millisecondsSinceEpoch.toString();
              final isPdf = filePath?.toLowerCase().endsWith('.pdf') ?? false;

              final userProfile = ref.read(userProfileProvider).value;
              final profileData = userProfile?.data() as Map<String, dynamic>?;
              final currentUserName = profileData?['name'] ?? profileData?['fullName'] ?? "User Profile";

              int colorVal = 0xFF007AFF; // Default to AppColors.primary (System Blue)
              if (category == 'Finance') {
                colorVal = 0xFF34C759;
              } else if (category == 'Travel') {
                colorVal = 0xFF30B0C7;
              } else if (category == 'Identity') {
                colorVal = 0xFF5856D6;
              } else if (category == 'Health') {
                colorVal = 0xFFFF2D55;
              } else if (category == 'Education') {
                colorVal = 0xFFFF9500;
              }

              String iconName = 'badge';
              if (category == 'Finance') {
                iconName = 'wallet';
              } else if (category == 'Travel') {
                iconName = 'car';
              } else if (category == 'Identity') {
                iconName = 'fingerprint';
              } else if (category == 'Health') {
                iconName = 'health';
              }

              final doc = {
                'id': docId,
                'title': title,
                'subTitle': filePath != null ? filePath.split(Platform.isWindows ? '\\' : '/').last : 'Manual Entry',
                'number': (docNumber != null && docNumber.trim().isNotEmpty) ? docNumber.trim() : 'N/A',
                'category': category,
                'colorValue': colorVal,
                'iconName': iconName,
                'holder': assignedToName ?? currentUserName,
                'expiry': expiryDate ?? 'N/A',
                'issueDate': 'Today',
                'assignedToUid': assignedToUid,
                'assignedToName': assignedToName,
                'notes': notes,
                'docType': docType,
              };

              ref.read(documentsProvider.notifier).addDocument(
                doc,
                localFilePath: filePath,
                fileType: isPdf ? 'pdf' : 'image',
              );

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("$title saved to Vault successfully!"),
                  backgroundColor: AppColors.success,
                ),
              );
            }),
          ),
        );
      },
    );
  }
}

class _AddDocumentForm extends ConsumerStatefulWidget {
  final Map<String, dynamic>? initialDoc;
  final Function(
    String title,
    String category,
    String? filePath,
    String? assignedToUid,
    String? assignedToName,
    String? docNumber,
    String? expiryDate,
    String? notes,
    String docType,
  ) onSave;

  const _AddDocumentForm({required this.onSave, this.initialDoc});

  @override
  ConsumerState<_AddDocumentForm> createState() => _AddDocumentFormState();
}

class _AddDocumentFormState extends ConsumerState<_AddDocumentForm> {
  final _formKey = GlobalKey<FormState>();
  String _title = '';
  String _docNumber = '';
  String _selectedCategory = 'Identity';
  String _customCategory = '';
  String? _filePath;
  String? _selectedMemberId;
  String? _selectedMemberName;
  bool _hasExpiryDate = false;
  String? _expiryDate;
  String _notes = '';
  String _selectedDocType = 'Card';

  final List<String> _categories = ['Identity', 'Finance', 'Travel', 'Education', 'Health', 'Other'];

  @override
  void initState() {
    super.initState();
    if (widget.initialDoc != null) {
      final doc = widget.initialDoc!;
      _title = doc['title'] ?? '';
      _docNumber = doc['number'] ?? '';
      _selectedCategory = doc['category'] ?? 'Identity';
      if (!_categories.contains(_selectedCategory)) {
        _customCategory = _selectedCategory;
        _selectedCategory = 'Other';
      }
      _filePath = doc['localFilePath'];
      _selectedMemberId = doc['assignedToUid'];
      _selectedMemberName = doc['assignedToName'];
      _expiryDate = doc['expiry'] == 'N/A' ? null : doc['expiry'];
      _hasExpiryDate = _expiryDate != null && _expiryDate!.isNotEmpty;
      _notes = doc['notes'] ?? '';
      _selectedDocType = doc['docType'] ?? 'Card';
    }
  }

  Future<void> _pickFile() async {
    try {
      final result = await fp.FilePicker.pickFiles(
        type: fp.FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (result != null && result.files.single.path != null) {
        final path = result.files.single.path!;
        final file = File(path);
        if (path.toLowerCase().endsWith('.pdf')) {
          final size = file.lengthSync();
          if (size > 3 * 1024 * 1024) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("PDF exceeds 3MB size limit."),
                  backgroundColor: AppColors.error,
                ),
              );
            }
            return;
          }
        }
        setState(() {
          _filePath = path;
        });
      }
    } catch (e) {
      debugPrint("File picking failed: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final familyAsync = ref.watch(firestoreFamilyProvider);

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.initialDoc != null ? "Edit Document Details" : "Add New Document",
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            initialValue: _title,
            decoration: InputDecoration(
              labelText: "Document Title",
              hintText: "e.g., Aadhaar Card, Driving License",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return "Please enter a document title";
              }
              return null;
            },
            onSaved: (value) => _title = value ?? '',
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            initialValue: _docNumber,
            decoration: InputDecoration(
              labelText: "Document Number (Optional)",
              hintText: "e.g., Aadhaar No, License No, Policy No",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onSaved: (value) => _docNumber = value ?? '',
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: _selectedDocType,
            decoration: InputDecoration(
              labelText: "Locker Type",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            items: ['Card', 'Document', 'Image'].map((type) {
              return DropdownMenuItem(
                value: type,
                child: Text(type),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedDocType = val);
              }
            },
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            decoration: InputDecoration(
              labelText: "Category",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            items: _categories.map((cat) {
              return DropdownMenuItem(
                value: cat,
                child: Text(cat),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedCategory = val);
              }
            },
          ),
          if (_selectedCategory == 'Other') ...[
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              decoration: InputDecoration(
                labelText: "Custom Category Name",
                hintText: "e.g., Business, Utilities, Subscriptions",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              validator: (value) {
                if (_selectedCategory == 'Other' && (value == null || value.trim().isEmpty)) {
                  return "Please enter a custom category name";
                }
                return null;
              },
              onSaved: (value) => _customCategory = value ?? '',
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          SwitchListTile.adaptive(
            title: const Text("Has Expiry Date?", style: TextStyle(fontWeight: FontWeight.w500)),
            value: _hasExpiryDate,
            activeTrackColor: AppColors.primary,
            contentPadding: EdgeInsets.zero,
            onChanged: (val) {
              setState(() {
                _hasExpiryDate = val;
                if (!val) {
                  _expiryDate = null;
                }
              });
            },
          ),
          if (_hasExpiryDate) ...[
            const SizedBox(height: AppSpacing.xs),
            GestureDetector(
              onTap: () async {
                final DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now().add(const Duration(days: 365)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() {
                    _expiryDate = "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
                  });
                }
              },
              child: AbsorbPointer(
                child: TextFormField(
                  decoration: InputDecoration(
                    labelText: "Expiry Date",
                    hintText: "DD/MM/YYYY",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    suffixIcon: const Icon(Icons.calendar_today_rounded, color: AppColors.primary),
                  ),
                  controller: TextEditingController(text: _expiryDate),
                  validator: (value) {
                    if (_hasExpiryDate && (value == null || value.isEmpty)) {
                      return 'Please select an Expiry Date';
                    }
                    return null;
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            initialValue: _notes,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: "Notes / Remarks (Optional)",
              hintText: "Add any extra details, locker keys, password hints...",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onSaved: (value) => _notes = value ?? '',
          ),
          familyAsync.when(
            data: (members) {
              if (members.isEmpty) return const SizedBox.shrink();
              return Column(
                children: [
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedMemberId,
                    decoration: InputDecoration(
                      labelText: "Assign to Family Member",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text("Self"),
                      ),
                      ...members.map((member) {
                        final memberId = member['id']?.toString() ?? member['linkedUid']?.toString() ?? '';
                        return DropdownMenuItem(
                          value: memberId,
                          child: Text("${member['name']} (${member['relation']})"),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      setState(() {
                        _selectedMemberId = val;
                        if (val == null) {
                          _selectedMemberName = null;
                        } else {
                          final match = members.firstWhere(
                            (m) => (m['id']?.toString() ?? m['linkedUid']?.toString()) == val,
                            orElse: () => <String, dynamic>{},
                          );
                          _selectedMemberName = match['name']?.toString();
                        }
                      });
                    },
                  ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (err, stack) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  _filePath == null
                      ? "No file selected (Image or PDF <= 3MB)"
                      : "Selected: ${_filePath!.split(Platform.isWindows ? '\\' : '/').last}",
                  style: TextStyle(
                    color: isDark ? Colors.white70 : AppColors.textSecondary,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ElevatedButton.icon(
                onPressed: _pickFile,
                icon: const Icon(Icons.attach_file_rounded, size: 18),
                label: const Text("Pick"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  foregroundColor: AppColors.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          ElevatedButton(
            onPressed: () {
              if (_formKey.currentState?.validate() ?? false) {
                _formKey.currentState?.save();
                final categoryToSave = _selectedCategory == 'Other' ? (_customCategory.isNotEmpty ? _customCategory : 'Other') : _selectedCategory;
                widget.onSave(_title, categoryToSave, _filePath, _selectedMemberId, _selectedMemberName, _docNumber, _expiryDate, _notes, _selectedDocType);
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text("Save to Vault"),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}
