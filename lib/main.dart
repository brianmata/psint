import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:apple_maps_flutter/apple_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]).then((_) => runApp(const BikeUI()));
}

class BikeUI extends StatelessWidget {
  const BikeUI({super.key});
  @override
  Widget build(BuildContext context) {
    return const CupertinoApp(
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(brightness: Brightness.dark),
      home: MainDashboard(),
    );
  }
}

class MainDashboard extends StatefulWidget {
  const MainDashboard({super.key});
  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  AppleMapController? _mapController;
  
  // Use a nullable double internally to handle the Web initialization gracefully
  double? _currentSpeed = 0.0;
  StreamSubscription<Position>? _positionStream;

  // Safe getter to prevent the JSNoSuchMethodError
  String get speedDisplay {
    if (_currentSpeed == null) return "0.0";
    return _currentSpeed!.toStringAsFixed(1);
  }

  @override
  void initState() {
    super.initState();
    // Start location after frame is painted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initLocationService();
    });
  }

  Future<void> _initLocationService() async {
    // Geolocator is notoriously finicky on Web; skip it for browser testing
    if (kIsWeb) return;

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 0,
    );

    _positionStream = Geolocator.getPositionStream(locationSettings: locationSettings)
        .listen((Position position) {
      if (mounted) {
        setState(() {
          _currentSpeed = (position.speed * 3.6).clamp(0.0, 999.0);
        });
      }
    });
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool supportsAppleMaps = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

    return CupertinoPageScaffold(
      backgroundColor: const Color(0xFF000814),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "SPEED", 
                    style: TextStyle(
                      color: CupertinoColors.systemGrey, 
                      fontSize: 18, 
                      fontWeight: FontWeight.w600, 
                      letterSpacing: 8.0 
                    )
                  ),
                  const SizedBox(height: 10),
                  // Using the safe getter here
                  Text(
                    speedDisplay, 
                    style: TextStyle(
                      color: const Color(0xFF00FF7F), 
                      fontSize: 160, 
                      fontWeight: FontWeight.w800, 
                      letterSpacing: -8, 
                      height: 1.0, 
                      fontFeatures: const [FontFeature.tabularFigures()],
                      shadows: [
                        Shadow(
                          blurRadius: 30, 
                          color: const Color(0xFF00FF7F).withOpacity(0.3)
                        )
                      ]
                    )
                  ),
                  const Text(
                    "KM/H", 
                    style: TextStyle(
                      color: CupertinoColors.white, 
                      fontSize: 24, 
                      fontWeight: FontWeight.w400, 
                      letterSpacing: 4.0
                    )
                  ),
                ],
              ),
            ),
          ),
          
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 25, 25, 25),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFF050505),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: CupertinoColors.white.withOpacity(0.1)),
                ),
                child: supportsAppleMaps 
                  ? AppleMap(
                      initialCameraPosition: const CameraPosition(
                        target: LatLng(37.3349, -122.0090),
                        zoom: 14,
                        pitch: 45,
                      ),
                      myLocationEnabled: true,
                      onMapCreated: (controller) => _mapController = controller,
                    )
                  : const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(CupertinoIcons.map_fill, size: 40, color: Color(0xFF165A7E)),
                          const SizedBox(height: 10),
                          Text(
                            "MAP READY", 
                            style: TextStyle(
                              color: CupertinoColors.systemGrey, 
                              fontWeight: FontWeight.bold, 
                              letterSpacing: 1.1
                            )
                          ),
                        ],
                      ),
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}