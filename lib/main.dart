import 'dart:math' as math;

import 'package:flutter/material.dart';

void main() {
  runApp(const XiaobaiyueApp());
}

enum PeakFilter { all, checkedIn, unchecked }

enum InuyashaSceneState {
  readyToDepart,
  celebrating,
  summitCompleted,
  searchEmpty,
}

class MountainPeak {
  MountainPeak({
    required this.code,
    required this.name,
    required this.region,
    required this.elevation,
  });

  final String code;
  final String name;
  final String region;
  final int elevation;
  bool isCheckedIn = false;
  DateTime? checkedInAt;
}

class XiaobaiyueApp extends StatelessWidget {
  const XiaobaiyueApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '台灣小百岳打卡系統',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF155E4B),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F7F5),
      ),
      home: const XiaobaiyueHomePage(),
    );
  }
}

class XiaobaiyueHomePage extends StatefulWidget {
  const XiaobaiyueHomePage({super.key});

  @override
  State<XiaobaiyueHomePage> createState() => _XiaobaiyueHomePageState();
}

class _XiaobaiyueHomePageState extends State<XiaobaiyueHomePage> {
  final TextEditingController _searchController = TextEditingController();
  late final List<MountainPeak> _peaks;
  String _searchQuery = '';
  PeakFilter _filter = PeakFilter.all;
  String? _lastCheckedPeakName;

