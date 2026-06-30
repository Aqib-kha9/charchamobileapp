import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/app_config.dart';
import '../../config/theme.dart';
import '../../models/app_user.dart';
import '../../models/issue.dart';
import '../../services/api_service.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/issue_card.dart';
import 'location_picker_screen.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

/// Report Issue screen redesigned to perfectly match the Feed Screen aesthetic.
/// Uses CustomScrollView, slivers, a seamless gradient header, and card-based UI elements.
///
/// Fully wired to the backend:
///  - Step 0 (Media): picks a real photo via image_picker.
///  - Step 1 (AI Scan): POST /issues/analyze (multipart) → real Gemini analysis.
///  - Step 2 (Details): user reviews/edits AI-extracted fields.
///  - Step 3 (Review): POST /issues/check-duplicates + POST /issues (multipart).
class ReportIssueScreen extends StatefulWidget {
  final AppUser user;
  final VoidCallback? onFeedTap;

  const ReportIssueScreen({super.key, required this.user, this.onFeedTap});

  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  int _currentStep = 0;
  bool _isSubmitting = false;
  bool _isAnalyzing = false;
  bool _isAnonymous = false;
  bool _hasMedia = false;

  /// The real image file picked by the user (sent to the backend).
  File? _imageFile;

  /// The public URL returned by the /analyze endpoint (relative path).
  String? _uploadedImageUrl;

  /// The AI-suggested department (kept for display, not submitted).
  String? _suggestedDepartment;

  /// Location coordinates (defaults to the user's saved location).
  double _latitude = 0.0;
  double _longitude = 0.0;

  String _selectedCategory = 'Other';
  String _selectedSeverity = 'Medium';
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController(text: 'MG Road, Hazratganj');

  final List<String> _steps = ['Media', 'AI Scan', 'Details', 'Review'];

  @override
  void initState() {
    super.initState();
    // Seed coordinates from the logged-in user's location so the backend's
    // GPS-spoofing + duplicate-detection checks have real data to work with.
    _latitude = widget.user.latitude;
    _longitude = widget.user.longitude;
    if (widget.user.areaName != null &&
        widget.user.areaName!.isNotEmpty) {
      _locationController.text = widget.user.areaName!;
    }
    _fetchRealLocation();
  }

  Future<void> _fetchRealLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        final position = await Geolocator.getCurrentPosition();
        final placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          String? getValid(String? val) => (val != null && val.trim().isNotEmpty) ? val.trim() : null;
          
          final area = getValid(place.subLocality) ?? getValid(place.locality) ?? getValid(place.name) ?? 'Unknown Area';
          final city = getValid(place.locality) ?? getValid(place.administrativeArea) ?? 'Unknown City';
          
