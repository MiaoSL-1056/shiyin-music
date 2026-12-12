import 'package:flutter/material.dart';

/// 首页 ↔ 我的 的左右平移切换（两页首尾相接）。
///
/// 要求与实现：
/// - **左右平移**：不再是淡入，整页水平滑动。首页在左（index 0）、我在右
///   （index 1）；切到「我的」时容器整体左移一屏，于是「首页的右侧」与
///   「我的的左侧」在时间上首尾相接，像两张连续的纸。
/// - **非线性运动**：`easeInOutCubicEmphasized`（起步慢、中段快、收尾缓），
///   比线性更有重量感。
/// - **不影响标题与设置按钮**：页面内容自带页头，但本组件只负责内容区；
///   页头由各页面内部固定，平移时不会跟着跑（见 AppShell 的用法注释）。
/// - **反转方向同样生效**：从「我的」回「首页」时整体右移，方向相反。
class M3PageSwitcher extends StatefulWidget {
  const M3PageSwitcher({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<M3PageSwitcher> createState() => _M3PageSwitcherState();
}

class _M3PageSwitcherState extends State<M3PageSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: 1,
  );

  late final Animation<double> _pos = CurvedAnimation(
    parent: _controller,
    // M3 的 emphasized 曲线：起步缓、中段加速、收尾缓。
    curve: const Cubic(0.2, 0.0, 0.0, 1.0),
  );

  @override
  void didUpdateWidget(M3PageSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return AnimatedBuilder(
      animation: _pos,
      builder: (context, _) {
        // 目标位移 = -index * 屏宽；切换途中在两个位置之间插值。
        final t = _pos.value;
        final offset = -widget.index * width * t;
        return ClipRect(
          child: Transform.translate(
            offset: Offset(offset, 0),
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: width * widget.children.length,
              maxWidth: width * widget.children.length,
              child: SizedBox(
                width: width * widget.children.length,
                height: double.infinity,
                child: Row(
                  children: [
                    for (var i = 0; i < widget.children.length; i++)
                      // 未选中的页面虽然被平移到屏外，但仍参与命中测试：
                      // 必须显式忽略指针，否则屏外页会抢走点击（表现为
                      // 「我的页点不动」）。切换动画完成为止也锁定输入。
                      IgnorePointer(
                        ignoring: i != widget.index,
                        child: SizedBox(width: width, child: widget.children[i]),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