  @override
  void initState() {
    super.initState();
    _peaks = _buildInitialPeaks();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _checkedCount => _peaks.where((peak) => peak.isCheckedIn).length;

  List<MountainPeak> get _filteredPeaks {
    final query = _searchQuery.trim().toLowerCase();
    return _peaks.where((peak) {
      final matchesFilter = switch (_filter) {
        PeakFilter.all => true,
        PeakFilter.checkedIn => peak.isCheckedIn,
        PeakFilter.unchecked => !peak.isCheckedIn,
      };
      if (!matchesFilter) {
        return false;
      }
      if (query.isEmpty) {
        return true;
      }
      return peak.name.toLowerCase().contains(query) ||
          peak.region.toLowerCase().contains(query) ||
          peak.code.toLowerCase().contains(query);
    }).toList();
  }

  InuyashaSceneState _resolveSceneState({
    required int checkedCount,
    required int totalCount,
    required bool hasVisiblePeaks,
  }) {
    if (!hasVisiblePeaks) {
      return InuyashaSceneState.searchEmpty;
    }
    if (totalCount > 0 && checkedCount >= totalCount) {
      return InuyashaSceneState.summitCompleted;
    }
    if (checkedCount > 0) {
      return InuyashaSceneState.celebrating;
    }
    return InuyashaSceneState.readyToDepart;
  }

  void _toggleCheckIn(MountainPeak peak) {
    setState(() {
      peak.isCheckedIn = !peak.isCheckedIn;
      peak.checkedInAt = peak.isCheckedIn ? DateTime.now() : null;
      if (peak.isCheckedIn) {
        _lastCheckedPeakName = peak.name;
      } else if (_lastCheckedPeakName == peak.name) {
        _lastCheckedPeakName = null;
      }
    });
  }

  Future<void> _confirmResetAll() async {
    if (_checkedCount == 0) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('重設全部打卡狀態'),
          content: const Text('確定要清除所有已打卡的紀錄嗎？此動作無法復原。'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB91C1C),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('確定重設'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      for (final peak in _peaks) {
        peak.isCheckedIn = false;
        peak.checkedInAt = null;
      }
      _lastCheckedPeakName = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('已重設全部小百岳打卡紀錄'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _clearSearchAndFilter() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _filter = PeakFilter.all;
    });
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  String _formatElevation(int elevation) {
    final text = elevation.toString();
    if (text.length <= 3) {
      return '$text m';
    }
    final prefix = text.substring(0, text.length - 3);
    final suffix = text.substring(text.length - 3);
    return '$prefix,$suffix m';
  }

  @override
  Widget build(BuildContext context) {
    final totalCount = _peaks.length;
    final checkedCount = _checkedCount;
    final uncheckedCount = totalCount - checkedCount;
    final progress = totalCount == 0 ? 0.0 : checkedCount / totalCount;
    final visiblePeaks = _filteredPeaks;
    final sceneState = _resolveSceneState(
      checkedCount: checkedCount,
      totalCount: totalCount,
      hasVisiblePeaks: visiblePeaks.isNotEmpty,
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: const Color(0xFFE5E7EB),
          ),
        ),
        title: const Text(
          '台灣小百岳打卡系統',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: Color(0xFF18201D),
          ),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: checkedCount > 0 ? _confirmResetAll : null,
              icon: const Icon(Icons.restart_alt, size: 18),
              label: const Text('全部重設'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFB91C1C),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _StatusIllustrationCard(
                      sceneState: sceneState,
                      checkedCount: checkedCount,
                      totalCount: totalCount,
                      progress: progress,
                      lastCheckedPeakName: _lastCheckedPeakName,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (String value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: '搜尋山名、編號或地區（例如：大屯山、台北）',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                tooltip: '清除搜尋',
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                  });
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF155E4B),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<PeakFilter>(
                      showSelectedIcon: false,
                      segments: <ButtonSegment<PeakFilter>>[
                        ButtonSegment<PeakFilter>(
                          value: PeakFilter.all,
                          label: Text('全部 ($totalCount)'),
                        ),
                        ButtonSegment<PeakFilter>(
                          value: PeakFilter.checkedIn,
                          label: Text('已打卡 ($checkedCount)'),
                        ),
                        ButtonSegment<PeakFilter>(
                          value: PeakFilter.unchecked,
                          label: Text('未打卡 ($uncheckedCount)'),
                        ),
                      ],
                      selected: <PeakFilter>{_filter},
                      onSelectionChanged: (Set<PeakFilter> selection) {
                        setState(() {
                          _filter = selection.first;
                        });
                      },
                      style: SegmentedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF334155),
                        selectedBackgroundColor: const Color(0xFF155E4B),
                        selectedForegroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: visiblePeaks.isEmpty
                    ? _EmptyPeakList(onResetFilter: _clearSearchAndFilter)
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: visiblePeaks.length,
                        separatorBuilder: (BuildContext context, int index) =>
                            const SizedBox(height: 10),
                        itemBuilder: (BuildContext context, int index) {
                          final peak = visiblePeaks[index];
                          return _PeakCard(
                            peak: peak,
                            elevationText: _formatElevation(peak.elevation),
                            dateText: peak.checkedInAt != null
                                ? _formatDate(peak.checkedInAt!)
                                : null,
                            onToggle: () => _toggleCheckIn(peak),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusIllustrationCard extends StatelessWidget {
  const _StatusIllustrationCard({
    required this.sceneState,
    required this.checkedCount,
    required this.totalCount,
    required this.progress,
    required this.lastCheckedPeakName,
  });

  final InuyashaSceneState sceneState;
  final int checkedCount;
  final int totalCount;
  final double progress;
  final String? lastCheckedPeakName;

  String get _sceneCaption {
    switch (sceneState) {
      case InuyashaSceneState.readyToDepart:
        return '犬夜叉・林道整裝出發';
      case InuyashaSceneState.celebrating:
        return '犬夜叉・登頂熱血歡呼';
      case InuyashaSceneState.summitCompleted:
        return '犬夜叉・群峰完登制霸';
      case InuyashaSceneState.searchEmpty:
        return '犬夜叉・疑惑尋路中';
    }
  }

  String get _sceneMessage {
    switch (sceneState) {
      case InuyashaSceneState.readyToDepart:
        return '林間山徑已經在前方展開！挑選第一座台灣小百岳，按下「打卡」出發吧。';
      case InuyashaSceneState.celebrating:
        if (lastCheckedPeakName != null) {
          return '太漂亮了！成功攻克「$lastCheckedPeakName」，已累計完登 $checkedCount 座，繼續邁向下一座高峰！';
        }
        return '氣勢正旺！目前已完成 $checkedCount / $totalCount 座小百岳，保持節奏穩步前行！';
      case InuyashaSceneState.summitCompleted:
        return '100% 全數制霸！站在雲海之巔迎著山風，這百座台灣小百岳的足跡全是你的榮耀！';
      case InuyashaSceneState.searchEmpty:
        return '咦？這條山路好像找不到目標⋯⋯試著更換搜尋關鍵字或切回「全部」篩選看看吧！';
    }
  }

  Color get _accentColor {
    switch (sceneState) {
      case InuyashaSceneState.readyToDepart:
        return const Color(0xFF155E4B);
      case InuyashaSceneState.celebrating:
        return const Color(0xFFB91C1C);
      case InuyashaSceneState.summitCompleted:
        return const Color(0xFFB45309);
      case InuyashaSceneState.searchEmpty:
        return const Color(0xFF475569);
    }
  }

  @override
  Widget build(BuildContext context) {
    final percentage = (progress * 100).toStringAsFixed(0);
    final isCompact = MediaQuery.of(context).size.width < 560;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: isCompact ? 110 : 148,
              height: isCompact ? 88 : 104,
              child: CustomPaint(
                painter: _InuyashaScenePainter(sceneState: sceneState),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _sceneCaption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$checkedCount / $totalCount 座（$percentage%）',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF155E4B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _sceneMessage,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(999),
                  backgroundColor: const Color(0xFFE6EBE8),
                  color: const Color(0xFF155E4B),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InuyashaScenePainter extends CustomPainter {
  const _InuyashaScenePainter({required this.sceneState});

  final InuyashaSceneState sceneState;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRect(rect);

    _paintBackdrop(canvas, size);
    _paintCharacter(canvas, size);
    _paintContextEffects(canvas, size);

    final borderPaint = Paint()
      ..color = const Color(0x220F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(rect.deflate(0.75), borderPaint);

    canvas.restore();
  }

  void _paintBackdrop(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final List<Color> skyColors = switch (sceneState) {
      InuyashaSceneState.readyToDepart => const <Color>[
          Color(0xFFD6EFE4),
          Color(0xFFF3FBF7),
        ],
      InuyashaSceneState.celebrating => const <Color>[
          Color(0xFFFFE4C4),
          Color(0xFFFFF7ED),
        ],
      InuyashaSceneState.summitCompleted => const <Color>[
          Color(0xFFFDE68A),
          Color(0xFFFCA5A5),
        ],
      InuyashaSceneState.searchEmpty => const <Color>[
          Color(0xFFE2E8F0),
          Color(0xFFF8FAFC),
        ],
    };

    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: skyColors,
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, skyPaint);

    if (sceneState == InuyashaSceneState.summitCompleted) {
      final sunPaint = Paint()..color = const Color(0xCCFFFBEB);
      canvas.drawCircle(Offset(w * 0.78, h * 0.28), h * 0.22, sunPaint);
    } else if (sceneState == InuyashaSceneState.celebrating) {
      final rayPaint = Paint()
        ..color = const Color(0x44FDBA74)
        ..strokeWidth = 2.0;
      final center = Offset(w * 0.48, h * 0.45);
      for (int i = 0; i < 10; i++) {
        final angle = (i * math.pi) / 5;
        final start = Offset(
          center.dx + math.cos(angle) * w * 0.18,
          center.dy + math.sin(angle) * h * 0.20,
        );
        final end = Offset(
          center.dx + math.cos(angle) * w * 0.56,
          center.dy + math.sin(angle) * h * 0.56,
        );
        canvas.drawLine(start, end, rayPaint);
      }
    }

    final farMountainColor = switch (sceneState) {
      InuyashaSceneState.readyToDepart => const Color(0xFF7BB39D),
      InuyashaSceneState.celebrating => const Color(0xFF93C5FD),
      InuyashaSceneState.summitCompleted => const Color(0xFF9A3412),
      InuyashaSceneState.searchEmpty => const Color(0xFF94A3B8),
    };

    final farHill = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.66)
      ..lineTo(w * 0.22, h * 0.44)
      ..lineTo(w * 0.42, h * 0.60)
      ..lineTo(w * 0.70, h * 0.38)
      ..lineTo(w, h * 0.58)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(farHill, Paint()..color = farMountainColor);

    if (sceneState == InuyashaSceneState.readyToDepart) {
      final treePaint = Paint()..color = const Color(0xFF1E5641);
      _drawPineTree(canvas, Offset(w * 0.14, h * 0.78), h * 0.34, treePaint);
      _drawPineTree(canvas, Offset(w * 0.87, h * 0.80), h * 0.30, treePaint);

      final trailFloor = Path()
        ..moveTo(0, h)
        ..lineTo(0, h * 0.78)
        ..quadraticBezierTo(w * 0.5, h * 0.70, w, h * 0.80)
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(trailFloor, Paint()..color = const Color(0xFF2E7D5B));

      final pathRibbon = Path()
        ..moveTo(w * 0.34, h)
        ..quadraticBezierTo(w * 0.48, h * 0.83, w * 0.62, h * 0.77)
        ..lineTo(w * 0.70, h * 0.78)
        ..quadraticBezierTo(w * 0.58, h * 0.86, w * 0.56, h)
        ..close();
      canvas.drawPath(pathRibbon, Paint()..color = const Color(0xFFE7D3B0));
    } else if (sceneState == InuyashaSceneState.summitCompleted) {
      final cloudPaint = Paint()..color = const Color(0xDDF8FAFC);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.22, h * 0.77), width: w * 0.48, height: h * 0.20),
        cloudPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.74, h * 0.75), width: w * 0.52, height: h * 0.22),
        cloudPaint,
      );

      final summitRock = Path()
        ..moveTo(w * 0.16, h)
        ..lineTo(w * 0.30, h * 0.76)
        ..lineTo(w * 0.66, h * 0.74)
        ..lineTo(w * 0.80, h)
        ..close();
      canvas.drawPath(summitRock, Paint()..color = const Color(0xFF475569));
    } else {
      final groundColor = sceneState == InuyashaSceneState.searchEmpty
          ? const Color(0xFFCBD5E1)
          : const Color(0xFF4D7C66);
      canvas.drawRect(
        Rect.fromLTWH(0, h * 0.78, w, h * 0.22),
        Paint()..color = groundColor,
      );
    }
  }

