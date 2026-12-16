/// Ikon "G" Google dari aset SVG (`assets/icon`), untuk tombol Masuk dengan
/// Google dan lencana profil.
library;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class GoogleG extends StatelessWidget {
  const GoogleG({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/icon/google-icon-logo-svgrepo-com.svg',
      width: size,
      height: size,
    );
  }
}
