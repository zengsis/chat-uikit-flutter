import 'package:flutter/material.dart';

/// 转发确认沿用移动端白底、分隔线与蓝色确认操作，不继承平台紫色。
class ForwardConfirmationDialog extends StatelessWidget {
  const ForwardConfirmationDialog({
    super.key,
    required this.title,
    required this.cancelText,
    required this.confirmText,
  });

  final String title, cancelText, confirmText;
  static const _textColor = Color(0xFF373944);
  static const _primaryColor = Color(0xFF2176F6);
  static const _dividerColor = Color(0xFFEAEDF1);

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                      color: _textColor,
                    ),
                  ),
                ),
                const Divider(height: 1, thickness: 0.5, color: _dividerColor),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _action(context, cancelText, false)),
                      const VerticalDivider(
                        width: 1,
                        thickness: 0.5,
                        color: _dividerColor,
                      ),
                      Expanded(child: _action(context, confirmText, true)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _action(BuildContext context, String label, bool confirm) =>
      TextButton(
        // 取消保持原来的 null 返回值，转发流程只在确认后继续。
        onPressed: () => Navigator.of(context).pop(confirm ? true : null),
        style: TextButton.styleFrom(
          foregroundColor: confirm ? _primaryColor : _textColor,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          shape: const RoundedRectangleBorder(),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        child: Text(label, textAlign: TextAlign.center),
      );
}