  void _drawPineTree(
    Canvas canvas,
    Offset base,
    double height,
    Paint paint,
  ) {
    final halfW = height * 0.42;
    final top = Offset(base.dx, base.dy - height);
    final tree = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(base.dx - halfW, base.dy)
      ..lineTo(base.dx + halfW, base.dy)
      ..close();
    canvas.drawPath(tree, paint);
  }

  void _paintCharacter(Canvas canvas, Size size) {
    final cx = size.width * 0.48;
    final cy = size.height * 0.56;
    final scale = size.height / 104.0;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale);

    if (sceneState == InuyashaSceneState.searchEmpty) {
      canvas.rotate(-0.06);
    }

    final outline = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;

    final windOffset = sceneState == InuyashaSceneState.summitCompleted ? 9.0 : 2.0;
    final backHair = Path()
      ..moveTo(-18, -16)
      ..quadraticBezierTo(-26 - windOffset * 0.5, 6, -21 - windOffset, 22)
      ..lineTo(-10, 14)
      ..lineTo(12, 14)
      ..lineTo(22 + windOffset * 0.5, 21)
      ..quadraticBezierTo(25 + windOffset * 0.3, 4, 18, -16)
      ..close();
    canvas.drawPath(backHair, Paint()..color = const Color(0xFFF1F5F9));
    canvas.drawPath(backHair, outline);

