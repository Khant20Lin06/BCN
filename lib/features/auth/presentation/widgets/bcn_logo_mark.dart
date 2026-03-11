import 'package:flutter/material.dart';

class BcnLogoMark extends StatelessWidget {
  const BcnLogoMark({super.key, this.size = 72});

  final double size;

  static const String _assetPath = 'assets/images/bcn-logo.png';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      _assetPath,
      width: size * 4.35,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'BCN logo',
    );
  }
}
