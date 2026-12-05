import 'package:carolina_calories/app/router.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? go(
    String at, {
    bool authLoading = false,
    bool signedIn = true,
    bool profileLoading = false,
    bool onboarded = true,
  }) => redirectFor(
    location: at,
    authLoading: authLoading,
    signedIn: signedIn,
    profileLoading: profileLoading,
    onboarded: onboarded,
  );

  test('waits on the splash while auth or profile loads', () {
    expect(go(Routes.dining, authLoading: true), Routes.splash);
    expect(go(Routes.dining, signedIn: false), Routes.splash);
    expect(go(Routes.today, profileLoading: true), Routes.splash);
    expect(go(Routes.splash, authLoading: true), isNull);
  });

  test('new people land on welcome and stay there', () {
    expect(go(Routes.splash, onboarded: false), Routes.welcome);
    expect(go(Routes.dining, onboarded: false), Routes.welcome);
    expect(go(Routes.welcome, onboarded: false), isNull);
    expect(go(Routes.onboarding, onboarded: false), isNull);
  });

  test('onboarded people leave splash and welcome for Dining', () {
    expect(go(Routes.splash), Routes.dining);
    expect(go(Routes.welcome), Routes.dining);
    expect(go(Routes.onboarding), Routes.dining);
    expect(go(Routes.chain('subway')), isNull);
    expect(go(Routes.hall('chase')), isNull);
    expect(go(Routes.gallery), isNull);
  });
}
