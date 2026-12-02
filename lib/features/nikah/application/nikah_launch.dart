import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Public Nikah journeys are enabled by default.
/// Backend access also requires settings/nikah.enabled to be explicitly true.
final nikahLaunchedProvider = Provider<bool>((ref) => true);