    if (sceneState == InuyashaSceneState.readyToDepart ||
        sceneState == InuyashaSceneState.summitCompleted) {
      final scabbard = Path()
        ..moveTo(-24, -22)
        ..lineTo(-19, -25)
        ..lineTo(22, 26)
        ..lineTo(17, 29)
        ..close();
      canvas.drawPath(scabbard, Paint()..color = const Color(0xFF475569));
      canvas.drawPath(scabbard, outline);
      canvas.drawCircle(
        const Offset(-22, -24),
        4.0,
        Paint()..color = const Color(0xFFFDE68A),
      );
      canvas.drawCircle(const Offset(-22, -24), 4.0, outline);
    }

    final robeWave = sceneState == InuyashaSceneState.summitCompleted ? 6.0 : 0.0;
    final robe = Path()
      ..moveTo(-16, 4)
      ..lineTo(-24 - robeWave * 0.4, 38)
      ..lineTo(24 + robeWave, 38)
      ..lineTo(16, 4)
      ..close();
    canvas.drawPath(robe, Paint()..color = const Color(0xFFDC2626));
    canvas.drawPath(robe, outline);

    final collar = Path()
      ..moveTo(-9, 4)
      ..lineTo(0, 18)
      ..lineTo(9, 4)
      ..close();
    canvas.drawPath(collar, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawPath(collar, outline);

    final sash = Rect.fromLTWH(-18, 25, 36 + robeWave * 0.3, 5);
    canvas.drawRect(sash, Paint()..color = const Color(0xFF1E293B));

    _paintArms(canvas, outline);

    final beadPaint = Paint()..color = const Color(0xFF475569);
    for (int i = -2; i <= 2; i++) {
      canvas.drawCircle(Offset(i * 4.2, 6.0 + (i.abs() * -0.5)), 1.9, beadPaint);
    }

    final face = Path()
      ..moveTo(-14, -14)
      ..lineTo(-13, -1)
      ..quadraticBezierTo(0, 10, 13, -1)
      ..lineTo(14, -14)
      ..close();
    canvas.drawPath(face, Paint()..color = const Color(0xFFFFE4CC));
    canvas.drawPath(face, outline);

    final earDroop = sceneState == InuyashaSceneState.searchEmpty ? 3.5 : 0.0;
    _paintDogEar(
      canvas: canvas,
      tip: Offset(-16, -30 + earDroop),
      baseOuter: const Offset(-18, -15),
      baseInner: const Offset(-7, -20),
      outline: outline,
    );
    _paintDogEar(
      canvas: canvas,
      tip: Offset(16, -30 - (earDroop * 0.3)),
      baseOuter: const Offset(18, -15),
      baseInner: const Offset(7, -20),
      outline: outline,
    );

    final bangs = Path()
      ..moveTo(-16, -13)
      ..quadraticBezierTo(-14, -27, 0, -27)
      ..quadraticBezierTo(14, -27, 16, -13)
      ..lineTo(11, -7)
      ..lineTo(7, -14)
      ..lineTo(2, -5)
      ..lineTo(0, -13)
      ..lineTo(-4, -5)
      ..lineTo(-8, -14)
      ..lineTo(-11, -7)
      ..close();
    canvas.drawPath(bangs, Paint()..color = const Color(0xFFF8FAFC));
    canvas.drawPath(bangs, outline);

    _paintFacialExpression(canvas, outline);

    canvas.restore();
  }

