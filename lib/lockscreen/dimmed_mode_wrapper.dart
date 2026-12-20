import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:kiosk_mode/kiosk_mode.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'dimmed_mode_service.dart';
import '../audio/music_player.dart';
import '../audio/player_widget.dart';
import '../config/settings_provider.dart';
import '../config/theme_provider.dart';
import '../l10n/app_localizations.dart';

class DimmedModeWrapper extends StatefulWidget {
  final Widget child;
  
  const DimmedModeWrapper({required this.child, super.key});
  
  @override
  State<DimmedModeWrapper> createState() => _DimmedModeWrapperState();
}

class _DimmedModeWrapperState extends State<DimmedModeWrapper> with TickerProviderStateMixin {
  late AnimationController _thumbAnimationController;
  late Animation<double> _thumbAnimation;
  double _dragOffset = 0.0;
  OverlayEntry? _overlayEntry;
  double? _originalBrightness;
  bool? _lastBrightnessState; // Track to avoid redundant logging
  // Kept so listeners can be removed in dispose(), where looking up
  // providers through the (already deactivated) context is not allowed.
  DimmedModeService? _dimmedModeService;
  SettingsProvider? _settings;
  MusicPlayer? _musicPlayer;
  
  @override
  void initState() {
    super.initState();
    
    _thumbAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _thumbAnimation = Tween<double>(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _thumbAnimationController, curve: Curves.easeOut),
    );
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final dimmedModeService = Provider.of<DimmedModeService>(context, listen: false);
      dimmedModeService.addListener(_onDimmedModeChanged);
      _dimmedModeService = dimmedModeService;
      
      final settings = Provider.of<SettingsProvider>(context, listen: false);
      settings.addListener(_onSettingsChanged);
      _settings = settings;

      final musicPlayer = Provider.of<MusicPlayer>(context, listen: false);
      musicPlayer.addListener(_onMusicPlayerChanged);
      _musicPlayer = musicPlayer;
      
      if (settings.useSystemOverlay) {
        _requestPermission();
      }

