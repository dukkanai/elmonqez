class ParallelDiagramPoint {
  ParallelDiagramPoint({
    required this.id,
    required this.x,
    required this.y,
    this.labelAr,
  });

  final String id;
  final double x;
  final double y;
  final String? labelAr;
}

class ParallelDiagramLine {
  ParallelDiagramLine({
    required this.from,
    required this.to,
    this.kind = 'line',
  });

  final String from;
  final String to;
  final String kind;
}

class ParallelDiagramAngleArc {
  ParallelDiagramAngleArc({
    required this.vertex,
    required this.from,
    required this.to,
    this.labelAr,
    this.radius,
  });

  final String vertex;
  final String from;
  final String to;
  final String? labelAr;
  final double? radius;
}

class ParallelDiagramMark {
  ParallelDiagramMark({
    required this.from,
    required this.to,
    required this.count,
  });

  final String from;
  final String to;
  final int count;
}

class ParallelDiagramRightAngle {
  ParallelDiagramRightAngle({
    required this.vertex,
    required this.a,
    required this.b,
    this.size,
  });

  final String vertex;
  final String a;
  final String b;
  final double? size;
}

class ParallelDiagramTextLabel {
  ParallelDiagramTextLabel({
    required this.x,
    required this.y,
    required this.textAr,
  });

  final double x;
  final double y;
  final String textAr;
}

class ParallelDiagramSpec {
  ParallelDiagramSpec({
    required this.points,
    required this.lines,
    this.width = 320,
    this.height = 220,
    this.angleArcs = const <ParallelDiagramAngleArc>[],
    this.parallelMarks = const <ParallelDiagramMark>[],
    this.rightAngleMarks = const <ParallelDiagramRightAngle>[],
    this.textLabels = const <ParallelDiagramTextLabel>[],
  });

  final double width;
  final double height;
  final List<ParallelDiagramPoint> points;
  final List<ParallelDiagramLine> lines;
  final List<ParallelDiagramAngleArc> angleArcs;
  final List<ParallelDiagramMark> parallelMarks;
  final List<ParallelDiagramRightAngle> rightAngleMarks;
  final List<ParallelDiagramTextLabel> textLabels;

  static ParallelDiagramSpec? fromMap(Map<String, Object?> map) {
    final kind = map['kind'];
    if (kind != 'parallel_geom') return null;

    final pointsRaw = map['points'];
    final linesRaw = map['lines'];
    if (pointsRaw is! List || linesRaw is! List) return null;

    final points = <ParallelDiagramPoint>[];
    for (final entry in pointsRaw) {
      if (entry is! Map) continue;
      final id = '${entry['id'] ?? ''}'.trim();
      final x = _toDouble(entry['x']);
      final y = _toDouble(entry['y']);
      if (id.isEmpty || x == null || y == null) continue;
      points.add(
        ParallelDiagramPoint(
          id: id,
          x: x,
          y: y,
          labelAr: _readText(entry['label_ar']),
        ),
      );
    }

    final lines = <ParallelDiagramLine>[];
    for (final entry in linesRaw) {
      if (entry is! Map) continue;
      final from = '${entry['from'] ?? ''}'.trim();
      final to = '${entry['to'] ?? ''}'.trim();
      if (from.isEmpty || to.isEmpty) continue;
      lines.add(
        ParallelDiagramLine(
          from: from,
          to: to,
          kind: _readText(entry['kind']) ?? 'line',
        ),
      );
    }

    if (points.isEmpty || lines.isEmpty) return null;

    final arcs = <ParallelDiagramAngleArc>[];
    final angleRaw = map['angle_arcs'];
    if (angleRaw is List) {
      for (final entry in angleRaw) {
        if (entry is! Map) continue;
        final vertex = '${entry['vertex'] ?? ''}'.trim();
        final from = '${entry['from'] ?? ''}'.trim();
        final to = '${entry['to'] ?? ''}'.trim();
        if (vertex.isEmpty || from.isEmpty || to.isEmpty) continue;
        arcs.add(
          ParallelDiagramAngleArc(
            vertex: vertex,
            from: from,
            to: to,
            labelAr: _readText(entry['label_ar']),
            radius: _toDouble(entry['radius']),
          ),
        );
      }
    }

    final marks = <ParallelDiagramMark>[];
    final marksRaw = map['parallel_marks'];
    if (marksRaw is List) {
      for (final entry in marksRaw) {
        if (entry is! Map) continue;
        final from = '${entry['from'] ?? ''}'.trim();
        final to = '${entry['to'] ?? ''}'.trim();
        final count = _toInt(entry['count']) ?? 1;
        if (from.isEmpty || to.isEmpty) continue;
        marks.add(
          ParallelDiagramMark(from: from, to: to, count: count.clamp(1, 2)),
        );
      }
    }

    final rightAngles = <ParallelDiagramRightAngle>[];
    final raRaw = map['right_angle_marks'];
    if (raRaw is List) {
      for (final entry in raRaw) {
        if (entry is! Map) continue;
        final vertex = '${entry['vertex'] ?? ''}'.trim();
        final a = '${entry['a'] ?? ''}'.trim();
        final b = '${entry['b'] ?? ''}'.trim();
        if (vertex.isEmpty || a.isEmpty || b.isEmpty) continue;
        rightAngles.add(
          ParallelDiagramRightAngle(
            vertex: vertex,
            a: a,
            b: b,
            size: _toDouble(entry['size']),
          ),
        );
      }
    }

    final labels = <ParallelDiagramTextLabel>[];
    final labelsRaw = map['text_labels'];
    if (labelsRaw is List) {
      for (final entry in labelsRaw) {
        if (entry is! Map) continue;
        final x = _toDouble(entry['x']);
        final y = _toDouble(entry['y']);
        final text = _readText(entry['text_ar']);
        if (x == null || y == null || text == null) continue;
        labels.add(ParallelDiagramTextLabel(x: x, y: y, textAr: text));
      }
    }

    return ParallelDiagramSpec(
      width: _toDouble(map['w']) ?? 320,
      height: _toDouble(map['h']) ?? 220,
      points: points,
      lines: lines,
      angleArcs: arcs,
      parallelMarks: marks,
      rightAngleMarks: rightAngles,
      textLabels: labels,
    );
  }

  static String? _readText(Object? value) {
    final text = value == null ? '' : '$value';
    final clean = text.trim();
    return clean.isEmpty ? null : clean;
  }

  static int? _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('${value ?? ''}');
  }

  static double? _toDouble(Object? value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? ''}');
  }
}
