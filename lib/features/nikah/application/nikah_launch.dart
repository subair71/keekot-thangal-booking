import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keep public Nikah journeys closed until a separately approved launch.
/// Backend access also requires settings/nikah.enabled to be explicitly true.
final nikahLaunchedProvider = Provider<bool>((ref) => false);
