import 'package:flutter/material.dart';

enum BoardLayerMode {
  singleBottom, // طبقة نحاسية سفلية واحدة فقط
  twoLayers,    // طبقة علوية + سفلية
}

class LayerColorConfig {
  Color bottomCopper;
  Color topCopper;
  Color silkscreen;
  Color boardMask;

  LayerColorConfig({
    this.bottomCopper = Colors.blue,
    this.topCopper = Colors.red,
    this.silkscreen = Colors.white,
    this.boardMask = const Color(0xFF161B22),
  });
}

class PlacedPart {
  final String instanceId;
  final String partId;
  final String refDes;     // مثال: R1, C1, U1
  final String value;      // مثال: 10k, 100uF, NE555
  Offset schematicPos;
  Offset pcbPosMm;
  double rotationDeg;
  bool mirrorText;

  PlacedPart({
    required this.instanceId,
    required this.partId,
    required this.refDes,
    required this.value,
    required this.schematicPos,
    required this.pcbPosMm,
    this.rotationDeg = 0,
    this.mirrorText = false,
  });
}

class NetWire {
  final String id;
  final String fromRef;
  final int fromPin;
  final String toRef;
  final int toPin;
  final bool useJumper; // سلك قفز عند الطبقة الواحدة عند الحاجة

  const NetWire({
    required this.id,
    required this.fromRef,
    required this.fromPin,
    required this.toRef,
    required this.toPin,
    this.useJumper = false,
  });
}

class PcbTrack {
  final String id;
  final bool isTopLayer;
  final double widthMm;
  final List<Offset> pointsMm;

  const PcbTrack({
    required this.id,
    required this.isTopLayer,
    required this.widthMm,
    required this.pointsMm,
  });
}

class PcbProject {
  String name;
  double boardWidthMm;
  double boardHeightMm;
  BoardLayerMode layerMode;
  LayerColorConfig colors;
  final List<PlacedPart> parts = [];
  final List<NetWire> wires = [];
  final List<PcbTrack> tracks = [];
  bool simulationRunning = false;

  PcbProject({
    required this.name,
    this.boardWidthMm = 80,
    this.boardHeightMm = 60,
    this.layerMode = BoardLayerMode.singleBottom,
    LayerColorConfig? colors,
  }) : colors = colors ?? LayerColorConfig();
}
