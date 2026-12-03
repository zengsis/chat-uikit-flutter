import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 仅启用于独立会话页；嵌入课堂的聊天继续使用宿主自己的样式。
class ChatThreadStyle extends InheritedWidget {
  const ChatThreadStyle(
      {super.key,
      required this.body,
      this.showPermissionDialog,
      this.background = canvas,
      required super.child});
  final Color background;
  final TextStyle body;
  /// 独立会话可定制再次请求权限时的提示，返回是否前往系统设置。
  final Future<bool?> Function(BuildContext, int, String, String, String)?
      showPermissionDialog;
  static const canvas = Color(0xFFF3F6FB);
  static const expandedCanvas = Color(0xFFF5F8FC);
  static const controls = Color(0xFFF4F5F6);
  static const divider = Color(0xFFEAEDF1);
  static const panelHeight = 226.0;
  static const topRule = Border(top: BorderSide(color: divider));

  static ChatThreadStyle? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ChatThreadStyle>();

  static Widget icon(String name, {double size = 24}) => SvgPicture.asset(
        'images/thread_$name.svg',
        package: 'tencent_cloud_chat_uikit',
        width: size,
        height: size,
      );

  static InputDecoration inputDecoration([String? hint]) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)),
      borderSide: BorderSide(color: divider),
    );
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      constraints: const BoxConstraints(minHeight: 40),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      border: border,
      enabledBorder: border,
      focusedBorder: border,
      hintText: hint,
    );
  }

  @override
  bool updateShouldNotify(ChatThreadStyle oldWidget) =>
      body != oldWidget.body || background != oldWidget.background ||
      showPermissionDialog != oldWidget.showPermissionDialog;
}

/// 会话输入栏的录音按钮外观。录音手势由宿主处理。
class ChatThreadVoiceButton extends StatelessWidget {
  const ChatThreadVoiceButton(
      {super.key, required this.label, this.pressed = false});

  final String label;
  final bool pressed;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 40),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pressed ? ChatThreadStyle.divider : Colors.white,
          border: Border.all(color: ChatThreadStyle.divider),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(label,
            textAlign: TextAlign.center,
            style: ChatThreadStyle.of(context)!
                .body
                .copyWith(fontWeight: FontWeight.w500)),
      );
}

class ChatThreadBubble extends StatelessWidget {
  const ChatThreadBubble(
      {super.key, required this.self, required this.child, this.highlight});
  final bool self;
  final Widget child;
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    final fill = highlight ?? (self ? const Color(0xFFDBEEFF) : Colors.white);
    return ConstrainedBox(
      constraints: BoxConstraints(
          minHeight: 40, maxWidth: MediaQuery.sizeOf(context).width * .64),
      child: CustomPaint(
        painter: _BubblePainter(self, fill),
        child: Padding(
          padding: EdgeInsets.fromLTRB(self ? 10 : 15, 9, self ? 15 : 10, 9),
          child: child,
        ),
      ),
    );
  }
}

/// 保留固定半径和气泡尖角，多行消息只拉伸正文区域。
class _BubblePainter extends CustomPainter {
  const _BubblePainter(this.self, this.fill);
  final bool self;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (self) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final paint = Paint()..color = fill;
    final mid = size.height / 2;
    canvas.drawRRect(
        RRect.fromLTRBR(
            5, 0, size.width, size.height, const Radius.circular(4)),
        paint);
    canvas.drawPath(
        Path()
          ..moveTo(6, mid - 4.5)
          ..lineTo(.5, mid - .8)
          ..quadraticBezierTo(-.4, mid, .5, mid + .8)
          ..lineTo(6, mid + 4.5)
          ..close(),
        paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      self != old.self || fill != old.fill;
}

class ChatThreadTool {
  const ChatThreadTool(this.label, this.icon, this.onTap);
  final String label;
  final Widget icon;
  final VoidCallback onTap;
}

class ChatThreadTools extends StatelessWidget {
  const ChatThreadTools({super.key, required this.tools});
  final List<ChatThreadTool> tools;

  @override
  Widget build(BuildContext context) => Container(
        height: ChatThreadStyle.panelHeight,
        decoration: const BoxDecoration(
            color: ChatThreadStyle.controls, border: ChatThreadStyle.topRule),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
          child: LayoutBuilder(
              builder: (context, box) => Wrap(
                    spacing: 15,
                    runSpacing: 16,
                    children: [
                      for (final tool in tools)
                        SizedBox(
                          width: (box.maxWidth - 45) / 4,
                          child: InkWell(
                              onTap: tool.onTap,
                              child: Column(children: [
                                Container(
                                    height: 60,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4)),
                                    child: tool.icon),
                                const SizedBox(height: 4),
                                Text(tool.label,
                                    textAlign: TextAlign.center,
                                    style: ChatThreadStyle.of(context)
                                        ?.body
                                        .copyWith(
                                            fontSize: 14, height: 20 / 14)),
                              ])),
                        ),
                    ],
                  )),
        ),
      );
}
