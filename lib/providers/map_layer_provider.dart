import 'package:flutter_riverpod/flutter_riverpod.dart';

enum BaseMapType { normal, satellite, street }

class MapLayerState {
  final BaseMapType baseMap;
  final Set<String> activeOverlays;

  const MapLayerState({
    this.baseMap = BaseMapType.street,
    this.activeOverlays = const {},
  });

  MapLayerState copyWith({
    BaseMapType? baseMap,
    Set<String>? activeOverlays,
  }) {
    return MapLayerState(
      baseMap: baseMap ?? this.baseMap,
      activeOverlays: activeOverlays ?? this.activeOverlays,
    );
  }
}

class MapLayerNotifier extends StateNotifier<MapLayerState> {
  MapLayerNotifier() : super(const MapLayerState());

  void setBaseMap(BaseMapType type) {
    state = state.copyWith(baseMap: type);
  }

  void toggleOverlay(String overlay) {
    final newOverlays = Set<String>.from(state.activeOverlays);
    if (newOverlays.contains(overlay)) {
      newOverlays.remove(overlay);
    } else {
      newOverlays.add(overlay);
    }
    state = state.copyWith(activeOverlays: newOverlays);
  }
}

final mapLayerProvider = StateNotifierProvider<MapLayerNotifier, MapLayerState>((ref) {
  return MapLayerNotifier();
});
