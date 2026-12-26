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

import 'package:fiber_analytika/fiber_analytika.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('a narrow view is a phone on every system', () {
    // Arrange
    const size = Size(390, 844);

    // Act
    final classes = TargetPlatform.values.map((platform) => DeviceClass.of(size: size, platform: platform)).toList();

    // Assert
    expect(classes, everyElement(DeviceClass.phone));
  });

  test('a wide view is a tablet on mobile and a desktop elsewhere', () {
    // Arrange
    const size = Size(1024, 768);

    // Act
    final ipad = DeviceClass.of(size: size, platform: TargetPlatform.iOS);
    final mac = DeviceClass.of(size: size, platform: TargetPlatform.macOS);

    // Assert
    expect(ipad, DeviceClass.tablet);
    expect(mac, DeviceClass.desktop);
  });

  test('a popup route has the kind of its class', () {
    // Arrange
    final sheet = ModalBottomSheetRoute<void>(builder: (_) => const SizedBox(), isScrollControlled: false);
    final page = MaterialPageRoute<void>(builder: (_) => const SizedBox());

    // Act
    final kinds = [OverlayKind.of(sheet), OverlayKind.of(page)];

    // Assert
    expect(kinds, [OverlayKind.bottomSheet, null]);
  });
}
