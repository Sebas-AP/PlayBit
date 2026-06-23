import 'package:flutter/material.dart';
import '../theme/retro_colors.dart';

class RetroVinyl extends StatefulWidget {
  final bool isPlaying;
  final double size;

  const RetroVinyl({
    Key? key,
    required this.isPlaying,
    this.size = 180,
  }) : super(key: key);

  @override
  State<RetroVinyl> createState() => _RetroVinylState();
}

class _RetroVinylState extends State<RetroVinyl> with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    if (widget.isPlaying) {
      _rotationController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant RetroVinyl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _rotationController.repeat();
      } else {
        _rotationController.stop();
      }
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _rotationController,
        builder: (context, child) {
          return Transform.rotate(
            angle: _rotationController.value * 2.0 * 3.14159265,
            child: child,
          );
        },
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: RetroColors.black,
            border: Border.all(color: RetroColors.black, width: 4),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Concentric vinyl grooves (just simple grey borders)
              _buildGroove(widget.size * 0.8),
              _buildGroove(widget.size * 0.6),
              _buildGroove(widget.size * 0.45),
              // Center Record Label (Colored Center)
              Container(
                width: widget.size * 0.35,
                height: widget.size * 0.35,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: RetroColors.deepRed,
                  border: Border.all(color: RetroColors.black, width: 2),
                ),
                child: Center(
                  child: Container(
                    width: widget.size * 0.1,
                    height: widget.size * 0.1,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: RetroColors.cream,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGroove(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.transparent,
        border: Border.all(
          color: RetroColors.cream.withOpacity(0.15),
          width: 1.5,
        ),
      ),
    );
  }
}