      // Check initial state
      if (dimmedModeService.isDimmed) {
        _onDimmedModeChanged();
      }
    });
  }
  
  Future<void> _requestPermission() async {
    if (await Permission.systemAlertWindow.isDenied) {
      await Permission.systemAlertWindow.request();
    }
  }

  void _onMusicPlayerChanged() {
    if (!mounted) return;
    _updateBrightness();
  }

  void _onSettingsChanged() {
    if (!mounted) return;
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    if (settings.useSystemOverlay) {
      _requestPermission();
    }
    // If dimmed mode is active, we might need to switch overlay type
    _onDimmedModeChanged();
    
    // Rebuild to show/hide slider or app-wide overlay
    setState(() {});
  }
  
  @override
  void dispose() {
    _thumbAnimationController.dispose();
    _dimmedModeService?.removeListener(_onDimmedModeChanged);
    _settings?.removeListener(_onSettingsChanged);
    _musicPlayer?.removeListener(_onMusicPlayerChanged);
    _removeOverlay();
    super.dispose();
  }
  
  void _updateBrightness() {
    if (!mounted) return;
    final dimmedModeService = Provider.of<DimmedModeService>(context, listen: false);
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    final musicPlayer = Provider.of<MusicPlayer>(context, listen: false);

    // Determine the desired brightness state:
    // true = bright (audio controls visible), false = dimmed, null = not dimmed at all
    bool? desiredState;
    if (dimmedModeService.isDimmed) {
      bool showControls = settings.showAudioControlsOnLockscreen && (musicPlayer.isPlaying || musicPlayer.isPaused);
      desiredState = showControls; // true = bright for controls, false = dimmed
    } else {
      desiredState = null; // not in dimmed mode
    }

    // Skip if brightness state hasn't changed
    if (desiredState == _lastBrightnessState) return;

    _lastBrightnessState = desiredState;

    if (desiredState == true) {
      debugPrint('DimmedModeWrapper: Restoring brightness for audio controls');
      if (_originalBrightness != null) {
        ScreenBrightness().setScreenBrightness(_originalBrightness!);
      } else {
        ScreenBrightness().resetScreenBrightness();
      }
    } else if (desiredState == false) {
      debugPrint('DimmedModeWrapper: Dimming screen');
      ScreenBrightness().setScreenBrightness(0.0);
    } else {
      debugPrint('DimmedModeWrapper: Restoring brightness (not dimmed)');
      if (_originalBrightness != null) {
        ScreenBrightness().setScreenBrightness(_originalBrightness!).then((_) {
          Future.delayed(const Duration(milliseconds: 500), () {
            ScreenBrightness().resetScreenBrightness();
          });
        });
      } else {
        ScreenBrightness().resetScreenBrightness();
      }
    }
  }

  void _onDimmedModeChanged() {
    if (!mounted) return;
    final dimmedModeService = Provider.of<DimmedModeService>(context, listen: false);
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    
    debugPrint('DimmedModeWrapper: _onDimmedModeChanged - isDimmed: ${dimmedModeService.isDimmed}, useSystemOverlay: ${settings.useSystemOverlay}');

    _resetThumb();

    if (dimmedModeService.isDimmed) {
      // Save current brightness and update
      ScreenBrightness().current.then((brightness) {
        _originalBrightness = brightness;
        _updateBrightness();
      });

      if (settings.useSystemOverlay) {
        _showOverlay();
        // Start kiosk mode if system overlay is enabled
        getKioskMode().then((state) {
          if (state == KioskMode.disabled) {
            startKioskMode();
          }
        });
      } else {
        _removeOverlay();
      }
    } else {
      _updateBrightness();
      _removeOverlay();
      // Stop kiosk mode when deactivating
      getKioskMode().then((state) {
        if (state == KioskMode.enabled) {
          stopKioskMode();
        }
      });
    }
    
    // Rebuild to show/hide app-wide overlay or slider
    setState(() {});
  }
  
  void _showOverlay() {
    if (!mounted) return;
    if (_overlayEntry == null) {
      debugPrint('DimmedModeWrapper: Creating OverlayEntry');
      _overlayEntry = OverlayEntry(
        builder: (overlayContext) {
          final settings = Provider.of<SettingsProvider>(overlayContext);
          return BlockOverlay(
            swipeThreshold: -350,
            onUnlock: () {
              debugPrint('DimmedModeWrapper: Overlay unlock triggered');
              if (!mounted) return;
              final dimmedModeService = Provider.of<DimmedModeService>(context, listen: false);
              dimmedModeService.disableDimmedMode();
            },
            showAudioControls: settings.showAudioControlsOnLockscreen,
          );
        },
      );
      Overlay.of(context).insert(_overlayEntry!);
    }
  }
  
  void _removeOverlay() {
    if (_overlayEntry != null) {
      debugPrint('DimmedModeWrapper: Removing OverlayEntry');
      _overlayEntry?.remove();
      _overlayEntry = null;
    }
  }
  
  Widget _buildSlideToLockFooter(DimmedModeService dimmedModeService) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const double thumbSize = 52;
        final double availableWidth = constraints.maxWidth - thumbSize - 8;
        
        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            // Updates of the drag that just locked must not move the thumb
            if (dimmedModeService.isDimmed) return;
            setState(() {
              _dragOffset += details.delta.dx;
              _dragOffset = _dragOffset.clamp(0.0, availableWidth);
            });
            
            // Trigger lock when dragged to 90% of available width
            if (_dragOffset >= availableWidth * 0.9) {
              dimmedModeService.enableDimmedMode();
              setState(() {
                _dragOffset = 0.0;
              });
            }
          },
          onHorizontalDragEnd: (_) {
            // Animate thumb back to start if not locked
            _animateThumbToPosition(0.0);
          },
          onHorizontalDragCancel: () {
            _animateThumbToPosition(0.0);
          },
          child: Container(
            height: 60,
            decoration: BoxDecoration(
              color: Provider.of<ThemeProvider>(context).footerColor,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Provider.of<ThemeProvider>(context).bannerColor.withValues(alpha: 0.1)),
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                // Center text label
                Center(
                  child: Text(
                    AppLocalizations.of(context)!.slideToLock,
                    style: TextStyle(
                      color: Provider.of<ThemeProvider>(context).bannerColor.withValues(alpha: 0.3),
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                // Draggable thumb with animation
                AnimatedBuilder(
                  animation: _thumbAnimation,
                  builder: (context, child) {
                    final animatedOffset = _dragOffset > 0
                      ? _dragOffset
                      : _thumbAnimation.value;
                    
                    return Positioned(
                      left: 4 + animatedOffset,
                      top: 4,
                      child: Container(
                        width: thumbSize,
                        height: thumbSize,
                        decoration: BoxDecoration(
                          color: Provider.of<ThemeProvider>(context).bannerColor,
                          shape: BoxShape.circle,
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.arrow_forward_ios,
                          color: Provider.of<ThemeProvider>(context).footerColor,
                          size: 20,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  
  /// Puts the slide-to-lock thumb back to the leftmost position at once.
  void _resetThumb() {
    _thumbAnimationController.stop();
    _thumbAnimation = const AlwaysStoppedAnimation<double>(0.0);
    _dragOffset = 0.0;
  }

  void _animateThumbToPosition(double targetPosition) {
    _thumbAnimation = Tween<double>(begin: _dragOffset, end: targetPosition).animate(
      CurvedAnimation(parent: _thumbAnimationController, curve: Curves.easeOut),
    );
    _thumbAnimationController.forward(from: 0.0);
    setState(() {
      _dragOffset = 0.0;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    final dimmedModeService = Provider.of<DimmedModeService>(context);
    final settings = Provider.of<SettingsProvider>(context);
    
    return Material(
      color: Provider.of<ThemeProvider>(context).currentColor, // solid base
      child: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                widget.child,
                if (dimmedModeService.isDimmed && !settings.useSystemOverlay)
                   BlockOverlay(
                     swipeThreshold: -350,
                     onUnlock: () => dimmedModeService.disableDimmedMode(),
                     showAudioControls: settings.showAudioControlsOnLockscreen,
                   ),
              ],
            ),
          ),

          // Footer - Slide to Lock
          if (!dimmedModeService.isDimmed)
            Padding(
              padding: EdgeInsets.fromLTRB(40, 10, 40, 20 + MediaQuery.of(context).padding.bottom),
              child: _buildSlideToLockFooter(dimmedModeService),
            ),
        ],
      ),
    );
  }
}

class BlockOverlay extends StatefulWidget {
  final VoidCallback onUnlock;
  final double swipeThreshold;
  final bool showAudioControls;
  
  const BlockOverlay({
    required this.onUnlock, 
    this.swipeThreshold = -350,
    this.showAudioControls = false,
    super.key,
  });
  
  @override
  State<BlockOverlay> createState() => _BlockOverlayState();
}

class _BlockOverlayState extends State<BlockOverlay> {
  int _touchCount = 0;
  Offset? _initialPosition;
  bool _isTrackingSwipe = false;
  
  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.black.withValues(alpha: 0.9),
        child: Stack(
          children: [
            // Center instruction
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    AppLocalizations.of(context)!.screenLocked,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(context)!.swipeUpToUnlock,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
            
            // Listener for three-finger swipe
            Positioned.fill(
              child: Listener(
                onPointerDown: (PointerDownEvent event) {
                  _touchCount++;
                  if (_touchCount == 3) {
                    _initialPosition = event.position;
                    _isTrackingSwipe = true;
                  }
                },
                onPointerMove: (PointerMoveEvent event) {
                  if (_isTrackingSwipe && _initialPosition != null) {
                    final deltaY = event.position.dy - _initialPosition!.dy;
                    
                    // Three-finger swipe up to disable dimmed mode
                    if (deltaY < widget.swipeThreshold) {
                      widget.onUnlock();
                      _resetTracking();
                    }
                  }
                },
                onPointerUp: (PointerUpEvent event) {
                  if (_touchCount > 0) {
                    _touchCount--;
                    if (_touchCount == 0) {
                      _resetTracking();
                    }
                  }
                },
                onPointerCancel: (PointerCancelEvent event) {
                  _resetTracking();
                },
                behavior: HitTestBehavior.translucent,
                child: Container(color: Colors.transparent),
              ),
            ),

            // Player widget at the bottom - moved to top of stack for visibility and interaction
            if (widget.showAudioControls)
              const Positioned(
                left: 0,
                right: 0,
                bottom: 100,
                child: PlayerWidget(isLockscreen: true),
              ),
          ],
        ),
      ),
    );
  }
  
  void _resetTracking() {
    _touchCount = 0;
    _initialPosition = null;
    _isTrackingSwipe = false;
  }
}
