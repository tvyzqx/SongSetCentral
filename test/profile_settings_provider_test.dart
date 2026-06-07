import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/profile/profile_settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('defaults to onboarding incomplete with no name', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final settings = await container.read(profileSettingsProvider.future);
    expect(settings.onboardingComplete, isFalse);
    expect(settings.displayName, isNull);
  });

  test('completeOnboarding persists the flag and the normalized name',
      () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(profileSettingsProvider.future);

    await container
        .read(profileSettingsProvider.notifier)
        .completeOnboarding(displayName: '  Tom   Jones  ');

    final after = container.read(profileSettingsProvider).value!;
    expect(after.onboardingComplete, isTrue);
    expect(after.displayName, 'Tom Jones');

    // A fresh container reads the persisted values back.
    final reloaded = ProviderContainer();
    addTearDown(reloaded.dispose);
    final restored = await reloaded.read(profileSettingsProvider.future);
    expect(restored.onboardingComplete, isTrue);
    expect(restored.displayName, 'Tom Jones');
  });

  test('setDisplayName with blank clears the stored name', () async {
    SharedPreferences.setMockInitialValues({
      'profile_display_name': 'Old',
      'profile_onboarding_complete': true,
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(profileSettingsProvider.future);

    await container.read(profileSettingsProvider.notifier).setDisplayName('   ');
    expect(container.read(profileSettingsProvider).value!.displayName, isNull);
    // Onboarding stays complete.
    expect(
      container.read(profileSettingsProvider).value!.onboardingComplete,
      isTrue,
    );
  });
}
