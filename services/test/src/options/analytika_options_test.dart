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

import 'package:fiber_services_analytika/fiber_services_analytika.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the sessions are kept 30 days by default', () {
    // Arrange
    const options = AnalytikaOptions();

    // Act
    final retainedDays = options.retainedDays;

    // Assert
    expect(retainedDays, 30);
    expect(options.isRetentionCapped, isFalse);
  });

  test('a retention above 30 days is cut down to 30 days', () {
    // Arrange
    const options = AnalytikaOptions(retentionDays: 90);

    // Act
    final retention = options.retention;

    // Assert
    expect(options.isRetentionCapped, isTrue);
    expect(retention, const Duration(days: AnalytikaOptions.maxRetentionDays));
  });

  test('a retention of 30 days or less is kept as given', () {
    // Arrange
    const options = AnalytikaOptions(retentionDays: 7);

    // Act
    final retainedDays = options.retainedDays;

    // Assert
    expect(retainedDays, 7);
  });
}
