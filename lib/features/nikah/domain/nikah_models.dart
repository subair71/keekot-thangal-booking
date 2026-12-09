typedef NikahMap = Map<String, dynamic>;

const nikahGenders = ['Man', 'Woman', 'Other'];
const nikahMaritalStatuses = ['Never married', 'Divorced', 'Widowed'];
const nikahPreferenceFields = {
  'age': 'Age range',
  'country': 'Country',
  'state': 'State',
  'district': 'District',
  'maritalStatus': 'Marital status',
  'education': 'Education',
  'occupation': 'Occupation',
};
const nikahFields = {
  'fullName': 'Full name (private)',
  'dob': 'Date of birth (YYYY-MM-DD, private)',
  'displayName': 'Display name',
  'gender': 'Gender',
  'partnerType': 'Seeking',
  'country': 'Country',
  'state': 'State',
  'district': 'District',
  'town': 'Town',
  'maritalStatus': 'Marital status',
  'education': 'Education',
  'occupation': 'Occupation',
  'introduction': 'Introduction',
  'height': 'Height in cm (optional)',
  'familyIntroduction': 'Family introduction (optional)',
  'phone': 'Contact number (private)',
  'guardianName': 'Guardian name (optional, private)',
  'guardianPhone': 'Guardian phone (optional, private)',
};
const nikahPrivateFields = [
  'fullName',
  'dob',
  'phone',
  'guardianName',
  'guardianPhone',
];
const nikahSteps = [
  'About you',
  'Location & background',
  'Private contacts',
  'Partner preferences',
  'Preview & consent',
];
const nikahStepFields = [
  ['fullName', 'dob', 'displayName', 'gender', 'partnerType'],
  [
    'country',
    'state',
    'district',
    'town',
    'maritalStatus',
    'education',
    'occupation',
    'introduction',
    'height',
    'familyIntroduction',
  ],
  ['phone', 'guardianName', 'guardianPhone'],
];

NikahMap nikahMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};
int nikahAge(String value, [DateTime? clock]) {
  final date = DateTime.tryParse(value), now = clock ?? DateTime.now().toUtc();
  if (date == null ||
      !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) ||
      date.toIso8601String().substring(0, 10) != value) {
    return -1;
  }
  return now.year -
      date.year -
      (now.month < date.month || (now.month == date.month && now.day < date.day)
          ? 1
          : 0);
}

String? validateNikahField(String key, String value) {
  final optional = [
    'height',
    'familyIntroduction',
    'guardianName',
    'guardianPhone',
  ].contains(key);
  if (value.trim().isEmpty) return optional ? null : 'This field is required.';
  if (key == 'dob' && (nikahAge(value) < 18 || nikahAge(value) > 120)) {
    return 'Enter a valid date of birth. Registration is for adults aged 18 or above.';
  }
  if (['phone', 'guardianPhone'].contains(key) &&
      !RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(value)) {
    return 'Enter a contact number with country code.';
  }
  if (key == 'height' &&
      ((int.tryParse(value) ?? 0) < 80 || (int.tryParse(value) ?? 0) > 250)) {
    return 'Enter height between 80 and 250 cm.';
  }
  final max = key == 'introduction'
      ? 1000
      : key == 'familyIntroduction'
      ? 800
      : 100;
  if (value.length > max) return 'This entry is too long.';
  return null;
}

class NikahEditorState {
  const NikahEditorState({
    this.profile = const {},
    this.step = 0,
    this.loading = true,
    this.busy = false,
    this.loadError,
    this.error,
    this.errors = const {},
    this.ownerId = '',
    this.ownerConsent = false,
  });
  final NikahMap profile;
  final int step;
  final bool loading, busy, ownerConsent;
  final String? error, loadError;
  final Map<String, String> errors;
  final String ownerId;
  String field(String key) =>
      '${nikahMap(profile[nikahPrivateFields.contains(key) ? 'privateData' : 'publicData'])[key] ?? ''}';
  NikahEditorState copy({
    NikahMap? profile,
    int? step,
    bool? loading,
    bool? busy,
    String? error,
    Map<String, String>? errors,
    String? ownerId,
    bool? ownerConsent,
  }) => NikahEditorState(
    profile: profile ?? this.profile,
    step: step ?? this.step,
    loading: loading ?? this.loading,
    loadError: loadError,
    busy: busy ?? this.busy,
    error: error,
    errors: errors ?? this.errors,
    ownerId: ownerId ?? this.ownerId,
    ownerConsent: ownerConsent ?? this.ownerConsent,
  );
}