  void _paintArms(Canvas canvas, Paint outline) {
    final sleevePaint = Paint()..color = const Color(0xFFDC2626);
    final skinPaint = Paint()..color = const Color(0xFFFFE4CC);

    switch (sceneState) {
      case InuyashaSceneState.celebrating:
        final leftArm = Path()
          ..moveTo(-15, 8)
          ..lineTo(-27, -4)
          ..lineTo(-22, -8)
          ..lineTo(-12, 13)
          ..close();
        canvas.drawPath(leftArm, sleevePaint);
        canvas.drawPath(leftArm, outline);
        canvas.drawCircle(const Offset(-25, -7), 3.6, skinPaint);
        canvas.drawCircle(const Offset(-25, -7), 3.6, outline);

        final rightArm = Path()
          ..moveTo(15, 8)
          ..lineTo(27, -6)
          ..lineTo(22, -10)
          ..lineTo(12, 13)
          ..close();
        canvas.drawPath(rightArm, sleevePaint);
        canvas.drawPath(rightArm, outline);
        canvas.drawCircle(const Offset(25, -9), 3.6, skinPaint);
        canvas.drawCircle(const Offset(25, -9), 3.6, outline);
      case InuyashaSceneState.readyToDepart:
      case InuyashaSceneState.summitCompleted:
      case InuyashaSceneState.searchEmpty:
        final leftArm = Path()
          ..moveTo(-15, 7)
          ..lineTo(-22, 22)
          ..lineTo(-16, 24)
          ..lineTo(-11, 13)
          ..close();
        canvas.drawPath(leftArm, sleevePaint);
        canvas.drawPath(leftArm, outline);
        canvas.drawCircle(const Offset(-19, 24), 3.2, skinPaint);
        canvas.drawCircle(const Offset(-19, 24), 3.2, outline);

        final rightArm = Path()
          ..moveTo(15, 7)
          ..lineTo(22, 22)
          ..lineTo(16, 24)
          ..lineTo(11, 13)
          ..close();
        canvas.drawPath(rightArm, sleevePaint);
        canvas.drawPath(rightArm, outline);
        canvas.drawCircle(const Offset(19, 24), 3.2, skinPaint);
        canvas.drawCircle(const Offset(19, 24), 3.2, outline);
    }
  }

  void _paintDogEar({
    required Canvas canvas,
    required Offset tip,
    required Offset baseOuter,
    required Offset baseInner,
    required Paint outline,
  }) {
    final outerEar = Path()
      ..moveTo(baseOuter.dx, baseOuter.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(baseInner.dx, baseInner.dy)
      ..close();
    canvas.drawPath(outerEar, Paint()..color = const Color(0xFFF8FAFC));
    canvas.drawPath(outerEar, outline);

    final innerTip = Offset.lerp(baseOuter, tip, 0.72)!;
    final innerLeft = Offset.lerp(baseOuter, baseInner, 0.30)!;
    final innerRight = Offset.lerp(baseOuter, baseInner, 0.75)!;
    final innerEar = Path()
      ..moveTo(innerLeft.dx, innerLeft.dy)
      ..lineTo(innerTip.dx, innerTip.dy)
      ..lineTo(innerRight.dx, innerRight.dy)
      ..close();
    canvas.drawPath(innerEar, Paint()..color = const Color(0xFFFDA4AF));
  }

  void _paintFacialExpression(Canvas canvas, Paint outline) {
    final browPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    if (sceneState == InuyashaSceneState.celebrating) {
      final happyEye = Path()
        ..moveTo(-9, -6)
        ..quadraticBezierTo(-6, -10, -3, -6)
        ..moveTo(3, -6)
        ..quadraticBezierTo(6, -10, 9, -6);
      canvas.drawPath(happyEye, browPaint);

      final grin = Path()
        ..moveTo(-4.5, 0)
        ..quadraticBezierTo(0, 5.5, 4.5, 0)
        ..close();
      canvas.drawPath(grin, Paint()..color = const Color(0xFFEF4444));
      canvas.drawPath(grin, outline);
      return;
    }

    final eyeIris = Paint()..color = const Color(0xFFD97706);
    final pupil = Paint()..color = const Color(0xFF1E293B);
    final highlight = Paint()..color = const Color(0xFFFFFFFF);

    for (final double eyeX in const <double>[-6.0, 6.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(eyeX, -6.5), width: 4.8, height: 4.4),
        highlight,
      );
      canvas.drawCircle(Offset(eyeX, -6.4), 1.9, eyeIris);
      canvas.drawCircle(Offset(eyeX, -6.4), 0.9, pupil);
      canvas.drawCircle(Offset(eyeX - 0.7, -7.2), 0.6, highlight);
    }

    if (sceneState == InuyashaSceneState.searchEmpty) {
      canvas.drawLine(const Offset(-9, -11), const Offset(-3, -10), browPaint);
      canvas.drawLine(const Offset(3, -12), const Offset(9, -10.5), browPaint);
      canvas.drawCircle(
        const Offset(0, 1.5),
        1.7,
        Paint()
          ..color = const Color(0xFF1E293B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    } else {
      canvas.drawLine(const Offset(-9, -10.5), const Offset(-3, -9), browPaint);
      canvas.drawLine(const Offset(9, -10.5), const Offset(3, -9), browPaint);
      final smirk = Path()
        ..moveTo(-3.5, 1.0)
        ..quadraticBezierTo(0, 3.2, 4.0, 0.5);
      canvas.drawPath(smirk, browPaint);
    }
  }

  void _paintContextEffects(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    switch (sceneState) {
      case InuyashaSceneState.readyToDepart:
        final leafPaint = Paint()..color = const Color(0xFF10B981);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(w * 0.24, h * 0.28), width: 7, height: 3.5),
          leafPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(w * 0.78, h * 0.22), width: 6, height: 3),
          leafPaint,
        );
      case InuyashaSceneState.celebrating:
        _drawStar(canvas, Offset(w * 0.20, h * 0.22), 6.0, const Color(0xFFF59E0B));
        _drawStar(canvas, Offset(w * 0.80, h * 0.24), 5.0, const Color(0xFFEF4444));
        _drawStar(canvas, Offset(w * 0.73, h * 0.44), 4.0, const Color(0xFFF59E0B));
      case InuyashaSceneState.summitCompleted:
        _drawStar(canvas, Offset(w * 0.22, h * 0.24), 6.5, const Color(0xFFF59E0B));
        _drawStar(canvas, Offset(w * 0.78, h * 0.28), 5.5, const Color(0xFFDC2626));
      case InuyashaSceneState.searchEmpty:
        final qPaint = Paint()
          ..color = const Color(0xFF475569)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        final qPath = Path()
          ..moveTo(w * 0.73, h * 0.26)
          ..quadraticBezierTo(w * 0.78, h * 0.16, w * 0.82, h * 0.24)
          ..quadraticBezierTo(w * 0.83, h * 0.30, w * 0.77, h * 0.34)
          ..lineTo(w * 0.77, h * 0.39);
        canvas.drawPath(qPath, qPaint);
        canvas.drawCircle(
          Offset(w * 0.77, h * 0.45),
          1.4,
          Paint()..color = const Color(0xFF475569),
        );
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final angle = (i * math.pi) / 4;
      final r = i.isEven ? radius : radius * 0.36;
      final pt = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _InuyashaScenePainter oldDelegate) {
    return oldDelegate.sceneState != sceneState;
  }
}

