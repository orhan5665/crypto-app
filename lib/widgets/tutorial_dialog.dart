import 'package:flutter/material.dart';
import 'package:crypto_app/services/tutorial_content.dart';
import 'package:crypto_app/services/tutorial_service.dart';

/// Tutorial Dialog Widget
///
/// Step-by-step tutorial gösterir.
/// İleri/Geri/Atla navigasyonu ile kullanıcı rehberliği sağlar.
class TutorialDialog extends StatefulWidget {
  final ScreenTutorial tutorial;
  final int initialStep;
  final VoidCallback onComplete;
  final VoidCallback onSkip;

  const TutorialDialog({
    super.key,
    required this.tutorial,
    required this.initialStep,
    required this.onComplete,
    required this.onSkip,
  });

  @override
  State<TutorialDialog> createState() => _TutorialDialogState();
}

class _TutorialDialogState extends State<TutorialDialog>
    with SingleTickerProviderStateMixin {
  late int _currentStep;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStep;

    // Animasyon kontrolcüsü
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.1, 0.0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _goToNextStep() {
    if (_currentStep < widget.tutorial.steps.length - 1) {
      setState(() {
        _currentStep++;
        _animationController.reset();
        _animationController.forward();
      });

      // Step'i kaydet
      TutorialService.saveCurrentStep(widget.tutorial.screenName, _currentStep);
    } else {
      // Son step - tamamlandı
      widget.onComplete();
    }
  }

  void _goToPreviousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
        _animationController.reset();
        _animationController.forward();
      });

      // Step'i kaydet
      TutorialService.saveCurrentStep(widget.tutorial.screenName, _currentStep);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.tutorial.steps[_currentStep];
    final isLastStep = _currentStep == widget.tutorial.steps.length - 1;
    final isFirstStep = _currentStep == 0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E2E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: step.accentColor?.withOpacity(0.3) ?? Colors.blue.withOpacity(0.3),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: (step.accentColor ?? Colors.blue).withOpacity(0.2),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header - Progress Indicator
            _buildHeader(step),

            // Content - Animated
            Expanded(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: _buildContent(step),
                ),
              ),
            ),

            // Footer - Navigation Buttons
            _buildFooter(isFirstStep, isLastStep, step),
          ],
        ),
      ),
    );
  }

  /// Header with progress indicator
  Widget _buildHeader(TutorialStep step) {
    final progress = (_currentStep + 1) / widget.tutorial.steps.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
        ),
      ),
      child: Column(
        children: [
          // Progress text
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.tutorial.screenTitle,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${_currentStep + 1}/${widget.tutorial.steps.length}',
                style: TextStyle(
                  fontSize: 14,
                  color: step.accentColor ?? Colors.blue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(
                step.accentColor ?? Colors.blue,
              ),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  /// Content with title, description, and icon
  Widget _buildContent(TutorialStep step) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon
          if (step.icon != null) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: (step.accentColor ?? Colors.blue).withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: (step.accentColor ?? Colors.blue).withOpacity(0.3),
                  width: 2,
                ),
              ),
              child: Icon(
                step.icon,
                size: 48,
                color: step.accentColor ?? Colors.blue,
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Title
          Text(
            step.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 16),

          // Description
          Text(
            step.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              color: Colors.white70,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  /// Footer with navigation buttons
  Widget _buildFooter(bool isFirstStep, bool isLastStep, TutorialStep step) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Skip button (left)
          TextButton(
            onPressed: widget.onSkip,
            style: TextButton.styleFrom(
              foregroundColor: Colors.red.withOpacity(0.8),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: const Text(
              'Atla',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),

          // Navigation buttons (center-right)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Back button
              if (!isFirstStep)
                ElevatedButton.icon(
                  onPressed: _goToPreviousStep,
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Geri'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white12,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    elevation: 0,
                  ),
                ),

              if (!isFirstStep) const SizedBox(width: 12),

              // Next/Finish button
              ElevatedButton.icon(
                onPressed: _goToNextStep,
                icon: Icon(
                  isLastStep ? Icons.check_circle : Icons.arrow_forward,
                  size: 18,
                ),
                label: Text(isLastStep ? 'Bitir' : 'İleri'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: step.accentColor ?? Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  elevation: 4,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
