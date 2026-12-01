import 'dart:async';
import 'package:flutter/material.dart';
import '../../business_logic/view_models/tui_self_info_view_model.dart';
import '../../data_services/services_locatar.dart';

/// 优先复用宿主 Toast；独立使用 UIKit 时仍有居中轻提示。
VoidCallback showMediaToast(BuildContext context, String message) {
  final custom = serviceLocator.isRegistered<TUISelfInfoViewModel>()
      ? serviceLocator<TUISelfInfoViewModel>().globalConfig?.showMediaToast
      : null;
  if (custom != null) return custom(context, message);
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return () {};
  Timer? timer;
  OverlayEntry? entry;
  void dismiss() {
    timer?.cancel();
    entry?.remove();
    entry?.dispose();
    entry = null;
  }

  entry = OverlayEntry(
      builder: (_) => Positioned.fill(
            child: IgnorePointer(
                child: Center(
                    child: Padding(
              padding: const EdgeInsets.all(24),
              child: Semantics(
                  liveRegion: true,
                  child: Material(
                    color: const Color(0x99333333),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Text(message,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 14, color: Colors.white)),
                    ),
                  )),
            ))),
          ));
  overlay.insert(entry!);
  timer = Timer(const Duration(seconds: 2), dismiss);
  return dismiss;
}
