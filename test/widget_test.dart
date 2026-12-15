import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:threadly_app/core/config/app_config.dart';
import 'package:threadly_app/main.dart';

void main() {
  testWidgets('ThreadlyApp renders splash or login shell', (tester) async {
    expect(AppConfig.productionUrl, 'https://usethreadly.com');
    expect(AppConfig.localWebUrl, 'http://localhost:5000');
    expect(AppConfig.localAndroidUrl, 'http://10.0.2.2:5000');
    expect(AppConfig.freeTierProductLimit, 50);

    await tester.pumpWidget(const ProviderScope(child: ThreadlyApp()));
    expect(find.text('Threadly'), findsOneWidget);
  });
}
