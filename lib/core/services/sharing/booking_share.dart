export 'booking_share_stub.dart'
    if (dart.library.js_interop) 'booking_share_web.dart';

const bookingShareMessage =
    String.fromEnvironment('ENVIRONMENT') == 'staging'
    ? 'STAGING · Test bookings only\nhttps://staging.keekkottbungalow.com/'
    : 'കീക്കോട്ട് സയ്യിദ് അലി നൗഫൽ അൽ ഐദ്രോസ് തങ്ങളെ സന്ദർശിക്കുന്നതിനു വേണ്ടി ഈ ലിങ്കിൽ ക്ലിക്ക് ചെയ്യുക 👇🏻👇🏻\n\n'
          'https://www.keekkottbungalow.com/';
