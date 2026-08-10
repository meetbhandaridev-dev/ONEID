import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:oneid/features/documents/presentation/providers/documents_provider.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';

class ScannerPage extends ConsumerStatefulWidget {
  const ScannerPage({super.key});

  @override
  ConsumerState<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends ConsumerState<ScannerPage> {
  bool _isScanning = false;
  String _selectedScanType = 'Aadhaar';
  final TextRecognizer _textRecognizer = TextRecognizer();
  late DocumentScanner _documentScanner;

  @override
  void initState() {
    super.initState();
    _documentScanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormat: DocumentFormat.jpeg,
        mode: ScannerMode.filter, // Cleans shadows and enhances text
        isGalleryImport: true,
        pageLimit: 1,
      ),
    );
  }

  @override
  void dispose() {
    _documentScanner.close();
    _textRecognizer.close();
    super.dispose();
  }

  Future<void> _startScanner() async {
    if (_isScanning) return;

    try {
      setState(() {
        _isScanning = true;
      });

      final DocumentScanningResult result = await _documentScanner.scanDocument();
      
      setState(() {
        _isScanning = false;
      });

      if (result.images.isNotEmpty) {
        final String imagePath = result.images.first;
        await _processScannedImage(imagePath);
      }
    } catch (e) {
      setState(() {
        _isScanning = false;
      });
      debugPrint("Document scanner native error: $e");
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('cancel') || errStr.contains('user') || errStr.contains('back') || errStr.contains('failed to scan') || errStr.contains('result_canceled')) {
        return;
      }
      _showSimulationSelector();
    }
  }

  String _extractNameFromText(String text, String? docType) {
    final lines = text.split('\n').map((line) => line.trim()).toList();
    final nameCleanRegex = RegExp(r'[^a-zA-Z\s]');

    final isAadhaarText = docType == 'Aadhaar' || text.toUpperCase().contains("भारत सरकार") || text.toUpperCase().contains("GOVERNMENT OF INDIA");

    if (isAadhaarText) {
      int dobIndex = -1;
      for (int i = 0; i < lines.length; i++) {
        final upperLine = lines[i].toUpperCase();
        if (upperLine.contains("DOB") || upperLine.contains("BIRTH") || upperLine.contains("TARIKH") || upperLine.contains("तारीख") || upperLine.contains("तारीख़")) {
          dobIndex = i;
          break;
        }
      }

      if (dobIndex != -1) {
        for (int i = dobIndex - 1; i >= 0; i--) {
          final line = lines[i];
          final cleaned = line.replaceAll(nameCleanRegex, '').replaceAll(RegExp(r'\s+'), ' ').trim();
          final words = cleaned.split(' ');

          if (words.length >= 2 && cleaned.length >= 5 && cleaned.length <= 25) {
            final upperClean = cleaned.toUpperCase();
            if (!upperClean.contains("ISSUED") && !upperClean.contains("AADHAAR") && !upperClean.contains("GOVT") && !upperClean.contains("INDIA") && !upperClean.contains("GOVERNMENT")) {
              return cleaned;
            }
          }
        }
      }
    }

    for (var line in lines) {
      final upperLine = line.toUpperCase();
      if (upperLine.contains("NAME:") || upperLine.contains("NAME ")) {
        final parts = line.split(RegExp(r'NAME:?', caseSensitive: false));
        if (parts.length > 1 && parts[1].trim().isNotEmpty) {
          final candidate = parts[1].replaceAll(nameCleanRegex, '').trim();
          if (candidate.split(' ').length >= 2) return candidate;
        }
      }
      if (upperLine.contains("ELECTOR'S NAME") || upperLine.contains("ELECTORS NAME")) {
        final parts = line.split(RegExp(r"NAME:?", caseSensitive: false));
        if (parts.length > 1 && parts[1].trim().isNotEmpty) {
          final candidate = parts[1].replaceAll(nameCleanRegex, '').trim();
          if (candidate.split(' ').length >= 2) return candidate;
        }
      }
      if (upperLine.contains("OWNER NAME") || upperLine.contains("OWNER'S NAME")) {
        final parts = line.split(RegExp(r"NAME:?", caseSensitive: false));
        if (parts.length > 1 && parts[1].trim().isNotEmpty) {
          final candidate = parts[1].replaceAll(nameCleanRegex, '').trim();
          if (candidate.split(' ').length >= 2) return candidate;
        }
      }
    }

    final excludedKeywords = [
      'INCOME', 'TAX', 'DEPARTMENT', 'GOVT', 'INDIA', 'GOVERNMENT', 'STATE', 'ROAD', 'TRANSPORT', 
      'MINISTRY', 'LICENCE', 'NUMBER', 'CARD', 'FATHER', 'MOTHER', 'BIRTH', 'DOB', 'DATE', 'YEAR', 
      'MALE', 'FEMALE', 'ADDRESS', 'UNION', 'REGISTRATION', 'PASSPORT', 'VOTER', 'ELECTION', 'COMMISSION',
      'PERMANENT', 'ACCOUNT', 'INDORE', 'DELHI', 'MUMBAI', 'BHOPAL', 'GENDER', 'SIGNATURE', 'HOLDER'
    ];

    for (var line in lines) {
      final cleanedLine = line.replaceAll(nameCleanRegex, '').replaceAll(RegExp(r'\s+'), ' ').trim();
      if (cleanedLine.isEmpty) continue;

      final words = cleanedLine.split(' ');
      if (words.length >= 2 && cleanedLine.length >= 5 && cleanedLine.length <= 25) {
        bool isExcluded = false;
        for (var word in words) {
          if (excludedKeywords.contains(word.toUpperCase())) {
            isExcluded = true;
            break;
          }
        }
        if (!isExcluded) {
          return cleanedLine;
        }
      }
    }

    return "CARD HOLDER";
  }

  String _extractYOBFromText(String text) {
    final lines = text.split('\n').map((line) => line.trim()).toList();
    for (var line in lines) {
      final upperLine = line.toUpperCase();
      if (upperLine.contains("DOB") || upperLine.contains("BIRTH") || upperLine.contains("TARIKH") || upperLine.contains("तारीख") || upperLine.contains("तारीख़") || upperLine.contains("YEAR")) {
        final dateRegex = RegExp(r'\b\d{2}/\d{2}/\d{4}\b|\b\d{4}\b');
        final match = dateRegex.firstMatch(line);
        if (match != null) {
          final matchedVal = match.group(0)!;
          if (matchedVal.contains('/')) {
            return matchedVal.substring(matchedVal.length - 4);
          } else {
            return matchedVal;
          }
        }
      }
    }
    return "1995";
  }

  String _extractGenderFromText(String text) {
    final upperText = text.toUpperCase();
    if (upperText.contains("FEMALE") || upperText.contains("महिला")) {
      return "Female";
    }
    if (upperText.contains("MALE") || upperText.contains("पुरुष")) {
      return "Male";
    }
    return "Male";
  }

  Future<void> _processScannedImage(String imagePath) async {
    try {
      setState(() {
        _isScanning = true;
      });

      final inputImage = InputImage.fromFilePath(imagePath);
      final recognizedText = await _textRecognizer.processImage(inputImage);
      
      if (!mounted) return;
      
      final text = recognizedText.text;

      String? verifiedIdNumber;
      String? detectedDocType;

      // 1. Check PAN
      final panRegex = RegExp(r'\b[A-Z]{5}[0-9]{4}[A-Z]\b', caseSensitive: true);
      final panMatch = panRegex.firstMatch(text.toUpperCase());
      if (panMatch != null) {
        verifiedIdNumber = panMatch.group(0);
        detectedDocType = 'PAN';
      }

      // 2. Check Driving License
      if (verifiedIdNumber == null) {
        final dlRegex = RegExp(r'\b[A-Z]{2}[-\s]?[0-9]{2}[-\s]?[0-9]{11}\b', caseSensitive: false);
        final dlMatch = dlRegex.firstMatch(text);
        if (dlMatch != null) {
          verifiedIdNumber = dlMatch.group(0);
          detectedDocType = 'Driving License';
        }
      }

      // 3. Check Passport
      if (verifiedIdNumber == null) {
        final passportRegex = RegExp(r'\b[A-Z][0-9]{7}\b', caseSensitive: true);
        final passportMatch = passportRegex.firstMatch(text.toUpperCase());
        if (passportMatch != null) {
          verifiedIdNumber = passportMatch.group(0);
          detectedDocType = 'Passport';
        }
      }

      // 4. Check Voter ID
      if (verifiedIdNumber == null) {
        final voterRegex = RegExp(r'\b[A-Z]{3}[0-9]{7}\b', caseSensitive: true);
        final voterMatch = voterRegex.firstMatch(text.toUpperCase());
        if (voterMatch != null) {
          verifiedIdNumber = voterMatch.group(0);
          detectedDocType = 'Voter ID';
        }
      }

      // 5. Check Vehicle RC
      if (verifiedIdNumber == null) {
        final rcRegex = RegExp(r'\b[A-Z]{2}[0-9]{2}[A-Z]{1,2}[0-9]{4}\b', caseSensitive: true);
        final rcMatch = rcRegex.firstMatch(text.toUpperCase());
        if (rcMatch != null) {
          verifiedIdNumber = rcMatch.group(0);
          detectedDocType = 'Vehicle RC';
        }
      }

      // 6. Check Aadhaar
      if (verifiedIdNumber == null) {
        final aadhaarRegex = RegExp(r'\b\d{4}\s\d{4}\s\d{4}\b|\b\d{12}\b');
        final aadhaarMatch = aadhaarRegex.firstMatch(text);
        if (aadhaarMatch != null) {
          verifiedIdNumber = aadhaarMatch.group(0);
          detectedDocType = 'Aadhaar';
        }
      }

      setState(() {
        _isScanning = false;
        if (detectedDocType != null) {
          _selectedScanType = detectedDocType;
        }
      });

      if (verifiedIdNumber == null) {
        _showVerificationFailedDialog(XFile(imagePath));
      } else {
        final extractedName = _extractNameFromText(text, detectedDocType);
        final extractedYOB = _extractYOBFromText(text);
        final extractedGender = _extractGenderFromText(text);
        _showScanResults(imagePath, verifiedIdNumber, extractedName, extractedYOB, extractedGender);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
        debugPrint("OCR error: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("OCR processing failed: $e"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _showSimulationSelector() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text(
                  "Select Simulated Document Type",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.fingerprint_rounded, color: AppColors.primary),
                title: const Text("Aadhaar Card"),
                onTap: () {
                  Navigator.pop(context);
                  _simulateScan('Aadhaar');
                },
              ),
              ListTile(
                leading: const Icon(Icons.wallet_rounded, color: AppColors.primary),
                title: const Text("PAN Card"),
                onTap: () {
                  Navigator.pop(context);
                  _simulateScan('PAN');
                },
              ),
              ListTile(
                leading: const Icon(Icons.directions_car_rounded, color: AppColors.primary),
                title: const Text("Driving License"),
                onTap: () {
                  Navigator.pop(context);
                  _simulateScan('Driving License');
                },
              ),
              ListTile(
                leading: const Icon(Icons.flight_takeoff_rounded, color: AppColors.primary),
                title: const Text("Passport"),
                onTap: () {
                  Navigator.pop(context);
                  _simulateScan('Passport');
                },
              ),
              ListTile(
                leading: const Icon(Icons.badge_rounded, color: AppColors.primary),
                title: const Text("Voter ID Card"),
                onTap: () {
                  Navigator.pop(context);
                  _simulateScan('Voter ID');
                },
              ),
              ListTile(
                leading: const Icon(Icons.car_crash_rounded, color: AppColors.primary),
                title: const Text("Vehicle RC"),
                onTap: () {
                  Navigator.pop(context);
                  _simulateScan('Vehicle RC');
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note_rounded, color: AppColors.primary),
                title: const Text("Custom / Enter Manually"),
                onTap: () {
                  Navigator.pop(context);
                  _showManualEntryForm();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _simulateScan(String type) {
    setState(() {
      _isScanning = true;
    });
    Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _selectedScanType = type;
      });
      final fallbackNum = type == 'PAN'
          ? 'ABCDE1234F'
          : type == 'Driving License'
              ? 'DL-1420220034567'
              : type == 'Passport'
                  ? 'Z1234567'
                  : type == 'Voter ID'
                      ? 'ABC1234567'
                      : type == 'Vehicle RC'
                          ? 'DL3CA1234'
                          : '1234 5678 9012';
      _showScanResults(null, fallbackNum);
    });
  }

  void _showVerificationFailedDialog([XFile? capturedFile]) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
              const SizedBox(width: AppSpacing.sm),
              const Text("Verification Failed"),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "We could not detect any valid document type (Aadhaar, PAN, DL, Passport, Voter ID, RC) in the captured photo.",
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                "Please make sure:\n"
                "• The card is inside the bounding frame.\n"
                "• There is enough light on the card.\n"
                "• The text on the card is clear and readable.",
                style: TextStyle(fontSize: 13, height: 1.4, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Try Again"),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showManualEntryForm(imagePath: capturedFile?.path);
              },
              child: const Text("Enter Manually"),
            ),
          ],
        );
      },
    );
  }

  void _showManualEntryForm({String? imagePath}) {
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
            child: _AddDocumentForm(onSave: (title, category, filePath, docNumber, expiryDate, notes) {
              final docId = DateTime.now().millisecondsSinceEpoch.toString();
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
                'subTitle': 'Manual Scanning Fallback',
                'number': (docNumber != null && docNumber.trim().isNotEmpty) ? docNumber.trim() : 'N/A',
                'category': category,
                'colorValue': colorVal,
                'iconName': iconName,
                'holder': currentUserName,
                'expiry': expiryDate ?? 'N/A',
                'issueDate': 'Today',
                'notes': notes,
              };

              ref.read(documentsProvider.notifier).addDocument(
                doc,
                localFilePath: filePath,
                fileType: 'image',
              );

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("$title saved to Vault successfully!"),
                  backgroundColor: AppColors.success,
                ),
              );
            }, initialImagePath: imagePath),
          ),
        );
      },
    );
  }

  void _showScanResults([String? imagePath, String? verifiedIdNumber, String? extractedName, String? extractedYOB, String? extractedGender]) {
    final displayId = verifiedIdNumber ?? (
      _selectedScanType == 'PAN' 
          ? 'ABCDE1234F' 
          : _selectedScanType == 'Driving License' 
              ? 'DL-1420220034567' 
              : 'XXXX XXXX 8921'
    );
    final initialName = (extractedName == null || extractedName == 'CARD HOLDER' || extractedName == 'Rahul Sharma') 
        ? '' 
        : extractedName;

    final titleController = TextEditingController(text: _selectedScanType == 'Vehicle RC' ? 'Vehicle RC' : '$_selectedScanType Card');
    final numberController = TextEditingController(text: displayId);
    final notesController = TextEditingController();
    bool hasExpiry = _selectedScanType == 'Driving License' || _selectedScanType == 'Passport';
    String? expiryDateStr = _selectedScanType == 'Driving License' 
        ? '15/09/2035' 
        : (_selectedScanType == 'Passport' ? '14/08/2034' : null);
    String selectedCategory = _selectedScanType == 'PAN' 
        ? 'Finance' 
        : (_selectedScanType == 'Driving License' || _selectedScanType == 'Passport' || _selectedScanType == 'Vehicle RC' ? 'Travel' : 'Identity');
    String customCategory = '';

    final List<String> categoriesList = ['Identity', 'Finance', 'Travel', 'Education', 'Health', 'Other'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                ),
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      if (imagePath != null) ...[
                        Center(
                          child: Container(
                            height: 120,
                            width: 200,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: isDark ? Colors.white24 : Colors.black12, width: 2),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.file(
                                File(imagePath),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      Row(
                        children: [
                          const Icon(Icons.verified_rounded, color: AppColors.success, size: 28),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            "OCR Extraction Verified",
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        "Verify and adjust the details before saving to your secure vault.",
                        style: TextStyle(
                          color: isDark ? Colors.white70 : AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const Divider(height: AppSpacing.xl),
                      
                      TextFormField(
                        controller: titleController,
                        decoration: InputDecoration(
                          labelText: "Document Title",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: numberController,
                        decoration: InputDecoration(
                          labelText: "Document Number (Optional)",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        initialValue: selectedCategory,
                        decoration: InputDecoration(
                          labelText: "Category",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        items: categoriesList.map((cat) {
                          return DropdownMenuItem(value: cat, child: Text(cat));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() {
                              selectedCategory = val;
                            });
                          }
                        },
                      ),
                      if (selectedCategory == 'Other') ...[
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          decoration: InputDecoration(
                            labelText: "Custom Category Name",
                            hintText: "e.g., Business, Utilities",
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onChanged: (val) {
                            customCategory = val;
                          },
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      SwitchListTile.adaptive(
                        title: const Text("Has Expiry Date?", style: TextStyle(fontWeight: FontWeight.w500)),
                        value: hasExpiry,
                        activeTrackColor: AppColors.primary,
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) {
                          setModalState(() {
                            hasExpiry = val;
                            if (!val) {
                              expiryDateStr = null;
                            }
                          });
                        },
                      ),
                      if (hasExpiry) ...[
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
                              setModalState(() {
                                expiryDateStr = "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
                              });
                            }
                          },
                          child: AbsorbPointer(
                            child: TextFormField(
                              decoration: InputDecoration(
                                labelText: "Expiry Date",
                                hintText: "DD/MM/YYYY",
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                                suffixIcon: const Icon(Icons.calendar_today_rounded, color: AppColors.primary),
                              ),
                              controller: TextEditingController(text: expiryDateStr),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: notesController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: "Notes / Remarks (Optional)",
                          hintText: "Locker keys, password reminders...",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text("Retake"),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                final id = DateTime.now().millisecondsSinceEpoch.toString();
                                final userProfile = ref.read(userProfileProvider).value;
                                final profileData = userProfile?.data() as Map<String, dynamic>?;
                                final currentUserName = profileData?['name'] ?? profileData?['fullName'] ?? "User Profile";
                                final holderName = initialName.isNotEmpty ? initialName : currentUserName;

                                final categoryToSave = selectedCategory == 'Other' ? (customCategory.isNotEmpty ? customCategory : 'Other') : selectedCategory;

                                int colorVal = 0xFF007AFF; // Default to AppColors.primary (System Blue)
                                if (categoryToSave == 'Finance') {
                                  colorVal = 0xFF34C759;
                                } else if (categoryToSave == 'Travel') {
                                  colorVal = 0xFF30B0C7;
                                } else if (categoryToSave == 'Identity') {
                                  colorVal = 0xFF5856D6;
                                } else if (categoryToSave == 'Health') {
                                  colorVal = 0xFFFF2D55;
                                } else if (categoryToSave == 'Education') {
                                  colorVal = 0xFFFF9500;
                                }

                                String iconName = 'badge';
                                if (categoryToSave == 'Finance') {
                                  iconName = 'wallet';
                                } else if (categoryToSave == 'Travel') {
                                  iconName = 'car';
                                } else if (categoryToSave == 'Identity') {
                                  iconName = 'fingerprint';
                                } else if (categoryToSave == 'Health') {
                                  iconName = 'health';
                                }

                                final doc = {
                                  'id': id,
                                  'title': titleController.text.trim(),
                                  'subTitle': _selectedScanType,
                                  'number': numberController.text.trim().isNotEmpty ? numberController.text.trim() : 'N/A',
                                  'category': categoryToSave,
                                  'colorValue': colorVal,
                                  'iconName': iconName,
                                  'holder': holderName,
                                  'expiry': expiryDateStr ?? 'N/A',
                                  'issueDate': 'Today',
                                  'notes': notesController.text.trim(),
                                };

                                // Save to both Hive and Firestore
                                ref.read(documentsProvider.notifier).addDocument(
                                  doc,
                                  localFilePath: imagePath,
                                  fileType: 'image',
                                );

                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text("${titleController.text.trim()} saved to Vault successfully!"),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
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
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "ID Scanner",
                style: theme.textTheme.displayLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 32,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                "Scan any official ID. The scanner automatically detects boundaries, crops edges, and extracts text.",
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.huge),

              // Visual scanner card
              Expanded(
                child: Center(
                  child: Container(
                    width: double.infinity,
                    constraints: BoxConstraints(maxHeight: size.height * 0.35),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : AppColors.surface,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.05),
                          blurRadius: 32,
                          offset: const Offset(0, 16),
                        )
                      ],
                    ),
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.document_scanner_rounded,
                            color: AppColors.primary,
                            size: 40,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          _isScanning ? "Scanner Active" : "Ready to Scan",
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _isScanning
                              ? "Please follow on-screen instructions."
                              : "Click the scan button below to start.",
                          style: TextStyle(
                            color: isDark ? Colors.white54 : AppColors.textSecondary,
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.huge),

              // Scan Action Button
              ElevatedButton.icon(
                onPressed: _startScanner,
                icon: _isScanning
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.qr_code_scanner_rounded),
                label: Text(_isScanning ? "Processing..." : "Scan ID Document"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddDocumentForm extends StatefulWidget {
  final Function(
    String title,
    String category,
    String? filePath,
    String? docNumber,
    String? expiryDate,
    String? notes,
  ) onSave;
  final String? initialImagePath;

  const _AddDocumentForm({required this.onSave, this.initialImagePath});

  @override
  State<_AddDocumentForm> createState() => _AddDocumentFormState();
}

class _AddDocumentFormState extends State<_AddDocumentForm> {
  final _formKey = GlobalKey<FormState>();
  String _title = '';
  String _docNumber = '';
  String _selectedCategory = 'Identity';
  String _customCategory = '';
  late String? _filePath;
  bool _hasExpiryDate = false;
  String? _expiryDate;
  String _notes = '';

  final List<String> _categories = ['Identity', 'Finance', 'Travel', 'Education', 'Health', 'Other'];

  @override
  void initState() {
    super.initState();
    _filePath = widget.initialImagePath;
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Text(
            "Enter Document Details",
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            decoration: InputDecoration(
              labelText: "Document Title",
              hintText: "e.g., College ID, PAN Card, Voter ID",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return "Please enter a title";
              }
              return null;
            },
            onSaved: (value) => _title = value ?? '',
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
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
          const SizedBox(height: AppSpacing.xl),
          ElevatedButton(
            onPressed: () {
              if (_formKey.currentState?.validate() ?? false) {
                _formKey.currentState?.save();
                final categoryToSave = _selectedCategory == 'Other' ? (_customCategory.isNotEmpty ? _customCategory : 'Other') : _selectedCategory;
                widget.onSave(_title, categoryToSave, _filePath, _docNumber, _expiryDate, _notes);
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
    ),
  );
}
}
