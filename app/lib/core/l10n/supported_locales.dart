import 'package:flutter/widgets.dart';

const supportedAppLocales = <Locale>[
  Locale('en'),
  Locale('am'),
  Locale('om'),
];

String localeName(Locale locale) {
  return switch (locale.languageCode) {
    'am' => 'አማርኛ',
    'om' => 'Afaan Oromoo',
    _ => 'English',
  };
}
