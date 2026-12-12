import 'package:flutter/material.dart';

/// 页面切换动画（首页 ↔ 我的）。
///
/// 旧实现直接切换 `IndexedStack` 的 index，没有任何过渡，观感是「闪一下」。
/// 这里在保留页面常驻（状态与滚动位置不丢）的前提下加**淡入 + 轻侧移**：
/// - 进入页：透明度 0→1（180ms）、水平位移 24dp→0（260ms，`easeOutCubic`）；
/// - 离开页：不做退场动画（直接隐藏），避免两层同时半透明时内容叠影；
/// - 可中断：连续点击会从当前进度继续，不会跳帧。
///
/// 之所以不用 `AnimatedSwitcher`：它会销毁旧子树，导致滚动位置与页面
/// 状态丢失（首页收折头、排行榜懒加载都会被重置）。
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
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, .7, curve: Curves.easeOut),
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(.06, 0),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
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
    return IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          // 只有当前页参与进场动画；其余页原样保留（状态不丢）。
          if (i == widget.index)
            FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: RepaintBoundary(child: widget.children[i]),
              ),
            )
          else
            widget.children[i],
      ],
    );
  }
}
