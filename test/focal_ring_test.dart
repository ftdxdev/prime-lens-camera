import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/focal.dart';
import 'package:focal_cam/ui/theme/fc_tokens.dart';
import 'package:focal_cam/ui/widgets/focal_ring.dart';
import 'package:material_ui/material_ui.dart';

/// 360dp 폭 링 하나를 띄우고 선택값을 상태로 들고 있는 하네스.
class _Harness extends StatefulWidget {
  final int initial;
  final bool enabled;
  final List<int> changes;
  const _Harness({
    required this.initial,
    required this.changes,
    this.enabled = true,
  });
  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late int v = widget.initial;
  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 360,
          height: FocalRing.height,
          child: FocalRing(
            values: kFocalLengths,
            selected: v,
            enabled: widget.enabled,
            onChanged: (n) {
              widget.changes.add(n);
              setState(() => v = n);
            },
          ),
        ),
      ),
    ),
  );
}

Future<List<int>> _pumpRing(
  WidgetTester t, {
  int initial = 35,
  bool enabled = true,
}) async {
  FcHaptics.enabled = false;
  final changes = <int>[];
  await t.binding.setSurfaceSize(const Size(360, 200));
  await t.pumpWidget(
    _Harness(initial: initial, changes: changes, enabled: enabled),
  );
  return changes;
}

double _pos(WidgetTester t) =>
    t.state<FocalRingState>(find.byType(FocalRing)).position;

void main() {
  testWidgets('한 칸(64dp)보다 조금 덜 끌어도 가장 가까운 다음 값으로 스냅', (t) async {
    final changes = await _pumpRing(t);
    // 왼쪽으로 40dp → 0.625칸 → 반올림 1칸 → 50mm
    await t.dragFrom(const Offset(180, 30), const Offset(-40, 0));
    await t.pumpAndSettle();
    expect(changes, [50]);
    expect(_pos(t), closeTo(3, 1e-9)); // 50mm 인덱스, 스냅 완료
  });

  testWidgets('반 칸이 안 되면 원래 값으로 되돌아감 (변경 없음)', (t) async {
    final changes = await _pumpRing(t);
    await t.dragFrom(const Offset(180, 30), const Offset(25, 0));
    await t.pumpAndSettle();
    expect(changes, isEmpty);
    expect(_pos(t), closeTo(2, 1e-9));
  });

  testWidgets('스냅 애니메이션은 100ms 안에 끝난다', (t) async {
    await _pumpRing(t);
    await t.dragFrom(const Offset(180, 30), const Offset(-40, 0));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    final mid = _pos(t);
    expect(mid, greaterThan(2.6)); // 진행 중 (easeOut)
    expect(mid, lessThan(3));
    await t.pump(const Duration(milliseconds: 60));
    expect(_pos(t), closeTo(3, 1e-9));
  });

  testWidgets('한 번 드래그로 최대 2칸까지만 (플링 무시)', (t) async {
    final changes = await _pumpRing(t, initial: 24);
    await t.fling(find.byType(FocalRing), const Offset(-300, 0), 3000);
    await t.pumpAndSettle();
    expect(changes, [35]); // 24 → 28 → 35, 50·75 는 건너뛰지 않음
  });

  testWidgets('오른쪽으로 끌면 더 넓은 화각', (t) async {
    final changes = await _pumpRing(t, initial: 50);
    await t.dragFrom(const Offset(180, 30), const Offset(70, 0));
    await t.pumpAndSettle();
    expect(changes, [35]);
  });

  testWidgets('양 끝을 넘지 않는다', (t) async {
    final changes = await _pumpRing(t, initial: 75);
    await t.dragFrom(const Offset(180, 30), const Offset(-120, 0));
    await t.pumpAndSettle();
    expect(changes, isEmpty);
    expect(_pos(t), closeTo(4, 1e-9));
  });

  testWidgets('숫자 탭 → 그 값으로 이동', (t) async {
    final changes = await _pumpRing(t);
    // 35 선택 시 28 은 x=116
    await t.tapAt(const Offset(116, 34));
    await t.pumpAndSettle();
    expect(changes, [28]);
    expect(_pos(t), closeTo(1, 1e-9));
  });

  testWidgets('전면 카메라(비활성): 드래그·탭 무시', (t) async {
    final changes = await _pumpRing(t, enabled: false);
    await t.dragFrom(const Offset(180, 30), const Offset(-64, 0));
    await t.tapAt(const Offset(116, 34));
    await t.pumpAndSettle();
    expect(changes, isEmpty);
    final op = t.widget<Opacity>(
      find
          .descendant(
            of: find.byType(FocalRing),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(op.opacity, closeTo(0.38, 1e-9));
  });

  testWidgets('접근성: 화각 adjustable, 값·증감 값', (t) async {
    await _pumpRing(t);
    final handle = t.ensureSemantics();
    final node = t.getSemantics(find.byType(FocalRing));
    expect(node.label, '화각');
    expect(node.value, '35밀리미터 Story');
    expect(node.increasedValue, '50밀리미터 Eye');
    expect(node.decreasedValue, '28밀리미터 Snap');
    handle.dispose();
  });
}