class _PeakCard extends StatelessWidget {
  const _PeakCard({
    required this.peak,
    required this.elevationText,
    required this.dateText,
    required this.onToggle,
  });

  final MountainPeak peak;
  final String elevationText;
  final String? dateText;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final checked = peak.isCheckedIn;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: checked ? const Color(0xFFF3F8F6) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: checked ? const Color(0xFF86B8A8) : const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 52,
            child: Text(
              '#${peak.code}',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: checked
                    ? const Color(0xFF155E4B)
                    : const Color(0xFF64748B),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  peak.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF18201D),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${peak.region} · $elevationText',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: <Widget>[
                    Icon(
                      checked ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 15,
                      color: checked
                          ? const Color(0xFF155E4B)
                          : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        checked ? '已打卡 · ${dateText ?? ''}' : '未打卡',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: checked
                              ? const Color(0xFF155E4B)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          checked
              ? OutlinedButton(
                  onPressed: onToggle,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF334155),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    minimumSize: const Size(76, 40),
                  ),
                  child: const Text('取消'),
                )
              : FilledButton(
                  onPressed: onToggle,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF155E4B),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(76, 40),
                  ),
                  child: const Text('打卡'),
                ),
        ],
      ),
    );
  }
}

class _EmptyPeakList extends StatelessWidget {
  const _EmptyPeakList({required this.onResetFilter});

  final VoidCallback onResetFilter;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.terrain_outlined,
              size: 48,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(height: 12),
            const Text(
              '找不到符合條件的小百岳',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '請嘗試更改搜尋關鍵字或切換篩選狀態',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onResetFilter,
              child: const Text('顯示全部山岳'),
            ),
          ],
        ),
      ),
    );
  }
}

