import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppLanguage {
  english('en', 'English'),
  telugu('te', 'తెలుగు'),
  hindi('hi', 'हिन्दी');

  const AppLanguage(this.code, this.nativeName);
  final String code;
  final String nativeName;
}

final appLanguageProvider = StateProvider<AppLanguage>((ref) => AppLanguage.english);

class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  String get homeTab => switch (language) {
        AppLanguage.english => 'Home',
        AppLanguage.telugu => 'హోమ్',
        AppLanguage.hindi => 'होम',
      };

  String get nutritionTab => switch (language) {
        AppLanguage.english => 'Nutrition',
        AppLanguage.telugu => 'పోషణ',
        AppLanguage.hindi => 'पोषण',
      };

  String get workoutTab => switch (language) {
        AppLanguage.english => 'Workout',
        AppLanguage.telugu => 'వ్యాయామం',
        AppLanguage.hindi => 'वर्कआउट',
      };

  String get coachTab => switch (language) {
        AppLanguage.english => 'AI Coach',
        AppLanguage.telugu => 'AI కోచ్',
        AppLanguage.hindi => 'AI कोच',
      };

  String get profileTab => switch (language) {
        AppLanguage.english => 'Profile',
        AppLanguage.telugu => 'ప్రొఫైల్',
        AppLanguage.hindi => 'प्रोफ़ाइल',
      };

  String get welcomeTitle => switch (language) {
        AppLanguage.english => 'Welcome to FitLife AI',
        AppLanguage.telugu => 'FitLife AI కు స్వాగతం',
        AppLanguage.hindi => 'FitLife AI में आपका स्वागत है',
      };

  String get disclaimer => switch (language) {
        AppLanguage.english =>
          'Educational fitness & nutrition guidance only — not medical advice.',
        AppLanguage.telugu =>
          'విద్యాపరమైన ఫిట్‌నెస్ మరియు పోషకాహార మార్గదర్శనం మాత్రమే — వైద్య సలహా కాదు.',
        AppLanguage.hindi =>
          'केवल शैक्षिक फिटनेस और पोषण मार्गदर्शन — चिकित्सीय सलाह नहीं।',
      };
}

final appStringsProvider = Provider<AppStrings>((ref) {
  final lang = ref.watch(appLanguageProvider);
  return AppStrings(lang);
});
