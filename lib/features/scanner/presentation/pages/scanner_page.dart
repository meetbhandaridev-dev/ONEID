import 'dart:async';
import 'package:flutter/material.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scanLineAnimation;
  bool _isFlashOn = false;
  bool _isScanning = false;
  String _selectedScanType = 'Aadhaar';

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
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _simulateScanning() {
    if (_isScanning) return;
    setState(() {
      _isScanning = true;
    });

    Timer(const Duration(milliseconds: 2500), () {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
      });
      _showScanResults();
    });
  }

  void _showScanResults() {
    final results = _getMockScanData();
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

  Map<String, String> _getMockScanData() {
    switch (_selectedScanType) {
      case 'PAN':
        return {
          'Document Type': 'PAN Card',
          'Permanent Account Number': 'ABCDE1234F',
          'Full Name': 'Rahul Sharma',
          'Father\'s Name': 'Suresh Sharma',
          'Date of Birth': '15/08/1995',
        };
      case 'Driving License':
        return {
          'Document Type': 'Driving License',
          'License Number': 'DL-1420220034567',
          'Full Name': 'Rahul Sharma',
          'Address': 'Sector 4, Dwarka, New Delhi',
          'Validity': '15/09/2035',
        };
      default: // Aadhaar
        return {
          'Document Type': 'Aadhaar Card',
          'Aadhaar Number': 'XXXX XXXX 8921',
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
                      // Simulated Camera Viewfinder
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
                              if (!_isScanning)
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
                    onPressed: () {
                      setState(() {
                        _isFlashOn = !_isFlashOn;
                      });
                    },
                    icon: Icon(
                      _isFlashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xxl),
                  GestureDetector(
                    onTap: _simulateScanning,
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
                    onPressed: () {},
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
                      "Simulation Mode (Active)",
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