List<MountainPeak> _buildInitialPeaks() {
  return <MountainPeak>[
    MountainPeak(code: '001', name: '大屯山', region: '台北市北投區・新北市三芝區', elevation: 1092),
    MountainPeak(code: '002', name: '七星山', region: '台北市北投區', elevation: 1120),
    MountainPeak(code: '003', name: '大武崙山', region: '基隆市安樂區', elevation: 231),
    MountainPeak(code: '004', name: '槓子寮山', region: '基隆市中正區', elevation: 162),
    MountainPeak(code: '005', name: '觀音山', region: '新北市八里區・五股區', elevation: 616),
    MountainPeak(code: '006', name: '基隆山', region: '新北市瑞芳區', elevation: 588),
    MountainPeak(code: '007', name: '紅淡山', region: '基隆市仁愛區', elevation: 210),
    MountainPeak(code: '008', name: '大崙頭山', region: '台北市內湖區', elevation: 476),
    MountainPeak(code: '009', name: '劍潭山', region: '台北市士林區', elevation: 153),
    MountainPeak(code: '010', name: '五分山', region: '新北市平溪區・瑞芳區', elevation: 757),
    MountainPeak(code: '011', name: '姜子寮山', region: '基隆市七堵區・新北市汐止區', elevation: 729),
    MountainPeak(code: '012', name: '汐止大尖山', region: '新北市汐止區', elevation: 460),
    MountainPeak(code: '013', name: '南港山', region: '台北市南港區・信義區', elevation: 375),
    MountainPeak(code: '014', name: '土庫岳', region: '新北市深坑區・台北市南港區', elevation: 389),
    MountainPeak(code: '015', name: '大棟山', region: '新北市樹林區・桃園市龜山區', elevation: 405),
    MountainPeak(code: '016', name: '南勢角山', region: '新北市中和區・新店區', elevation: 302),
    MountainPeak(code: '017', name: '二格山', region: '台北市文山區・新北市石碇區', elevation: 678),
    MountainPeak(code: '018', name: '天上山', region: '新北市土城區', elevation: 430),
    MountainPeak(code: '019', name: '福德坑山（鳶山）', region: '新北市三峽區', elevation: 321),
    MountainPeak(code: '020', name: '獅仔頭山', region: '新北市新店區', elevation: 858),
    MountainPeak(code: '021', name: '金面山', region: '桃園市大溪區', elevation: 667),
    MountainPeak(code: '022', name: '東眼山', region: '桃園市復興區', elevation: 1212),
    MountainPeak(code: '023', name: '溪洲山', region: '桃園市大溪區・龍潭區', elevation: 577),
    MountainPeak(code: '024', name: '石門山', region: '桃園市龍潭區', elevation: 551),
    MountainPeak(code: '025', name: '石牛山', region: '桃園市復興區・新竹縣關西鎮', elevation: 671),
    MountainPeak(code: '026', name: '十八尖山', region: '新竹市東區', elevation: 132),
    MountainPeak(code: '027', name: '飛鳳山（中坑山）', region: '新竹縣芎林鄉', elevation: 462),
    MountainPeak(code: '028', name: '李崠山', region: '新竹縣尖石鄉・桃園市復興區', elevation: 1914),
    MountainPeak(code: '029', name: '獅頭山', region: '新竹縣峨眉鄉・苗栗縣南庄鄉', elevation: 492),
    MountainPeak(code: '030', name: '五指山', region: '新竹縣北埔鄉・橫山鄉', elevation: 1062),
    MountainPeak(code: '031', name: '鵝公髻山', region: '新竹縣五峰鄉・苗栗縣南庄鄉', elevation: 1579),
    MountainPeak(code: '032', name: '向天湖山', region: '苗栗縣南庄鄉', elevation: 1225),
    MountainPeak(code: '033', name: '仙山', region: '苗栗縣獅潭鄉', elevation: 967),
    MountainPeak(code: '034', name: '加里山', region: '苗栗縣南庄鄉・泰安鄉', elevation: 2220),
    MountainPeak(code: '035', name: '火炎山', region: '苗栗縣三義鄉・苑裡鎮', elevation: 596),
    MountainPeak(code: '036', name: '關刀山', region: '苗栗縣三義鄉・大湖鄉', elevation: 889),
    MountainPeak(code: '037', name: '馬那邦山', region: '苗栗縣大湖鄉・泰安鄉', elevation: 1407),
    MountainPeak(code: '038', name: '鐵砧山', region: '台中市外埔區・大甲區', elevation: 236),
    MountainPeak(code: '039', name: '稍來山', region: '台中市和平區', elevation: 2307),
    MountainPeak(code: '040', name: '聚興山', region: '台中市潭子區', elevation: 500),
    MountainPeak(code: '041', name: '頭嵙山', region: '台中市北屯區・新社區', elevation: 859),
    MountainPeak(code: '042', name: '南觀音山', region: '台中市北屯區', elevation: 317),
    MountainPeak(code: '043', name: '三汀山', region: '台中市太平區', elevation: 480),
    MountainPeak(code: '044', name: '暗影山', region: '台中市太平區', elevation: 997),
    MountainPeak(code: '045', name: '大橫屏山', region: '南投縣國姓鄉・台中市太平區', elevation: 1206),
    MountainPeak(code: '046', name: '阿罩霧山', region: '台中市霧峰區', elevation: 249),
    MountainPeak(code: '047', name: '九份二山', region: '南投縣國姓鄉・中寮鄉', elevation: 1174),
    MountainPeak(code: '048', name: '橫山', region: '南投縣南投市・名間鄉', elevation: 443),
    MountainPeak(code: '049', name: '貓囒山', region: '南投縣魚池鄉', elevation: 1016),
    MountainPeak(code: '050', name: '集集大山', region: '南投縣集集鎮・中寮鄉', elevation: 1392),
    MountainPeak(code: '051', name: '松柏坑山', region: '南投縣名間鄉・彰化縣二水鄉', elevation: 431),
    MountainPeak(code: '052', name: '後尖山', region: '南投縣魚池鄉', elevation: 1008),
    MountainPeak(code: '053', name: '鳳凰山', region: '南投縣鹿谷鄉', elevation: 1698),
    MountainPeak(code: '054', name: '金柑樹山', region: '南投縣鹿谷鄉', elevation: 2091),
    MountainPeak(code: '055', name: '石壁山', region: '雲林縣古坑鄉・嘉義縣阿里山鄉', elevation: 1751),
    MountainPeak(code: '056', name: '雲嘉大尖山', region: '雲林縣古坑鄉・嘉義縣梅山鄉', elevation: 1305),
    MountainPeak(code: '057', name: '梨子腳山', region: '嘉義縣梅山鄉', elevation: 1176),
    MountainPeak(code: '058', name: '獨立山', region: '嘉義縣竹崎鄉', elevation: 840),
    MountainPeak(code: '059', name: '大塔山', region: '嘉義縣阿里山鄉', elevation: 2663),
    MountainPeak(code: '060', name: '大凍山', region: '嘉義縣阿里山鄉', elevation: 1976),
    MountainPeak(code: '061', name: '大湖尖山', region: '嘉義縣番路鄉', elevation: 1359),
    MountainPeak(code: '062', name: '紅毛埤山', region: '嘉義市東區', elevation: 150),
    MountainPeak(code: '063', name: '大棟山', region: '台南市白河區・嘉義縣大埔鄉', elevation: 1241),
    MountainPeak(code: '064', name: '崁頭山', region: '台南市東山區', elevation: 844),
    MountainPeak(code: '065', name: '三腳南山', region: '嘉義縣大埔鄉・台南市楠西區', elevation: 1187),
    MountainPeak(code: '066', name: '西阿里關山', region: '高雄市甲仙區・台南市南化區', elevation: 973),
    MountainPeak(code: '067', name: '竹子尖山', region: '台南市楠西區', elevation: 1110),
    MountainPeak(code: '068', name: '東藤枝山', region: '高雄市桃源區', elevation: 1806),
    MountainPeak(code: '069', name: '白雲山', region: '高雄市甲仙區', elevation: 1044),
    MountainPeak(code: '070', name: '刣牛湖山', region: '台南市南化區・高雄市內門區', elevation: 799),
    MountainPeak(code: '071', name: '鳴海山', region: '高雄市茂林區', elevation: 1411),
    MountainPeak(code: '072', name: '旗尾山', region: '高雄市旗山區', elevation: 318),
    MountainPeak(code: '073', name: '尾寮山', region: '屏東縣三地門鄉・高樹鄉', elevation: 1427),
    MountainPeak(code: '074', name: '大崗山', region: '高雄市阿蓮區', elevation: 312),
    MountainPeak(code: '075', name: '觀音山', region: '高雄市大社區', elevation: 177),
    MountainPeak(code: '076', name: '笠頂山', region: '屏東縣瑪家鄉', elevation: 659),
    MountainPeak(code: '077', name: '壽山（柴山）', region: '高雄市鼓山區', elevation: 355),
    MountainPeak(code: '078', name: '棚集山', region: '屏東縣來義鄉', elevation: 899),
    MountainPeak(code: '079', name: '女仍山', region: '屏東縣獅子鄉', elevation: 804),
    MountainPeak(code: '080', name: '里龍山', region: '屏東縣獅子鄉・牡丹鄉', elevation: 1062),
    MountainPeak(code: '081', name: '大山母山', region: '屏東縣恆春鎮', elevation: 325),
    MountainPeak(code: '082', name: '灣坑頭山', region: '宜蘭縣頭城鎮・新北市貢寮區', elevation: 616),
    MountainPeak(code: '083', name: '三角崙山', region: '新北市烏來區・宜蘭縣礁溪鄉', elevation: 1029),
    MountainPeak(code: '084', name: '鵲子山', region: '宜蘭縣礁溪鄉', elevation: 679),
    MountainPeak(code: '085', name: '三星山', region: '宜蘭縣大同鄉', elevation: 2352),
    MountainPeak(code: '086', name: '卡拉寶山', region: '花蓮縣秀林鄉', elevation: 2397),
    MountainPeak(code: '087', name: '立霧山', region: '花蓮縣秀林鄉', elevation: 1274),
    MountainPeak(code: '088', name: '初音山', region: '花蓮縣吉安鄉', elevation: 906),
    MountainPeak(code: '089', name: '鯉魚山', region: '花蓮縣壽豐鄉', elevation: 601),
    MountainPeak(code: '090', name: '月眉山', region: '花蓮縣壽豐鄉・吉安鄉', elevation: 614),
    MountainPeak(code: '091', name: '八里灣山', region: '花蓮縣豐濱鄉', elevation: 924),
    MountainPeak(code: '092', name: '萬人山', region: '花蓮縣富里鄉', elevation: 886),
    MountainPeak(code: '093', name: '都蘭山', region: '台東縣東河鄉', elevation: 1190),
    MountainPeak(code: '094', name: '太麻里山', region: '台東縣太麻里鄉', elevation: 1340),
    MountainPeak(code: '095', name: '加奈美山', region: '台東縣大武鄉', elevation: 780),
    MountainPeak(code: '096', name: '巴塱衛山', region: '台東縣大武鄉', elevation: 325),
    MountainPeak(code: '097', name: '紅頭山', region: '台東縣蘭嶼鄉', elevation: 552),
    MountainPeak(code: '098', name: '雲台山', region: '連江縣南竿鄉', elevation: 248),
    MountainPeak(code: '099', name: '太武山', region: '金門縣金湖鎮', elevation: 253),
    MountainPeak(code: '100', name: '蛇頭山', region: '澎湖縣馬公市', elevation: 20),
  ];
}