          if (mounted) {
            setState(() {
              _latitude = position.latitude;
              _longitude = position.longitude;
              _locationController.text = '$area, $city';
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch real location: $e');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }
  
  void _previousStep() {
    if (_isSubmitting || _isAnalyzing) return;
    
    if (_currentStep == 0) {
      // Do nothing, we're in a tab. Let the system handle it (via PopScope canPop: true)
    } else if (_currentStep == 2) {
      // Step 1 is just a loading spinner, skip back to 0
      setState(() => _currentStep = 0);
    } else if (_currentStep == 3) {
      setState(() => _currentStep = 2);
    } else {
      setState(() => _currentStep--);
    }
  }

  // ───────────────────────────────────────────────────────────────
  //  Image picking
  // ───────────────────────────────────────────────────────────────
  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1920,
      );
      if (picked == null) return;

      setState(() {
        _imageFile = File(picked.path);
        _hasMedia = true;
        _currentStep = 1;
      });
      // Kick off real AI analysis immediately.
      _runAiAnalysis();
    } on PlatformException catch (e) {
      _showError('Could not access camera/gallery: ${e.message}');
    } catch (e) {
      _showError('Could not pick image: $e');
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt_rounded, color: AppTheme.primary),
                  title: const Text('Take Photo', style: TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_rounded, color: AppTheme.primary),
                  title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ───────────────────────────────────────────────────────────────
  //  Step 1: Real AI analysis  →  POST /issues/analyze (multipart)
  // ───────────────────────────────────────────────────────────────
  Future<void> _runAiAnalysis() async {
    if (_imageFile == null) return;
    setState(() => _isAnalyzing = true);

    try {
      final data = await ApiService.instance.multipart(
        '/issues/analyze',
        file: _imageFile!,
        fileField: 'image',
        mimeType: 'image/jpeg',
      );

      // Backend returns { analysis: { category, title, description, severity,
      // suggestedDepartment }, imageUrl }
      final analysis = (data is Map ? data['analysis'] : null) as Map<String, dynamic>?;
      final imageUrl = (data is Map ? data['imageUrl'] : null) as String?;

      if (mounted) {
        setState(() {
          if (analysis != null) {
            _selectedCategory = analysis['category'] as String? ?? _selectedCategory;
            _selectedSeverity = analysis['severity'] as String? ?? _selectedSeverity;
            _titleController.text = analysis['title'] as String? ?? _titleController.text;
            _descriptionController.text =
                analysis['description'] as String? ?? _descriptionController.text;
            _suggestedDepartment =
                analysis['suggestedDepartment'] as String?;
          }
          _uploadedImageUrl = imageUrl;
          _isAnalyzing = false;
          _currentStep = 2; // proceed to Details
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _isAnalyzing = false);
        _showError('AI analysis failed: ${e.message}. You can fill details manually.');
        // Still proceed to the details step so the user can fill manually.
        setState(() => _currentStep = 2);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isAnalyzing = false);
        _showError('AI analysis failed: $e');
        setState(() => _currentStep = 2);
      }
    }
  }

  // ───────────────────────────────────────────────────────────────
  //  Step 3: Duplicate detection  →  POST /issues/check-duplicates
  // ───────────────────────────────────────────────────────────────
  Future<void> _checkDuplicatesAndSubmit() async {
    setState(() => _isSubmitting = true);

    try {
      // 1. Duplicate check
      final dupData = await ApiService.instance.post(
        '/issues/check-duplicates',
        body: {
          'latitude': _latitude,
          'longitude': _longitude,
          'category': _selectedCategory,
        },
      );

      final hasDuplicates =
          (dupData is Map ? dupData['hasDuplicates'] : false) as bool? ?? false;
      final duplicatesRaw =
          (dupData is Map ? dupData['duplicates'] : null) as List<dynamic>? ?? [];

      if (hasDuplicates && duplicatesRaw.isNotEmpty && mounted) {
        setState(() => _isSubmitting = false);
        _showDuplicateDialog(duplicatesRaw);
        return;
      }

      // 2. No duplicates → submit directly
      await _submitReport();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showError('Could not check duplicates: ${e.message}');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showError('Something went wrong: $e');
      }
    }
  }

