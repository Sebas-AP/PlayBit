import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/retro_colors.dart';

class RetroWindow extends StatelessWidget {
  final String title;
  final Widget child;
  final VoidCallback? onClose;
  final VoidCallback? onMinimize;
  final VoidCallback? onMaximize;
  final double borderWidth;
  final double shadowOffset;
  final Color titleBarColor;
  final Color backgroundColor;
  final Color titleTextColor;
  final bool showCloseButton;
  final bool showHeaderControls;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;

  const RetroWindow({
    Key? key,
    required this.title,
    required this.child,
    this.onClose,
    this.onMinimize,
    this.onMaximize,
    this.borderWidth = 2.0,
    this.shadowOffset = 6.0,
    this.titleBarColor = RetroColors.navyBlue,
    this.backgroundColor = RetroColors.cream,
    this.titleTextColor = RetroColors.cream,
    this.showCloseButton = true,
    this.showHeaderControls = true,
    this.width,
    this.height,
    this.padding = const EdgeInsets.all(12.0),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Hard black drop shadow
        Positioned(
          left: shadowOffset,
          top: shadowOffset,
          right: -shadowOffset,
          bottom: -shadowOffset,
          child: Container(
            decoration: const BoxDecoration(
              color: RetroColors.black,
              borderRadius: BorderRadius.zero,
            ),
          ),
        ),
        // Window Frame
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border.all(
              color: RetroColors.black,
              width: borderWidth,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title Bar
              Container(
                height: 32,
                decoration: BoxDecoration(
                  color: titleBarColor,
                  border: Border(
                    bottom: BorderSide(
                      color: RetroColors.black,
                      width: borderWidth,
                    ),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Row(
                  children: [
                    // Title
                    Expanded(
                      child: Text(
                        title.toUpperCase(),
                        style: GoogleFonts.pressStart2p(
                          fontSize: 9,
                          color: titleTextColor,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Window Controls
                    if (showHeaderControls) ...[
                      _buildMiniControl(
                        text: '_',
                        onTap: onMinimize,
                      ),
                      const SizedBox(width: 4),
                      _buildMiniControl(
                        text: '⛶',
                        onTap: onMaximize,
                        fontSize: 10,
                      ),
                      const SizedBox(width: 4),
                      if (showCloseButton)
                        _buildMiniControl(
                          text: 'X',
                          onTap: onClose ?? () {},
                          backgroundColor: RetroColors.deepRed,
                          textColor: RetroColors.cream,
                        ),
                    ],
                  ],
                ),
              ),
              // Content Area
              Flexible(
                fit: height != null ? FlexFit.tight : FlexFit.loose,
                child: Padding(
                  padding: padding ?? EdgeInsets.zero,
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMiniControl({
    required String text,
    VoidCallback? onTap,
    Color backgroundColor = RetroColors.cream,
    Color textColor = RetroColors.black,
    double fontSize = 8,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border.all(
            color: RetroColors.black,
            width: 1.5,
          ),
        ),
        child: Center(
          child: Text(
            text,
            style: GoogleFonts.pressStart2p(
              fontSize: fontSize,
              color: textColor,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
