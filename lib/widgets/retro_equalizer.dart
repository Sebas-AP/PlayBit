import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/retro_colors.dart';

class RetroEqualizer extends StatefulWidget {
  final bool isPlaying;
  final int barCount;
  final double barWidth;
  final double maxHeight;

  const RetroEqualizer({
    Key? key,
    required this.isPlaying,
    this.barCount = 12,
    this.barWidth = 8,
    this.maxHeight = 60,
  }) : super(key: key);

  @override
  State<RetroEqualizer> createState() => _RetroEqualizerState();
}

class _RetroEqualizerState extends State<RetroEqualizer> {
  Timer? _timer;
  final Random _random = Random();
  late List<double> _barHeights;

  @override
  void initState() {
    super.initState();
    _barHeights = List.generate(widget.barCount, (_) => 4.0);
    if (widget.isPlaying) {
      _startAnim();
    }
  }

  @override
  void didUpdateWidget(covariant RetroEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _startAnim();
      } else {
        _stopAnim();
      }
    }
  }

  void _startAnim() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 120), (timer) {
      if (mounted) {
        setState(() {
          for (int i = 0; i < widget.barCount; i++) {
            _barHeights[i] = _random.nextDouble() * (widget.maxHeight - 4) + 4;
          }
        });
      }
    });
  }

  void _stopAnim() {
    _timer?.cancel();
    _timer = null;
    if (mounted) {
      setState(() {
        for (int i = 0; i < widget.barCount; i++) {
          _barHeights[i] = 4.0;
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.maxHeight + 8,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: RetroColors.black,
        border: Border.all(color: RetroColors.black, width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(widget.barCount, (index) {
          final height = _barHeights[index];
          // Classic equalizer color stack (red on top, yellow in middle, green on bottom)
          return Container(
            width: widget.barWidth,
            height: height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  RetroColors.deepRed,
                  Colors.amber,
                  Colors.green,
                ],
                stops: const [0.0, 0.4, 0.9],
              ),
              border: Border(
                top: const BorderSide(color: RetroColors.black, width: 1),
                left: const BorderSide(color: RetroColors.black, width: 1),
                right: const BorderSide(color: RetroColors.black, width: 1),
              ),
            ),
          );
        }),
      ),
    );
  }
}