  void _showDuplicateDialog(List<dynamic> duplicates) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          contentPadding: const EdgeInsets.all(24),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_rounded, color: AppTheme.warning),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Similar Issue Detected',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI has found a similar issue reported nearby. You can support the existing issue instead of creating a duplicate to get it resolved faster.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                ...duplicates.map((d) {
                  final dup = d as Map<String, dynamic>;
                  final imageUrl = AppConfig.resolveImageUrl(dup['imageUrl'] as String?);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceVariant.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: imageUrl.isNotEmpty
                              ? Image.network(
                                  imageUrl,
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    width: 60,
                                    height: 60,
                                    color: AppTheme.surfaceVariant,
                                    child: const Icon(Icons.broken_image_outlined, size: 24),
                                  ),
                                )
                              : Container(
                                  width: 60,
                                  height: 60,
                                  color: AppTheme.surfaceVariant,
                                  child: const Icon(Icons.image_outlined, size: 24, color: AppTheme.textSecondary),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dup['title'] as String? ?? 'Untitled Issue',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${dup['areaName'] ?? 'Unknown area'} • ${dup['confirmationCount'] ?? 0} Confirmed',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textHint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 24),
                GradientButton(
                  label: 'Go to Feed to Support',
                  icon: Icons.volunteer_activism_rounded,
                  fullWidth: true,
                  onPressed: () {
                    Navigator.of(context, rootNavigator: true).pop();
                    widget.onFeedTap?.call();
                  },
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context, rootNavigator: true).pop();
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ───────────────────────────────────────────────────────────────
  //  Final submission  →  POST /issues (multipart with image)
  // ───────────────────────────────────────────────────────────────
  Future<void> _submitReport() async {
    setState(() => _isSubmitting = true);

    try {
      final fields = <String, String>{
        'title': _titleController.text.trim().isEmpty
            ? 'Civic issue reported'
            : _titleController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? 'No description provided.'
            : _descriptionController.text.trim(),
        'category': _selectedCategory,
        'severity': _selectedSeverity,
        'latitude': _latitude.toString(),
        'longitude': _longitude.toString(),
        'areaName': _locationController.text.trim(),
        'isAnonymous': _isAnonymous.toString(),
      };

      if (_imageFile != null) {
        await ApiService.instance.multipart(
          '/issues',
          file: _imageFile!,
          fileField: 'image',
          mimeType: 'image/jpeg',
          fields: fields,
        );
      } else {
        await ApiService.instance.post('/issues', body: fields);
      }

      if (mounted) {
        setState(() => _isSubmitting = false);
        _showSuccessDialog();
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showError('Failed to submit report: ${e.message}');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showError('Failed to submit report: $e');
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, size: 56, color: AppTheme.success),
              ),
              const SizedBox(height: 20),
              const Text(
                'Issue Reported!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Your report is live. The community will verify it and authorities have been notified.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              GradientButton(
                label: 'View in Feed',
                icon: Icons.feed_rounded,
                fullWidth: true,
                onPressed: () {
                  Navigator.pop(dialogContext); // Close dialog
                  setState(() {
                    _currentStep = 0;
                    _imageFile = null;
                    _hasMedia = false;
                  }); // Reset form
                  if (widget.onFeedTap != null) {
                    widget.onFeedTap!(); // Go to feed tab
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentStep == 0 && !_isSubmitting && !_isAnalyzing,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _previousStep();
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(0),
        child: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppTheme.primaryDark, AppTheme.primary],
              ),
            ),
          ),
          systemOverlayStyle: AppTheme.darkStatusBar,
        ),
      ),
      body: CustomScrollView(
        slivers: [
          // ── Neat & Clean Header (Matches Feed) ──
          SliverToBoxAdapter(child: _buildHeader(context)),

          // ── Step Content ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 100),
            sliver: SliverToBoxAdapter(
              child: _buildStepContent(),
            ),
          ),
        ],
      ),
    ));
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.primary, AppTheme.background],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 4),
                      const Text(
                        'Report an Issue',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 36, top: 4),
                    child: Text(
                      'AI will help you structure your report',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildStepIndicator(),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.5),
      ),
      child: Row(
        children: List.generate(_steps.length * 2 - 1, (index) {
          if (index.isOdd) {
            final stepIndex = index ~/ 2;
            final isCompleted = stepIndex < _currentStep;
            return Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: isCompleted ? AppTheme.primary : AppTheme.border.withValues(alpha: 0.5),
              ),
            );
          }
          final stepIndex = index ~/ 2;
          final isCurrent = stepIndex == _currentStep;
          final isCompleted = stepIndex < _currentStep;
          return Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isCompleted || isCurrent ? AppTheme.primary : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCompleted || isCurrent ? AppTheme.primary : AppTheme.border.withValues(alpha: 0.5),
                    width: 2,
                  ),
                ),
                child: isCompleted
                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                    : Center(
                        child: Text(
                          '${stepIndex + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isCurrent ? Colors.white : AppTheme.textSecondary,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 6),
              Text(
                _steps[stepIndex],
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
                  color: isCurrent ? AppTheme.primary : AppTheme.textSecondary,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildPhotoStep();
      case 1:
        return _buildAnalysisStep();
      case 2:
        return _buildDetailsStep();
      case 3:
        return _buildReviewStep();
      default:
        return const SizedBox();
    }
  }

  // Helper to build a "Feed Card" style container for the form elements
  Widget _buildCard({required Widget child}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.5)),
      ),
      child: child,
    );
  }

  // ── Step 0: Photo Upload ──
  Widget _buildPhotoStep() {
    return Column(
      children: [
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add_a_photo_rounded, color: AppTheme.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Upload Evidence',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'AI will auto-fill details from your photo',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: _showImageSourceSheet,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 240,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: _hasMedia ? AppTheme.surface : AppTheme.surfaceVariant.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _hasMedia ? AppTheme.primary : AppTheme.border,
                      width: 1,
                    ),
                  ),
                  child: _hasMedia && _imageFile != null
                      ? Stack(
                          alignment: Alignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Image.file(
                                _imageFile!,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _imageFile = null;
                                    _hasMedia = false;
                                    _uploadedImageUrl = null;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, color: Colors.white, size: 18),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.cloud_upload_outlined, size: 48, color: AppTheme.textSecondary),
                            const SizedBox(height: 16),
                            const Text(
                              'Tap to upload photo',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Supports JPG, PNG (Max 10MB)',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textHint,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 16),
              // Allow proceeding without a photo (text-only report).
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() => _currentStep = 2);
                  },
                  icon: const Icon(Icons.edit_note_rounded, size: 20),
                  label: const Text(
                    'Skip & write manually',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Step 1: AI Analysis ──
  Widget _buildAnalysisStep() {
    return _buildCard(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.8, end: 1.2),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeInOut,
            builder: (context, scale, child) {
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6A1B9A), Color(0xFFAB47BC)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF9C27B0).withValues(alpha: 0.4),
                        blurRadius: 20,
                        spreadRadius: 5,
                      )
                    ],
                  ),
                  child: const Icon(Icons.auto_awesome_rounded, size: 48, color: Colors.white),
                ),
              );
            },
          ),
          const SizedBox(height: 32),
          const Text(
            'AI is analyzing the issue...',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Extracting category, severity, and context.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          _analysisStep('Scanning image structure', 0),
          _analysisStep('Detecting hazard severity', 1),
          _analysisStep('Generating detailed report', 2),
          const SizedBox(height: 24),
          if (_isAnalyzing) const CircularProgressIndicator(color: AppTheme.primary),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _analysisStep(String label, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_rounded,
            size: 18,
            color: AppTheme.success.withValues(alpha: 0.8),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ── Step 2: Details ──
  Widget _buildDetailsStep() {
    return Column(
      children: [
        // AI Success Card
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6A1B9A), Color(0xFF9C27B0)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AI Scan Complete',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _suggestedDepartment != null
                          ? 'Suggested dept: $_suggestedDepartment'
                          : 'Verify the extracted details.',
                      style: const TextStyle(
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

        // Category Card
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Category', Icons.category_rounded),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConfig.issueCategories.map((cat) {
                  final isSelected = _selectedCategory == cat;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? AppTheme.primary : AppTheme.surfaceVariant.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? AppTheme.primary : AppTheme.border,
                        ),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected ? Colors.white : AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              _buildSectionTitle('Severity', Icons.warning_amber_rounded),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConfig.severityLevels.map((sev) {
                  final isSelected = _selectedSeverity == sev;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedSeverity = sev),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? AppTheme.danger : AppTheme.surfaceVariant.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? AppTheme.danger : AppTheme.border,
                        ),
                      ),
                      child: Text(
                        sev,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected ? Colors.white : AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),

        // Details Form Card
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Details', Icons.edit_document),
              const SizedBox(height: 16),
              _buildInputField(
                controller: _titleController,
                icon: Icons.short_text_rounded,
                hint: 'Issue Title',
              ),
              const SizedBox(height: 12),
              _buildInputField(
                controller: _descriptionController,
                icon: Icons.notes_rounded,
                hint: 'Description',
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LocationPickerScreen(
                        initialLocation: _locationController.text,
                      ),
                    ),
                  );
                  if (result != null && result is String) {
                    setState(() {
                      _locationController.text = result;
                    });
                  }
                },
                child: AbsorbPointer(
                  child: _buildInputField(
                    controller: _locationController,
                    icon: Icons.location_on_rounded,
                    hint: 'Location',
                    suffixIcon: Icons.my_location_rounded,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Settings Card (Anonymous)
        _buildCard(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _isAnonymous ? AppTheme.accent.withValues(alpha: 0.1) : AppTheme.surfaceVariant,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isAnonymous ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: _isAnonymous ? AppTheme.accent : AppTheme.textSecondary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Report Anonymously',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hide identity from public feed',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    if (_isAnonymous) ...[
                      const SizedBox(height: 6),
                      const Text(
                        '⚠️ Ensure your photo angle does not reveal your location or balcony.',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.danger,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Switch(
                value: _isAnonymous,
                onChanged: (v) => setState(() => _isAnonymous = v),
                activeThumbColor: AppTheme.accent,
                activeTrackColor: AppTheme.accent.withValues(alpha: 0.3),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            children: [
              GradientButton(
                label: 'Review Submission',
                icon: Icons.arrow_forward_rounded,
                fullWidth: true,
                onPressed: () => setState(() => _currentStep = 3),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => setState(() {
                  _currentStep = 0;
                  _imageFile = null;
                  _hasMedia = false;
                }),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text(
                  'Start over',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    int maxLines = 1,
    IconData? suffixIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppTheme.textHint, fontSize: 14),
          prefixIcon: Icon(icon, color: AppTheme.primary, size: 20),
          suffixIcon: suffixIcon != null ? Icon(suffixIcon, color: AppTheme.primary, size: 18) : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.textSecondary),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  // ── Step 3: Review ──
  Widget _buildReviewStep() {
    final previewIssue = Issue(
      id: 'preview',
      title: _titleController.text.isEmpty ? 'Untitled Issue' : _titleController.text,
      description: _descriptionController.text.isEmpty ? 'No description provided' : _descriptionController.text,
      category: _selectedCategory,
      severity: _selectedSeverity,
      status: 'Reported',
      imageUrl: _imageFile != null ? _imageFile!.path : AppConfig.resolveImageUrl(_uploadedImageUrl),
      areaName: _locationController.text.isEmpty ? 'Unknown Location' : _locationController.text,
      latitude: _latitude,
      longitude: _longitude,
      reporterName: widget.user.displayName,
      isAnonymous: _isAnonymous,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      supportCount: 1, // Auto-support by reporter
      confirmationCount: 0,
      hasSupported: true,
      hasConfirmed: false,
      priorityScore: 0,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.remove_red_eye_rounded, color: AppTheme.primary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Live Feed Preview',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),

        // Show exactly how it will look in the feed
        IgnorePointer(
          child: IssueCard(issue: previewIssue),
        ),

        // Content Moderation Warning Banner
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.danger.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.danger.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.gavel_rounded, color: AppTheme.danger, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'AI Content Moderation Active',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.danger,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'NSFW content or spam will lead to immediate shadow-ban. Limit: 3 reports/day.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              GradientButton(
                label: 'Submit Report',
                icon: Icons.rocket_launch_rounded,
                isLoading: _isSubmitting,
                gradient: AppTheme.successGradient,
                fullWidth: true,
                onPressed: _checkDuplicatesAndSubmit,
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => setState(() => _currentStep = 2),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text(
                  'Go back & edit',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
