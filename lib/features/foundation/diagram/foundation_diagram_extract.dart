import 'parallel_diagram_spec.dart';

class FoundationDiagramPayload {
  FoundationDiagramPayload({required this.spec, required this.altAr});

  final ParallelDiagramSpec spec;
  final String? altAr;
}

FoundationDiagramPayload? extractFoundationDiagram(
  Map<String, Object?>? params,
) {
  if (params == null) return null;

  final directSpec = params['diagram_spec'];
  if (directSpec is Map) {
    final spec = _parseSpec(
      Map<String, Object?>.from(directSpec.cast<Object?, Object?>()),
    );
    if (spec != null) {
      return FoundationDiagramPayload(
        spec: spec,
        altAr: _cleanText(params['diagram_alt_ar']),
      );
    }
  }

  final nested = params['params'];
  if (nested is Map) {
    final nestedMap = Map<String, Object?>.from(
      nested.cast<Object?, Object?>(),
    );
    final nestedSpec = nestedMap['diagram_spec'];
    if (nestedSpec is Map) {
      final spec = _parseSpec(
        Map<String, Object?>.from(nestedSpec.cast<Object?, Object?>()),
      );
      if (spec != null) {
        return FoundationDiagramPayload(
          spec: spec,
          altAr: _cleanText(nestedMap['diagram_alt_ar']),
        );
      }
    }
  }

  return null;
}

String? _cleanText(Object? value) {
  final text = value == null ? '' : '$value';
  final clean = text.trim();
  return clean.isEmpty ? null : clean;
}

ParallelDiagramSpec? _parseSpec(Map<String, Object?> map) {
  final parallel = ParallelDiagramSpec.fromMap(map);
  if (parallel != null) return parallel;

  final kind = _cleanText(map['kind']) ?? '';
  if (!(kind.startsWith('rect_') || kind == 'wire_rect_triangle')) {
    return null;
  }

  final width = _toDouble(map['width']) ?? 320;
  final height = _toDouble(map['height']) ?? 220;
  const x = 55.0;
  const y = 45.0;
  const rw = 210.0;
  const rh = 130.0;

  final labels = _parseLabels(map['labels_ar']);
  final points = <ParallelDiagramPoint>[
    ParallelDiagramPoint(id: 'a', x: x, y: y, labelAr: labels.$1),
    ParallelDiagramPoint(id: 'b', x: x + rw, y: y, labelAr: labels.$2),
    ParallelDiagramPoint(id: 'c', x: x + rw, y: y + rh, labelAr: labels.$3),
    ParallelDiagramPoint(id: 'd', x: x, y: y + rh, labelAr: labels.$4),
  ];

  final lines = <ParallelDiagramLine>[
    ParallelDiagramLine(from: 'a', to: 'b'),
    ParallelDiagramLine(from: 'b', to: 'c'),
    ParallelDiagramLine(from: 'c', to: 'd'),
    ParallelDiagramLine(from: 'd', to: 'a'),
  ];
  final rightAngles = <ParallelDiagramRightAngle>[];
  final labelsText = <ParallelDiagramTextLabel>[];

  if (kind == 'rect_diagonals' || kind == 'rect_two_triangles') {
    lines.add(ParallelDiagramLine(from: 'a', to: 'c', kind: 'helper'));
    lines.add(ParallelDiagramLine(from: 'b', to: 'd', kind: 'helper'));
  }
  if (kind == 'wire_rect_triangle') {
    points.add(
      ParallelDiagramPoint(
        id: 'e',
        x: x + rw + 20,
        y: y + rh,
        labelAr: labels.$5,
      ),
    );
    lines.add(ParallelDiagramLine(from: 'c', to: 'e'));
  }
  if (kind == 'rect_minus_right_triangle') {
    points.add(
      ParallelDiagramPoint(
        id: 'e',
        x: x + rw - 70,
        y: y + rh,
        labelAr: labels.$5,
      ),
    );
    points.add(
      ParallelDiagramPoint(
        id: 'f',
        x: x + rw,
        y: y + rh - 50,
        labelAr: labels.$6,
      ),
    );
    lines.add(ParallelDiagramLine(from: 'e', to: 'c', kind: 'helper'));
    lines.add(ParallelDiagramLine(from: 'c', to: 'f', kind: 'helper'));
    lines.add(ParallelDiagramLine(from: 'f', to: 'e', kind: 'helper'));
    rightAngles.add(
      ParallelDiagramRightAngle(vertex: 'c', a: 'e', b: 'f', size: 8),
    );
  }
  if (kind == 'rect_basic' || kind == 'rect_partition') {
    rightAngles.add(
      ParallelDiagramRightAngle(vertex: 'a', a: 'b', b: 'd', size: 8),
    );
  }

  final lengthAr = _cleanText(map['length_ar']);
  if (lengthAr != null) {
    labelsText.add(
      ParallelDiagramTextLabel(x: x + rw / 2, y: y - 18, textAr: lengthAr),
    );
  }
  final widthAr = _cleanText(map['width_ar']);
  if (widthAr != null) {
    labelsText.add(
      ParallelDiagramTextLabel(x: x - 18, y: y + rh / 2, textAr: widthAr),
    );
  }
  final ratioAr = _cleanText(map['ratio_ar']);
  if (ratioAr != null) {
    labelsText.add(
      ParallelDiagramTextLabel(x: x + rw / 2, y: y + rh + 18, textAr: ratioAr),
    );
  }

  return ParallelDiagramSpec(
    width: width,
    height: height,
    points: points,
    lines: lines,
    rightAngleMarks: rightAngles,
    textLabels: labelsText,
  );
}

(String?, String?, String?, String?, String?, String?) _parseLabels(
  Object? raw,
) {
  if (raw is! List) {
    return ('أ', 'ب', 'ج', 'د', 'هـ', 'و');
  }
  final l = raw.map((e) => _cleanText(e)).toList(growable: false);
  String pick(int i, String fallback) {
    if (i < 0 || i >= l.length) return fallback;
    return l[i] ?? fallback;
  }

  return (
    pick(0, 'أ'),
    pick(1, 'ب'),
    pick(2, 'ج'),
    pick(3, 'د'),
    pick(4, 'هـ'),
    pick(5, 'و'),
  );
}

double? _toDouble(Object? value) {
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is num) return value.toDouble();
  return double.tryParse('${value ?? ''}');
}
