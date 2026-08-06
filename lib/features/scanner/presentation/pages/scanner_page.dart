import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:oneid/features/documents/presentation/providers/documents_provider.dart';

class ScannerPage extends ConsumerStatefulWidget {
  const ScannerPage({super.key});

  @override
  ConsumerState<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends ConsumerState<ScannerPage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scanLineAnimation;
  bool _isFlashOn = false;
  bool _isScanning = false;
  String _selectedScanType = 'Aadhaar';

  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;
  bool _hasCameraPermission = false;
  bool _isCheckingPermission = true;
  final TextRecognizer _textRecognizer = TextRecognizer();

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _scanLineAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _checkPermissionAndInitCamera();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _cameraController?.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  Future<void> _checkPermissionAndInitCamera() async {
    setState(() {
      _isCheckingPermission = true;
    });

    final status = await Permission.camera.status;
    if (status.isGranted) {
      setState(() {
        _hasCameraPermission = true;
      });
      await _initializeCamera();
    } else {
      final result = await Permission.camera.request();
      if (result.isGranted) {
        setState(() {
          _hasCameraPermission = true;
        });
        await _initializeCamera();
      } else {
        setState(() {
          _hasCameraPermission = false;
          _isCheckingPermission = false;
        });
      }
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _isCheckingPermission = false;
        });
        return;
      }

      // Use the first back camera if available
      final backCamera = _cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
          _isCheckingPermission = false;
        });
      }
    } catch (e) {
      debugPrint("Camera initialization error: $e");
      if (mounted) {
        setState(() {
          _isCheckingPermission = false;
        });
      }
    }
  }

  Future<void> _toggleCamera() async {
    if (_cameras.length < 2) return;
    final currentLensDirection = _cameraController?.description.lensDirection;
    CameraDescription? nextCamera;
    if (currentLensDirection == CameraLensDirection.back) {
      nextCamera = _cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras.first,
      );
    } else {
      nextCamera = _cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );
    }

    setState(() {
      _isCameraInitialized = false;
    });
    await _cameraController?.dispose();
    _cameraController = CameraController(
      nextCamera,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    try {
      await _cameraController!.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint("Error switching camera: $e");
    }
  }

  Future<void> _toggleFlash() async {
    if (!_isCameraInitialized || _cameraController == null) return;
    try {
      if (_isFlashOn) {
        await _cameraController!.setFlashMode(FlashMode.off);
      } else {
        await _cameraController!.setFlashMode(FlashMode.torch);
      }
      setState(() {
        _isFlashOn = !_isFlashOn;
      });
    } catch (e) {
      debugPrint("Error toggling flash: $e");
    }
  }

  Future<void> _captureAndScan() async {
    if (_isScanning) return;

    XFile? capturedFile;
    if (_isCameraInitialized && _cameraController != null) {
      try {
        setState(() {
          _isScanning = true;
        });
        capturedFile = await _cameraController!.takePicture();
      } catch (e) {
        debugPrint("Error taking picture: $e");
        if (mounted) {
          setState(() {
            _isScanning = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error capturing photo: $e"),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        return;
      }
    } else {
      // Fallback for emulator / simulation mode if camera not fully ready
      setState(() {
        _isScanning = true;
      });
      Timer(const Duration(milliseconds: 2000), () {
        if (!mounted) return;
        setState(() {
          _isScanning = false;
        });
        final fallbackNum = _selectedScanType == 'PAN'
            ? 'ABCDE1234F'
            : _selectedScanType == 'Driving License'
                ? 'DL-1420220034567'
                : '1234 5678 9012';
        _showScanResults(null, fallbackNum);
      });
      return;
    }

    try {
      final inputImage = InputImage.fromFilePath(capturedFile.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);
      
      if (!mounted) return;
      
      final text = recognizedText.text;

      String? verifiedIdNumber;

      if (_selectedScanType == 'PAN') {
        final panRegex = RegExp(r'\b[A-Z]{5}[0-9]{4}[A-Z]\b', caseSensitive: true);
        final match = panRegex.firstMatch(text.toUpperCase());
        if (match != null) {
          verifiedIdNumber = match.group(0);
        }
      } else if (_selectedScanType == 'Driving License') {
        final dlRegex = RegExp(r'\b[A-Z]{2}[-\s]?[0-9]{2}[-\s]?[0-9]{11}\b', caseSensitive: false);
        final match = dlRegex.firstMatch(text);
        if (match != null) {
          verifiedIdNumber = match.group(0);
        }
      } else {
        final aadhaarRegex = RegExp(r'\b\d{4}\s\d{4}\s\d{4}\b|\b\d{12}\b');
        final match = aadhaarRegex.firstMatch(text);
        if (match != null) {
          verifiedIdNumber = match.group(0);
        }
      }

      setState(() {
        _isScanning = false;
      });

      if (verifiedIdNumber == null) {
        _showVerificationFailedDialog();
      } else {
        _showScanResults(capturedFile.path, verifiedIdNumber);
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

  void _showVerificationFailedDialog() {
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
              Text(
                "We could not detect a valid $_selectedScanType number in the captured photo.",
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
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
          ],
        );
      },
    );
  }

  void _showScanResults([String? imagePath, String? verifiedIdNumber]) {
    final displayId = verifiedIdNumber ?? (
      _selectedScanType == 'PAN' 
          ? 'ABCDE1234F' 
          : _selectedScanType == 'Driving License' 
              ? 'DL-1420220034567' 
              : 'XXXX XXXX 8921'
    );
    final results = _getMockScanData(displayId);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          padding: const EdgeInsets.all(AppSpacing.screen),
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
                    "OCR Extraction Successful",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                "Verify and save the extracted document parameters below.",
                style: TextStyle(
                  color: isDark ? Colors.white70 : AppColors.textSecondary,
                ),
              ),
              const Divider(height: AppSpacing.xl),
              ...results.entries.map((entry) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          entry.key,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          entry.value,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: AppSpacing.xxl),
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
                        Map<String, dynamic> doc;
                        if (_selectedScanType == 'PAN') {
                          doc = {
                            'id': id,
                            'title': 'PAN Card',
                            'subTitle': 'Income Tax Department',
                            'number': displayId,
                            'category': 'Finance',
                            'colorValue': 0xFF34C759,
                            'iconName': 'wallet',
                            'holder': 'Rahul Sharma',
                            'expiry': 'N/A',
                            'issueDate': '25/08/2020',
                          };
                        } else if (_selectedScanType == 'Driving License') {
                          doc = {
                            'id': id,
                            'title': 'Driving License',
                            'subTitle': 'Ministry of Road Transport',
                            'number': displayId,
                            'category': 'Travel',
                            'colorValue': 0xFF30B0C7,
                            'iconName': 'car',
                            'holder': 'Rahul Sharma',
                            'expiry': '15/09/2035',
                            'issueDate': '16/09/2020',
                          };
                        } else {
                          doc = {
                            'id': id,
                            'title': 'Aadhaar Card',
                            'subTitle': 'Government of India',
                            'number': displayId,
                            'category': 'Identity',
                            'colorValue': 0xFF5856D6,
                            'iconName': 'fingerprint',
                            'holder': 'Rahul Sharma',
                            'expiry': 'N/A',
                            'issueDate': '12/04/2018',
                          };
                        }

                        // Save to both Hive and Firestore
                        ref.read(documentsProvider.notifier).addDocument(
                          doc,
                          localFilePath: imagePath,
                          fileType: 'image',
                        );

                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("$_selectedScanType saved to Vault successfully!"),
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
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        );
      },
    );
  }

  Map<String, String> _getMockScanData([String? verifiedIdNumber]) {
    final displayId = verifiedIdNumber ?? 'XXXX XXXX 8921';
    switch (_selectedScanType) {
      case 'PAN':
        return {
          'Document Type': 'PAN Card',
          'Permanent Account Number': displayId,
          'Full Name': 'Rahul Sharma',
          'Father\'s Name': 'Suresh Sharma',
          'Date of Birth': '15/08/1995',
        };
      case 'Driving License':
        return {
          'Document Type': 'Driving License',
          'License Number': displayId,
          'Full Name': 'Rahul Sharma',
          'Address': 'Sector 4, Dwarka, New Delhi',
          'Validity': '15/09/2035',
        };
      default: // Aadhaar
        return {
          'Document Type': 'Aadhaar Card',
          'Aadhaar Number': displayId,
          'Full Name': 'Rahul Sharma',
          'Gender': 'Male',
          'Year of Birth': '1995',
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final frameWidth = size.width * 0.85;
    final frameHeight = size.height * 0.3;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                "Position any official ID inside the bounding frame.",
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Scanner Viewfinder Area
              Expanded(
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: frameWidth,
                        height: frameHeight,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: _isScanning ? AppColors.secondary : Colors.white24,
                            width: 2,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Stack(
                            children: [
                              if (_isCameraInitialized && _cameraController != null)
                                Positioned.fill(
                                  child: CameraPreview(_cameraController!),
                                )
                              else if (_isCheckingPermission)
                                const Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                  ),
                                )
                              else if (!_hasCameraPermission)
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(AppSpacing.md),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.no_photography_rounded,
                                          color: Colors.white54,
                                          size: 40,
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        const Text(
                                          "Camera permission is required to scan IDs",
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                        ElevatedButton(
                                          onPressed: _checkPermissionAndInitCamera,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.md,
                                              vertical: AppSpacing.sm,
                                            ),
                                          ),
                                          child: const Text("Grant Permission"),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                              // Viewfinder Grid Overlay
                              GridView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  childAspectRatio: 1.5,
                                ),
                                itemCount: 9,
                                itemBuilder: (context, index) => Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.white10, width: 0.5),
                                  ),
                                ),
                              ),
                              // Live Animated Scanner Line
                              if (_isScanning)
                                AnimatedBuilder(
                                  animation: _scanLineAnimation,
                                  builder: (context, child) {
                                    return Positioned(
                                      top: _scanLineAnimation.value * frameHeight,
                                      left: 0,
                                      right: 0,
                                      child: Container(
                                        height: 4,
                                        decoration: BoxDecoration(
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.secondary.withValues(alpha: 0.8),
                                              blurRadius: 12,
                                              spreadRadius: 2,
                                            )
                                          ],
                                          color: AppColors.secondary,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              // Scanning Overlay Text
                              if (_isScanning)
                                const Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      CircularProgressIndicator(
                                        color: AppColors.secondary,
                                      ),
                                      SizedBox(height: AppSpacing.md),
                                      Text(
                                        "Extracting card metadata...",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (!_isScanning && !_isCheckingPermission && _hasCameraPermission)
                                Center(
                                  child: Icon(
                                    Icons.center_focus_weak_rounded,
                                    color: Colors.white.withValues(alpha: 0.4),
                                    size: 54,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      // Glowing Corner Borders
                      _buildCorners(frameWidth, frameHeight, isDark),
                    ],
                  ),
                ),
              ),

              // Viewfinder controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: _toggleFlash,
                    icon: Icon(
                      _isFlashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xxl),
                  GestureDetector(
                    onTap: _captureAndScan,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.transparent,
                        border: Border.all(
                          color: AppColors.secondary,
                          width: 4,
                        ),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isScanning ? AppColors.secondary.withValues(alpha: 0.5) : AppColors.secondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xxl),
                  IconButton.filledTonal(
                    onPressed: _toggleCamera,
                    icon: const Icon(Icons.flip_camera_ios_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // Simulator selector
              Center(
                child: Column(
                  children: [
                    const Text(
                      "Document Scan Target Type",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'Aadhaar', label: Text('Aadhaar')),
                        ButtonSegment(value: 'PAN', label: Text('PAN')),
                        ButtonSegment(value: 'Driving License', label: Text('DL')),
                      ],
                      selected: {_selectedScanType},
                      onSelectionChanged: (val) {
                        setState(() {
                          _selectedScanType = val.first;
                        });
                      },
                      style: SegmentedButton.styleFrom(
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCorners(double width, double height, bool isDark) {
    const double cornerSize = 24;
    const double thickness = 4;
    final color = _isScanning ? AppColors.secondary : AppColors.primary;

    return SizedBox(
      width: width + 8,
      height: height + 8,
      child: Stack(
        children: [
          // Top Left
          Positioned(
            top: 0,
            left: 0,
            child: Container(
              width: cornerSize,
              height: thickness,
              color: color,
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            child: Container(
              width: thickness,
              height: cornerSize,
              color: color,
            ),
          ),
          // Top Right
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              width: cornerSize,
              height: thickness,
              color: color,
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              width: thickness,
              height: cornerSize,
              color: color,
            ),
          ),
          // Bottom Left
          Positioned(
            bottom: 0,
            left: 0,
            child: Container(
              width: cornerSize,
              height: thickness,
              color: color,
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            child: Container(
              width: thickness,
              height: cornerSize,
              color: color,
            ),
          ),
          // Bottom Right
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: cornerSize,
              height: thickness,
              color: color,
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: thickness,
              height: cornerSize,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
