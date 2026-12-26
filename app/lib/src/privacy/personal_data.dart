// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'dart:convert';

import 'package:meta/meta.dart';

/// What replaces an email address, a phone number or a token in a name or
/// a label the app side records.
@internal
const String redactedText = '<redacted>';

/// Whether the app side redacts personal data, as
/// `AnalytikaApp.isRedactingPersonalData` set it.
///
/// The observer, the taps and the sections read it, so that none of them
/// imports `AnalytikaApp` back.
@internal
final class PersonalData {
  /// Whether the names of the screens, their parameters and the labels of
  /// the taps and sections are redacted: `true` unless the app turned it
  /// off.
  static bool isRedacting = true;

  /// How many labels [label] remembers, so that a screen measured at each
  /// frame redacts each of its names once.
  static const int _cacheLimit = 512;
  static final Map<String, String> _labels = {};

  const PersonalData._();

  /// [text], a label the app side records, redacted when [isRedacting].
  static String label(String text) {
    if (!isRedacting) return text;
    final cached = _labels[text];
    if (cached != null) return cached;
    if (_labels.length >= _cacheLimit) {
      _labels.clear();
    }
    return _labels[text] = redactPersonalData(text);
  }

  /// [name], the name of a screen, redacted as [redactRouteName] does when
  /// [isRedacting].
  static String screenName(String name) => isRedacting ? redactRouteName(name) : name;

  /// Whether [value], the value of a parameter of a screen, may be
  /// recorded: it holds no personal data, or [isRedacting] is off.
  static bool isRecordable(String value) => !isRedacting || !holdsPersonalData(value);
}

final RegExp _email = RegExp(r'[^\s/?#&=<>"@]+@[^\s/?#&=<>"@]+');
final RegExp _phone = RegExp(r'\+?\(?\d[\d\s().\-]{5,}\d');
final RegExp _token = RegExp(r'[A-Za-z0-9_\-]{20,}');
final RegExp _digit = RegExp(r'\d');
final RegExp _hexPair = RegExp(r'^[0-9A-Fa-f]{2}$');
final RegExp _letter = RegExp('[A-Za-z]');

/// How many times a text is decoded, so that `%2540` is read as an `@`.
const int _decodings = 3;

/// [text] with its percent encodings decoded and each email address,
/// phone number or token in it replaced by [redactedText], so that a name
/// or a label holds no personal data.
///
/// A phone number has 7 digits or more; a token is a run of 20 letters,
/// digits, `_` or `-` or more with 3 digits or more, such as an id, a UUID
/// or a key.
///
/// ```dart
/// redactPersonalData('Mail jane.doe%40example.com'); // 'Mail <redacted>'
/// redactPersonalData('Pay'); // 'Pay'
/// ```
@internal
String redactPersonalData(String text) {
  final decoded = _decoded(text);
  return decoded
      .replaceAll(_email, redactedText)
      .replaceAllMapped(_phone, (match) => _isPhone(match[0]!) ? redactedText : match[0]!)
      .replaceAllMapped(_token, (match) => _isToken(match[0]!) ? redactedText : match[0]!);
}

/// [name], the name of a route, without its query nor its fragment, and
/// with the personal data in it redacted as [redactPersonalData] does.
///
/// ```dart
/// redactRouteName('/users/jane@example.com?tab=1'); // '/users/<redacted>'
/// ```
@internal
String redactRouteName(String name) {
  final end = name.indexOf(RegExp('[?#]'));
  return redactPersonalData(end < 0 ? name : name.substring(0, end));
}

/// Whether [text] holds personal data that [redactPersonalData] replaces.
@internal
bool holdsPersonalData(String text) => redactPersonalData(text) != _decoded(text);

String _decoded(String text) {
  var decoded = text;
  for (var i = 0; i < _decodings && decoded.contains('%'); i++) {
    final next = _percentDecoded(decoded);
    if (next == decoded) return decoded;
    decoded = next;
  }
  return decoded;
}

/// [text] with each `%` followed by two hexadecimal digits read as the
/// byte it encodes, the bytes read as UTF-8, and a malformed sequence kept
/// as the replacement character.
String _percentDecoded(String text) {
  final bytes = <int>[];
  var i = 0;
  while (i < text.length) {
    final byte = _hexByteAt(text: text, start: i);
    if (byte != null) {
      bytes.add(byte);
      i += 3;
      continue;
    }
    final next = text.indexOf('%', i + 1);
    final end = next < 0 ? text.length : next;
    bytes.addAll(utf8.encode(text.substring(i, end)));
    i = end;
  }
  return utf8.decode(bytes, allowMalformed: true);
}

/// The byte `%XX` encodes at [start] of [text], `null` when [text] holds
/// no such sequence there.
int? _hexByteAt({required String text, required int start}) {
  if (text.codeUnitAt(start) != 0x25 || start + 2 >= text.length) return null;
  final digits = text.substring(start + 1, start + 3);
  return _hexPair.hasMatch(digits) ? int.parse(digits, radix: 16) : null;
}

bool _isPhone(String match) => _digit.allMatches(match).length >= 7;

bool _isToken(String match) => _digit.allMatches(match).length >= 3 && _letter.hasMatch(match);
