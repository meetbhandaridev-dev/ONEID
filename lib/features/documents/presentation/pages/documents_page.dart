import 'package:flutter/material.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({super.key});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<Map<String, dynamic>> _documents = [
    {
      'id': '1',
      'title': 'Aadhaar Card',
      'subTitle': 'Government of India',
      'number': 'XXXX XXXX 8921',
      'category': 'Identity',
      'color': AppColors.identity,
      'icon': Icons.fingerprint_rounded,
      'holder': 'Rahul Sharma',
      'expiry': 'N/A',
      'issueDate': '12/04/2018',
    },
    {
      'id': '2',
      'title': 'PAN Card',
      'subTitle': 'Income Tax Department',
      'number': 'ABCDE1234F',
      'category': 'Finance',
      'color': AppColors.finance,
      'icon': Icons.account_balance_wallet_rounded,
      'holder': 'Rahul Sharma',
      'expiry': 'N/A',
      'issueDate': '25/08/2020',
    },
    {
      'id': '3',
      'title': 'Driving License',
      'subTitle': 'Ministry of Road Transport',
      'number': 'DL-1420220034567',
      'category': 'Travel',
      'color': AppColors.travel,
      'icon': Icons.directions_car_rounded,
      'holder': 'Rahul Sharma',
      'expiry': '15/09/2035',
      'issueDate': '16/09/2020',
    },
    {
      'id': '4',
      'title': 'University ID',
      'subTitle': 'IIT Bombay',
      'number': '2021CSE045',
      'category': 'Education',
      'color': AppColors.education,
      'icon': Icons.school_rounded,
      'holder': 'Rahul Sharma',
      'expiry': '30/06/2025',
      'issueDate': '01/08/2021',
    },
    {
      'id': '5',
      'title': 'Health Insurance',
      'subTitle': 'Star Health Insurance',
      'number': 'SHI-88762-998',
      'category': 'Health',
      'color': AppColors.health,
      'icon': Icons.health_and_safety_rounded,
      'holder': 'Rahul Sharma & Family',
      'expiry': '10/12/2026',
      'issueDate': '11/12/2023',
    },
  ];

  List<String> get _categories => ['All', 'Identity', 'Finance', 'Travel', 'Education', 'Health'];

  List<Map<String, dynamic>> get _filteredDocuments {
    return _documents.where((doc) {
      final matchesCategory = _selectedCategory == 'All' || doc['category'] == _selectedCategory;
      final matchesSearch = doc['title'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
          doc['subTitle'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
          doc['number'].toString().toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }

  void _showDocumentDetails(BuildContext context, Map<String, dynamic> doc) {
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
              // Premium Card Preview
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.xxl),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      doc['color'],
                      doc['color'].withValues(alpha: 0.7),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: doc['color'].withValues(alpha: 0.3),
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
                        Icon(doc['icon'], color: Colors.white, size: 36),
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
                      doc['title'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      doc['subTitle'],
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      doc['number'],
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
              const SizedBox(height: AppSpacing.xxl),
              // Metadata
              Text(
                "Document Details",
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const Divider(height: AppSpacing.xl),
              _buildDetailRow("Card Holder", doc['holder']),
              _buildDetailRow("Document ID / Number", doc['number']),
              _buildDetailRow("Issue Date", doc['issueDate']),
              _buildDetailRow("Expiry Date", doc['expiry']),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.share_rounded),
                      label: const Text("Share Securely"),
                      style: OutlinedButton.styleFrom(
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
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.verified_user_rounded),
                      label: const Text("Verify NFC"),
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
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        );
      },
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

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.screen, AppSpacing.screen, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.add_rounded, color: AppColors.primary, size: 28),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Add document wizard coming soon")),
                        );
                      },
                    ),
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
              const SizedBox(height: AppSpacing.lg),

              // Document Cards List
              Expanded(
                child: _filteredDocuments.isEmpty
                    ? Center(
                        child: Text(
                          "No documents found matching filters",
                          style: TextStyle(color: theme.hintColor),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredDocuments.length,
                        physics: const BouncingScrollPhysics(),
                        itemBuilder: (context, index) {
                          final doc = _filteredDocuments[index];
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
                                  color: doc['color'].withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(doc['icon'], color: doc['color']),
                              ),
                              title: Text(
                                doc['title'],
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(doc['subTitle']),
                              trailing: Text(
                                doc['category'],
                                style: TextStyle(
                                  color: doc['color'],
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              onTap: () => _showDocumentDetails(context, doc),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
