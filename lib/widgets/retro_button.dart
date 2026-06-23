import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/retro_colors.dart';

class RetroButton extends StatefulWidget {
  final Widget? child;
  final String? text;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color textColor;
  final double width;
  final double? height;
  final double borderWidth;
  final double shadowOffset;
  final bool isFlat; // If true, doesn't press down
  final EdgeInsetsGeometry padding;

  const RetroButton({
    Key? key,
    this.child,
    this.text,
    this.onTap,
    this.backgroundColor = RetroColors.cream,
    this.textColor = RetroColors.black,
    this.width = double.infinity,
    this.height,
    this.borderWidth = 2.0,
    this.shadowOffset = 4.0,
    this.isFlat = false,
    this.padding = const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
  }) : super(key: key);

  @override
  State<RetroButton> createState() => _RetroButtonState();
}

class _RetroButtonState extends State<RetroButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.onTap != null;
    final double currentOffset = _isPressed && !widget.isFlat && isEnabled ? 1.0 : widget.shadowOffset;
    final double translation = widget.shadowOffset - currentOffset;

    return GestureDetector(
      onTapDown: isEnabled ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: isEnabled ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: isEnabled ? () => setState(() => _isPressed = false) : null,
      onTap: widget.onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Shadow container
          Positioned(
            left: widget.shadowOffset,
            top: widget.shadowOffset,
            right: -widget.shadowOffset,
            bottom: -widget.shadowOffset,
            child: Container(
              decoration: BoxDecoration(
                color: isEnabled ? RetroColors.black : RetroColors.black.withOpacity(0.5),
                borderRadius: BorderRadius.zero,
              ),
            ),
          ),
          // Front button container (translated when pressed)
          Transform.translate(
            offset: Offset(translation, translation),
            child: Container(
              width: widget.width == double.infinity ? null : widget.width,
              height: widget.height,
              padding: widget.padding,
              decoration: BoxDecoration(
                color: isEnabled ? widget.backgroundColor : RetroColors.grey,
                border: Border.all(
                  color: RetroColors.black,
                  width: widget.borderWidth,
                ),
              ),
              child: Center(
                widthFactor: 1.0,
                heightFactor: 1.0,
                child: widget.child ??
                    Text(
                      widget.text ?? '',
                      style: GoogleFonts.pressStart2p(
                        fontSize: 10,
                        color: isEnabled ? widget.textColor : RetroColors.darkGrey,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
