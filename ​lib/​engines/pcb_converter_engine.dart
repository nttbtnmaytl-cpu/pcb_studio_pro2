import 'dart:math';
import 'package:flutter/material.dart';
import '../models/pcb_project_models.dart';

class PcbConverterEngine {
  /// تحويل المخطط والتوصيلات إلى مسارات PCB بنقرة واحدة
  void convertSchematicToPcb(PcbProject project) {
    project.tracks.clear();

    if (project.parts.isEmpty) return;

    // 1. توزيع القطع داخل حدود اللوحة بالمليمتر إذا لم تكن موزعة
    final cols = max(1, sqrt(project.parts.length).ceil());
    const spacingX = 18.0;
    const spacingY = 16.0;
    const startX = 14.0;
    const startY = 14.0;

    for (var i = 0; i < project.parts.length; i++) {
      final part = project.parts[i];
      if (part.pcbPosMm == Offset.zero) {
        final r = i ~/ cols;
        final c = i % cols;
        part.pcbPosMm = Offset(
          (startX + c * spacingX).clamp(6.0, max(6.0, project.boardWidthMm - 6.0)),
          (startY + r * spacingY).clamp(6.0, max(6.0, project.boardHeightMm - 6.0)),
        );
      }
    }

    final partMap = {for (final p in project.parts) p.refDes: p};

    // 2. توليد المسارات من التوصيلات (NetWire)
    for (var i = 0; i < project.wires.length; i++) {
      final wire = project.wires[i];
      final fromPart = partMap[wire.fromRef];
      final toPart = partMap[wire.toRef];
      if (fromPart == null || toPart == null) continue;

      final start = _pinOffsetMm(fromPart, wire.fromPin);
      final end = _pinOffsetMm(toPart, wire.toPin);

      // نقطة زاوية L-shaped لتقليل التقاطعات
      final elbow = Offset(end.dx, start.dy);

      final bool useTopLayer =
          project.layerMode == BoardLayerMode.twoLayers && (i % 3 == 1);

      project.tracks.add(
        PcbTrack(
          id: 'trk_${wire.id}_$i',
          isTopLayer: useTopLayer,
          widthMm: 0.8,
          pointsMm: [start, elbow, end],
        ),
      );
    }
  }

  Offset _pinOffsetMm(PlacedPart part, int pinIndex) {
    final spread = ((pinIndex % 4) - 1.5) * 2.54;
    return Offset(
      (part.pcbPosMm.dx + spread).clamp(2.0, part.pcbPosMm.dx + 40.0),
      part.pcbPosMm.dy,
    );
  }
}
