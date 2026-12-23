/// Strip kecil di bawah header saat aplikasi menampilkan data dari cache
/// karena tidak ada koneksi. Menyediakan tombol "Coba lagi" untuk memicu
/// refresh manual tanpa menunggu timer.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../services/connectivity_state.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    required this.connectivity,
    required this.onRetry,
    this.retrying = false,
  });

  final ConnectivityState connectivity;
  final VoidCallback onRetry;
  final bool retrying;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    return Obx(() {
      if (!connectivity.isOffline.value) return const SizedBox.shrink();
      return Material(
        color: palette.primarySoft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Row(
            children: [
              Icon(Icons.cloud_off_outlined, size: 16, color: palette.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mode offline, menampilkan data terakhir',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: palette.primary,
                  ),
                ),
              ),
              TextButton(
                onPressed: retrying ? null : onRetry,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(
                  retrying ? 'Memuat…' : 'Coba lagi',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
