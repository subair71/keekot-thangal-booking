import '../nikah/data/nikah_repository.dart';
import '../nikah/domain/nikah_models.dart';

/// Fictional profiles used only inside the local sample session.
class DemoNikah implements NikahRepository {
  final Map<String, NikahMap> profiles = {
    for (final row in [
      ('SAMPLE-1', 'Sample member', 'Man', 'Woman'),
      ('SAMPLE-2', 'Sample match', 'Woman', 'Man'),
    ])
      row.$1: {
        'profileId': row.$1,
        'ownerId': row.$1 == 'SAMPLE-1' ? 'sample-visitor' : 'sample-match',
        'revision': 1,
        'active': true,
        'status': 'approved',
        'preferences': <String, dynamic>{},
        'publicData': {
          'displayName': row.$2,
          'gender': row.$3,
          'partnerType': row.$4,
          'district': 'Thrissur',
          'town': 'Chavakkad',
          'state': 'Kerala',
          'country': 'India',
          'maritalStatus': 'Never married',
          'education': 'Graduate',
          'occupation': 'Designer',
          'introduction': 'Fictional sample profile.',
        },
        'privateData': {
          'fullName': row.$2,
          'dob': '1995-01-01',
          'phone': '+12025550134',
          'consent': true,
        },
      },
  };
  final requests = <NikahMap>[], reports = <NikahMap>[], audit = <NikahMap>[];
  final blocks = <String>{};
  final photos = <String, String>{};
  NikahMap card(NikahMap p) => {
    ...nikahMap(p['publicData']),
    'profileId': p['profileId'],
    'age': 31,
    'status': p['status'],
    'hasPhoto': photos.containsKey(p['profileId']),
  };
  @override
  Future<NikahMap> call(String op, [NikahMap v = const {}]) async {
    final id = v['profileId']?.toString() ?? 'SAMPLE-1';
    final p = profiles[id];
    switch (op) {
      case 'mine':
        return {'profile': profiles['SAMPLE-1']};
      case 'review':
        return {'profile': p};
      case 'detail':
        return {'profile': p == null ? null : card(p)};
      case 'browse':
        return {
          'items': [
            for (final p in profiles.values)
              if (p['profileId'] != 'SAMPLE-1' &&
                  p['status'] == 'approved' &&
                  p['active'] == true &&
                  !blocks.contains(p['profileId']))
                card(p),
          ],
          'nextCursor': null,
        };
      case 'queue':
        return {
          'items': [
            for (final p in profiles.values)
              if (p['status'] == v['status']) card(p),
          ],
          'nextCursor': null,
        };
      case 'dashboard':
        return {
          'counts': {
            for (final s in [
              'draft',
              'approved',
              'pending',
              'rejected',
              'suspended',
            ])
              s: profiles.values.where((p) => p['status'] == s).length,
          },
        };
      case 'save':
        final rev = (p?['revision'] as int? ?? 0) + 1;
        profiles[id] = {
          ...?p,
          ...v,
          'ownerId': 'sample-visitor',
          'profileId': id,
          'active': true,
          'revision': rev,
          'status': v['submit'] == true ? 'pending' : 'draft',
        };
        return {
          'profileId': id,
          'revision': rev,
          'status': profiles[id]!['status'],
        };
      case 'moderate':
        if (p != null) {
          p['status'] = switch (v['action']) {
            'approve' => 'approved',
            'reject' => 'rejected',
            'suspend' => 'suspended',
            _ => 'pending',
          };
          p['revision'] = (p['revision'] as int) + 1;
          audit.add({'action': v['action'], 'profileId': id});
        }
        return {'status': p?['status']};
      case 'activity':
        if (v['action'] == 'delete') {
          profiles.remove(id);
          photos.remove(id);
        } else {
          p?['active'] = v['active'] ?? v['action'] != 'deactivate';
        }
        return {};
      case 'photoSave':
        if (v['remove'] == true) {
          photos.remove(id);
        } else if (v['base64'] is String) {
          photos[id] = v['base64'];
        }
        p?['photoId'] = photos.containsKey(id) ? 'sample-photo' : '';
        return {};
      case 'photo':
        return {'base64': photos[id]};
      case 'requestContact':
        if (!requests.any((r) => r['profileId'] == id)) {
          requests.add({
            'requestId': 'sample-request',
            'profileId': id,
            'displayName': p?['publicData']?['displayName'],
            'incoming': false,
            'status': 'pending',
          });
        }
        return {};
      case 'contacts':
        return {'items': List.of(requests)};
      case 'respond':
        final r = requests
            .where((r) => r['requestId'] == v['requestId'])
            .firstOrNull;
        r?['status'] = v['accept'] == true ? 'accepted' : 'declined';
        return {};
      case 'contactRead':
        return {
          'details': {'phone': '+12025550134'},
        };
      case 'block':
        if (v['blocked'] == false) {
          blocks.remove(id);
        } else {
          blocks.add(id);
        }
        return {};
      case 'blocks':
        return {
          'items': [
            for (final id in blocks)
              {
                'profileId': id,
                'displayName': profiles[id]?['publicData']?['displayName'],
              },
          ],
        };
      case 'report':
        reports.add({
          ...v,
          'reportId': 'sample-report-${reports.length + 1}',
          'status': 'open',
        });
        return {};
      case 'reports':
        return {'items': reports};
      case 'resolveReport':
        reports
                .where((r) => r['reportId'] == v['reportId'])
                .firstOrNull?['status'] =
            'resolved';
        return {};
      case 'audit':
        return {'items': audit};
      default:
        throw StateError('Unknown sample operation.');
    }
  }
}
