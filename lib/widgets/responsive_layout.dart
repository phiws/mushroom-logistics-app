import 'package:flutter/material.dart';

class ResponsiveBreakpoints {
  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 960;
  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 600 &&
      MediaQuery.sizeOf(context).width < 960;
}

/// Membatasi lebar maksimal konten di layar 1920x1080 agar tetap proporsional
class WebCenterContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  const WebCenterContainer({
    super.key,
    required this.child,
    this.maxWidth = 1360,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
  });

  @override
  Widget build(BuildContext context) {
    final isWide = ResponsiveBreakpoints.isDesktop(context);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: isWide ? padding : const EdgeInsets.all(12),
          child: child,
        ),
      ),
    );
  }
}

/// Layout 2 Kolom untuk Desktop (Form di Kiri, Daftar di Kanan) & 1 Kolom di HP
class DesktopSplitView extends StatelessWidget {
  final Widget leftPanel;
  final Widget rightPanel;
  final int leftFlex;
  final int rightFlex;

  const DesktopSplitView({
    super.key,
    required this.leftPanel,
    required this.rightPanel,
    this.leftFlex = 4,
    this.rightFlex = 6,
  });

  @override
  Widget build(BuildContext context) {
    if (!ResponsiveBreakpoints.isDesktop(context)) {
      return ListView(
        padding: const EdgeInsets.all(12),
        children: [
          leftPanel,
          const SizedBox(height: 20),
          rightPanel,
        ],
      );
    }

    return WebCenterContainer(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: leftFlex,
            child: SingleChildScrollView(child: leftPanel),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: rightFlex,
            child: SingleChildScrollView(child: rightPanel),
          ),
        ],
      ),
    );
  }
}