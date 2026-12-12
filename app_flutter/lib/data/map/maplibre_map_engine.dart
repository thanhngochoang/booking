// lib/data/map/maplibre_map_engine.dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/map/map_engine.dart';

/// [MapEngine] on `maplibre_gl` with OpenFreeMap vector tiles (owner,
/// 2026-12-12: no API key, no tile contract). The only file that imports the
/// SDK. The attribution text is drawn by the screen (`s2913_attr`), so the
/// SDK's own button stays off. Native MapLibre keeps its ambient tile cache;
/// when tiles fail the map is blank but the layer and markers still work.
class MapLibreMapEngine implements MapEngine {
  const MapLibreMapEngine({this.styleUrl = openFreeMapStyle});

  static const openFreeMapStyle = 'https://tiles.openfreemap.org/styles/liberty';

  final String styleUrl;

  @override
  Widget heatmap({
    required MapCamera initialCamera,
    required List<WeightedPoint> points,
    required HeatStyle style,
    required ValueChanged<MapViewport> onCameraIdle,
    List<MapMarker> markers = const [],
    MapEngineController? controller,
  }) => _MapLibreHeatmap(
    styleUrl: styleUrl,
    initialCamera: initialCamera,
    points: points,
    style: style,
    onCameraIdle: onCameraIdle,
    markers: markers,
    controller: controller,
  );
}

class _MapLibreHeatmap extends StatefulWidget {
  const _MapLibreHeatmap({
    required this.styleUrl,
    required this.initialCamera,
    required this.points,
    required this.style,
    required this.onCameraIdle,
    required this.markers,
    required this.controller,
  });

  final String styleUrl;
  final MapCamera initialCamera;
  final List<WeightedPoint> points;
  final HeatStyle style;
  final ValueChanged<MapViewport> onCameraIdle;
  final List<MapMarker> markers;
  final MapEngineController? controller;

  @override
  State<_MapLibreHeatmap> createState() => _MapLibreHeatmapState();
}

class _MapLibreHeatmapState extends State<_MapLibreHeatmap> {
  static const _source = 'checkin-heat';
  static const _layer = 'checkin-heat-layer';

  MapLibreMapController? _map;
  var _ready = false;
  List<Offset?> _marks = const [];

  @override
  void didUpdateWidget(_MapLibreHeatmap old) {
    super.didUpdateWidget(old);
    if (!_ready) return;
    if (!identical(old.points, widget.points)) {
      unawaited(_map!.setGeoJsonSource(_source, _geojson(widget.points)));
    }
    if (!identical(old.style, widget.style)) {
      unawaited(_map!.setLayerProperties(_layer, _heat(widget.style)));
    }
    if (!identical(old.markers, widget.markers)) unawaited(_placeMarkers());
  }

  static Map<String, dynamic> _geojson(List<WeightedPoint> points) => {
    'type': 'FeatureCollection',
    'features': [
      for (final p in points)
        {
          'type': 'Feature',
          'geometry': {
            'type': 'Point',
            'coordinates': [p.lng, p.lat],
          },
          'properties': {'w': p.weight},
        },
    ],
  };

  static String _rgba(Color c, double alpha) =>
      'rgba(${(c.r * 255).round()},${(c.g * 255).round()},'
      '${(c.b * 255).round()},$alpha)';

  static HeatmapLayerProperties _heat(HeatStyle s) {
    final stops = s.alphaStops;
    final max = s.maxWeight > 0 ? s.maxWeight : 1.0;
    return HeatmapLayerProperties(
      // log(1 + n) over the page maximum: the busiest place is the accent.
      heatmapWeight: [
        '/',
        ['get', 'w'],
        max,
      ],
      heatmapColor: [
        'interpolate',
        ['linear'],
        ['heatmap-density'],
        for (final (i, a) in stops.indexed) ...[
          stops.length == 1 ? 1 : i / (stops.length - 1),
          _rgba(s.color, a),
        ],
      ],
      heatmapRadius: [
        'interpolate',
        ['linear'],
        ['zoom'],
        0,
        6,
        9,
        24,
        15,
        48,
      ],
      heatmapIntensity: 1,
      heatmapOpacity: s.opacity,
    );
  }

  Future<void> _onStyleLoaded() async {
    final map = _map;
    if (map == null) return;
    await map.addGeoJsonSource(_source, _geojson(widget.points));
    await map.addHeatmapLayer(_source, _layer, _heat(widget.style));
    _ready = true;
    await _idle();
  }

  Future<void> _idle() async {
    final map = _map;
    if (map == null || !mounted) return;
    final region = await map.getVisibleRegion();
    final zoom = map.cameraPosition?.zoom ?? widget.initialCamera.zoom;
    if (!mounted) return;
    widget.onCameraIdle(
      MapViewport(
        bounds: GeoBounds(
          west: region.southwest.longitude,
          south: region.southwest.latitude,
          east: region.northeast.longitude,
          north: region.northeast.latitude,
        ),
        zoom: zoom,
      ),
    );
    await _placeMarkers();
  }

  Future<void> _placeMarkers() async {
    final map = _map;
    final markers = widget.markers;
    if (map == null || markers.isEmpty) {
      if (_marks.isNotEmpty && mounted) setState(() => _marks = const []);
      return;
    }
    final points = await map.toScreenLocationBatch([
      for (final m in markers) LatLng(m.lat, m.lng),
    ]);
    if (!mounted || !identical(markers, widget.markers)) return;
    setState(() {
      _marks = [
        for (final p in points) Offset(p.x.toDouble(), p.y.toDouble()),
      ];
    });
  }

  void _move(MapCamera c) => unawaited(
    _map?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(c.lat, c.lng), c.zoom),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = widget.initialCamera;
    const size = 40.0;
    return Stack(
      children: [
        Positioned.fill(
          child: MapLibreMap(
            styleString: widget.styleUrl,
            initialCameraPosition: CameraPosition(
              target: LatLng(c.lat, c.lng),
              zoom: c.zoom,
            ),
            trackCameraPosition: true,
            compassEnabled: false,
            rotateGesturesEnabled: false,
            tiltGesturesEnabled: false,
            attributionEnabled: false,
            onMapCreated: (map) {
              _map = map;
              widget.controller?.attach(_move);
            },
            onStyleLoadedCallback: () => unawaited(_onStyleLoaded()),
            onCameraMove: (_) => unawaited(_placeMarkers()),
            onCameraIdle: () => unawaited(_idle()),
          ),
        ),
        if (_marks.length == widget.markers.length)
          for (final (i, m) in widget.markers.indexed)
            if (_marks[i] case final Offset at)
              Positioned(
                left: at.dx - size / 2,
                top: at.dy - size / 2,
                width: size,
                height: size,
                child: GestureDetector(
                  key: ValueKey('marker-${m.id}'),
                  onTap: m.onTap,
                  child: m.child,
                ),
              ),
      ],
    );
  }
}
