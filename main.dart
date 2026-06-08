import 'package:flutter/material.dart';

void main() => runApp(const SolarApp());

class SolarApp extends StatelessWidget {
  const SolarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '세종시 태양광 수익 계산기',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFFF5A623),
        useMaterial3: true,
      ),
      home: const CalculatorPage(),
    );
  }
}

// ── 고정/기본 파라미터 (이 값만 바꾸면 가정 변경 가능) ──
const double kPR = 0.8; // 시스템 성능 계수(고정)
const double kIrradiation = 1387.0; // 세종 연간 일사량 kWh/㎡ (KMA ASOS_239, 2025)
const double kPricePerKwh = 150.0; // 판매단가 SMP+REC 원/kWh
const double kCostPerKw = 1090000.0; // 설치단가 원/kW
const double kShareRate = 1.0; // 주민 배분율 (신안 모델은 약 0.3)
const double kStc = 1.0; // STC 1kW/㎡

// 패널 타입별 대표 효율(라벨 범위의 중간값)
const Map<String, double> kPanelTypes = {
  '구형 다결정 (15~18%)': 0.165,
  '단결정 (18~22%)': 0.20,
  '최신 n-type (22~25%)': 0.235,
};

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  String _region = '세종특별자치시';
  String _panel = '단결정 (18~22%)';
  final _areaCtrl = TextEditingController(text: '10000');
  final _popCtrl = TextEditingController(text: '287');

  double get _area => double.tryParse(_areaCtrl.text) ?? 0;
  int get _population => int.tryParse(_popCtrl.text) ?? 0;
  double get _efficiency => kPanelTypes[_panel]!;

  // 연간 발전량 = 면적 × 효율 × 일사량 × PR
  double get _annualKwh => _area * _efficiency * kIrradiation * kPR;
  double get _capacityKw => _area * _efficiency * kStc;
  double get _revenue => _annualKwh * kPricePerKwh;
  double get _monthlyIncome =>
      _population > 0 ? _revenue * kShareRate / _population / 12 : 0;
  double get _payback =>
      _revenue > 0 ? (_capacityKw * kCostPerKw) / _revenue : 0;

  String _comma(num v) {
    final s = v.round().toString();
    final b = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }

  @override
  void dispose() {
    _areaCtrl.dispose();
    _popCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('세종시 태양광 수익 계산기')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _label('지역'),
          DropdownButtonFormField<String>(
            value: _region,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(
                  value: '세종특별자치시', child: Text('세종특별자치시')),
            ],
            onChanged: (v) => setState(() => _region = v!),
          ),
          const SizedBox(height: 20),
          _label('유휴부지 면적'),
          TextField(
            controller: _areaCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                border: OutlineInputBorder(), suffixText: '㎡'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 20),
          _label('패널 타입'),
          DropdownButtonFormField<String>(
            value: _panel,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: kPanelTypes.keys
                .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                .toList(),
            onChanged: (v) => setState(() => _panel = v!),
          ),
          const SizedBox(height: 20),
          _label('대상 주민 수'),
          TextField(
            controller: _popCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                border: OutlineInputBorder(), suffixText: '명'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 28),
          _ResultPanel(rows: [
            _Row('유휴부지', '${_comma(_area)} ㎡'),
            _Row('예상 발전량',
                '${(_annualKwh / 1000).toStringAsFixed(1)} MWh/년'),
            _Row('예상 수익', '${(_revenue / 1e8).toStringAsFixed(1)}억원/년'),
            _Row('주민 수', '$_population명'),
            _Row('예상 기본소득', '월 ${_comma(_monthlyIncome)}원/인',
                highlight: true),
            _Row('투자 회수 기간', '${_payback.toStringAsFixed(1)}년'),
          ]),
        ],
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w500)),
      );
}

class _Row {
  final String label;
  final String value;
  final bool highlight;
  _Row(this.label, this.value, {this.highlight = false});
}

class _ResultPanel extends StatelessWidget {
  final List<_Row> rows;
  const _ResultPanel({required this.rows});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          children: [
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(r.label,
                        style: TextStyle(
                            color: scheme.onSurfaceVariant, fontSize: 15)),
                    Text(r.value,
                        style: TextStyle(
                          fontSize: r.highlight ? 20 : 17,
                          fontWeight: FontWeight.w600,
                          color: r.highlight ? scheme.primary : null,
                        )),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
