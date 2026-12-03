import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../models.dart';
import '../services/api.dart';
import '../widgets/common.dart';

class AddressFormScreen extends StatefulWidget {
  final Address? address;
  const AddressFormScreen({super.key, this.address});

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  final map = MapController();
  late LatLng center;
  late final TextEditingController area;
  late final TextEditingController building;
  late final TextEditingController flat;
  late final TextEditingController details;
  String label = 'Home';
  bool saving = false;
  bool locating = false;
  bool? inArea;
  String? areaMsg;
  Timer? debounce;

  @override
  void initState() {
    super.initState();
    final a = widget.address;
    if (a != null) {
      center = LatLng(a.lat, a.lng);
      label = a.label;
    } else if (StoreData.lat != 0) {
      center = LatLng(StoreData.lat, StoreData.lng);
    } else {
      center = const LatLng(25.3463, 55.4209);
    }
    area = TextEditingController(text: a?.area ?? '');
    building = TextEditingController(text: a?.building ?? '');
    flat = TextEditingController(text: a?.flat ?? '');
    details = TextEditingController(text: a?.details ?? '');
  }

  @override
  void dispose() {
    debounce?.cancel();
    area.dispose();
    building.dispose();
    flat.dispose();
    details.dispose();
    super.dispose();
  }

  void _onReady() {
    if (widget.address == null) {
      _myLocation();
    } else {
      _check();
    }
  }

  Future<void> _myLocation() async {
    setState(() => locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) showMsg(context, 'Please turn on location (GPS)');
        _check();
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) {
          showMsg(context, 'Location permission denied. Move the map to your location.');
        }
        _check();
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      center = LatLng(pos.latitude, pos.longitude);
      map.move(center, 17);
      _check();
    } catch (_) {
      if (mounted) showMsg(context, 'Could not get your location. Move the map instead.');
      _check();
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  void _onMove(MapCamera camera, bool hasGesture) {
    center = camera.center;
    if (hasGesture) {
      debounce?.cancel();
      debounce = Timer(const Duration(milliseconds: 700), _check);
    }
  }

  Future<void> _check() async {
    final c = center;
    try {
      final d = toMap(await Api.get('address.php',
          {'action': 'check', 'lat': c.latitude, 'lng': c.longitude}));
      if (!mounted) return;
      final ok = d['in_area'] == true;
      setState(() {
        inArea = ok;
        areaMsg = ok
            ? 'We deliver here (${d['distance_km']} km from store)'
            : 'Outside delivery area (${d['distance_km']} km away)';
      });
    } catch (_) {}
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (inArea == false) {
      return showMsg(context, 'This location is outside our delivery area');
    }
    if (area.text.trim().length < 2) {
      return showMsg(context, 'Please enter your area');
    }
    if (building.text.trim().isEmpty) {
      return showMsg(context, 'Please enter building name or villa number');
    }
    setState(() => saving = true);
    try {
      await Api.post('address.php', 'save', {
        'id': widget.address?.id ?? 0,
        'label': label,
        'area': area.text.trim(),
        'building': building.text.trim(),
        'flat': flat.text.trim(),
        'details': details.text.trim(),
        'lat': center.latitude,
        'lng': center.longitude,
      });
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.address == null ? 'New address' : 'Edit address')),
      body: Column(
        children: [
          SizedBox(
            height: 280,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: map,
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 16,
                    onMapReady: _onReady,
                    onPositionChanged: _onMove,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.tariqhussan.tariq_grocery',
                    ),
                  ],
                ),
                const IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 44),
                      child: Icon(Icons.location_pin, size: 48, color: Colors.red),
                    ),
                  ),
                ),
                if (areaMsg != null)
                  Positioned(
                    top: 10,
                    left: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: inArea == true ? green : Colors.red,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(areaMsg!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13)),
                    ),
                  ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: FloatingActionButton.small(
                    heroTag: 'myloc',
                    onPressed: locating ? null : _myLocation,
                    child: locating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.my_location),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Text('Move the map so the red pin is on your building',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: ['Home', 'Work', 'Other']
                      .map((l) => ChoiceChip(
                            label: Text(l),
                            selected: label == l,
                            onSelected: (_) => setState(() => label = l),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: area,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      labelText: 'Area *', hintText: 'e.g. Al Nahda, Al Taawun'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: building,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      labelText: 'Building name / Villa no. *'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: flat,
                  decoration: const InputDecoration(
                      labelText: 'Flat / Floor', hintText: 'e.g. Flat 1203, 12th floor'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: details,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Landmark / directions (optional)'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: saving ? null : _save,
                    child: saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5))
                        : const Text('Save address',
                            style: TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
