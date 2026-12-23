import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_localizations.dart';

abstract final class AppStrings {
  static const Map<String, String> _urdu = {
    'Home': 'گھر',
    'Reports': 'رپورٹس',
    'Settings': 'ترتیبات',
    'Continue': 'جاری رکھیں',
    'Back': 'پیچھے',
    'Next': 'آگے',
    'Skip': 'چھوڑیں',
    'Get Started': 'شروع کریں',
    'Daily Step Goal': 'روزانہ قدموں کا ہدف',
    'Walking Streak': 'مسلسل چہل قدمی کے دن',
    'Personal Record': 'ذاتی ریکارڈ',
    'Water Intake': 'پانی پینے کی مقدار',
    'Achievement Unlocked': 'کامیابی حاصل ہوگئی',
    'Start Walking': 'چہل قدمی شروع کریں',
    'Your Progress': 'آپ کی پیش رفت',
    'Light Mode': 'روشن وضع',
    'Dark Mode': 'تاریک وضع',
    'System Default': 'سسٹم کی وضع',
    'Language': 'زبان',
    'English': 'انگریزی',
    'Urdu': 'اردو',
    'Save': 'محفوظ کریں',
    'Cancel': 'منسوخ کریں',
    'Retry': 'دوبارہ کوشش کریں',
    'Close': 'بند کریں',
    'Profile': 'پروفائل',
    'Notifications': 'اطلاعات',
    'Privacy': 'رازداری',
    'About': 'کے بارے میں',
    'Help': 'مدد',
    'Export PDF': 'PDF برآمد کریں',
    'Export CSV': 'CSV برآمد کریں',
    'Completed': 'مکمل',
    'Remaining': 'باقی',
    'Distance': 'فاصلہ',
    'Calories': 'کیلوری',
    'Active Time': 'فعال وقت',
    'Start': 'شروع',
    'Pause': 'وقفہ',
    'Resume': 'جاری رکھیں',
    'Add Water': 'پانی شامل کریں',
    'Current Streak': 'موجودہ سلسلہ',
    'Longest Streak': 'سب سے طویل سلسلہ',
    'Unlocked': 'کھلا ہوا',
    'Locked': 'مقفل',
    'Progress': 'پیش رفت',
    'Every Step Counts': 'ہر قدم اہم ہے',
    'Your first name': 'آپ کا پہلا نام',
    'A simpler way to move more,\nbuild healthy habits, and celebrate every step.':
        'مزید حرکت کرنے، صحت مند عادات بنانے اور ہر قدم کا جشن منانے کا آسان طریقہ۔',
    'Tell Us About Yourself': 'ہمیں اپنے بارے میں بتائیں',
    'This helps us personalize your step goals.':
        'اس سے ہم آپ کے قدموں کے ہدف کو آپ کے مطابق بنا سکتے ہیں۔',
    'Male': 'مرد',
    'Female': 'عورت',
    'Prefer Not to Say': 'بتانا نہیں چاہتا',
    'When Is Your Birthday?': 'آپ کی تاریخِ پیدائش کب ہے؟',
    'Your age helps us calculate a healthy pace.':
        'آپ کی عمر صحت مند رفتار حساب کرنے میں مدد دیتی ہے۔',
    'Day': 'دن',
    'Month': 'مہینہ',
    'Year': 'سال',
    'Open date picker': 'تاریخ منتخب کریں',
    'How Tall Are You?': 'آپ کی قد کتنی ہے؟',
    'We use this to estimate your walking stride.':
        'ہم اس سے چہل قدمی کے قدم کی لمبائی کا اندازہ لگاتے ہیں۔',
    "What's Your Weight?": 'آپ کا وزن کیا ہے؟',
    'This helps us better understand your activity.':
        'اس سے ہم آپ کی سرگرمی کو بہتر سمجھ سکتے ہیں۔',
    "What's Your Fitness Goal?": 'آپ کا صحت کا ہدف کیا ہے؟',
    'Choose the goal that feels right for you.':
        'وہ ہدف منتخب کریں جو آپ کے لیے مناسب ہو۔',
    'Set Your Daily Goal': 'روزانہ ہدف مقرر کریں',
    'Start with a goal that feels achievable.':
        'ایسا ہدف منتخب کریں جو حاصل کرنا ممکن ہو۔',
    "Let's Track Your Steps": 'آئیے قدم گننا شروع کریں',
    'A couple of permissions help StepTrack work smoothly.':
        'چند اجازتیں StepTrack کو درست کام کرنے میں مدد دیتی ہیں۔',
    'Physical Activity': 'جسمانی سرگرمی',
    'Personal Information': 'ذاتی معلومات',
    'Profile, birthday, height and weight':
        'پروفائل، تاریخِ پیدائش، قد اور وزن',
    'Replay App Tutorial': 'ایپ ٹیوٹوریل دوبارہ دیکھیں',
    'Activity Goals': 'سرگرمی کے اہداف',
    'Step Tracking': 'قدموں کی نگرانی',
    'Tracking Settings': 'نگرانی کی ترتیبات',
    'Measurement Preferences': 'پیمائش کی ترجیحات',
    'Units': 'اکائیاں',
    'Reminder Preferences': 'یاد دہانی کی ترجیحات',
    'Custom Reminder Schedule': 'حسبِ ضرورت یاد دہانی',
    'Water Preferences': 'پانی کی ترجیحات',
    'Water Tracking': 'پانی کی نگرانی',
    'Widgets': 'ویجٹس',
    'Home Screen Widgets': 'ہوم اسکرین ویجٹس',
    'Widget Customization': 'ویجٹ کی تخصیص',
    'Appearance': 'ظاہری شکل',
    'Theme': 'موضوع',
    'Sound & Haptic': 'آواز اور تھرتھراہٹ',
    'Accessibility': 'رسائی',
    'Application Language': 'ایپ کی زبان',
    'Data & Storage': 'ڈیٹا اور اسٹوریج',
    'Manage App Data': 'ایپ ڈیٹا کا انتظام',
    'Privacy & Permissions': 'رازداری اور اجازتیں',
    'Optional App Lock': 'اختیاری ایپ لاک',
    'Privacy Controls': 'رازداری کے کنٹرول',
    'Help & Support': 'مدد اور تعاون',
    'FAQs and Troubleshooting': 'اکثر پوچھے گئے سوالات اور مسئلہ حل',
    'Feedback & Support': 'رائے اور تعاون',
    'About StepTrack': 'StepTrack کے بارے میں',
    'Rate & Share App': 'ایپ کو ریٹ اور شیئر کریں',
    'Rate & Share': 'ریٹ اور شیئر',
    'Good Morning': 'صبح بخیر',
    'Good Afternoon': 'دوپہر بخیر',
    'Good Evening': 'شام بخیر',
    'Edit Goal': 'ہدف تبدیل کریں',
    'Custom daily goal': 'حسبِ ضرورت روزانہ ہدف',
    'Custom water amount': 'حسبِ ضرورت پانی کی مقدار',
    'Remove last entry': 'آخری اندراج ہٹائیں',
    'Start Walking Session': 'چہل قدمی کا دور شروع کریں',
    'Finish': 'مکمل کریں',
    'Hourly Activity': 'گھنٹہ وار سرگرمی',
    'Last 7 Days': 'آخری 7 دن',
    'Personal Records': 'ذاتی ریکارڈ',
    'Activity & Goal Calendar': 'سرگرمی اور ہدف کا کیلنڈر',
    'Monthly Comparison': 'ماہانہ موازنہ',
    'Walking Sessions History': 'چہل قدمی کے دوروں کی تاریخ',
    'Average Walking Duration': 'اوسط چہل قدمی کا وقت',
    'Activity Insights': 'سرگرمی کی معلومات',
    'Your Achievements': 'آپ کی کامیابیاں',
    'Share Achievement': 'کامیابی شیئر کریں',
    'Walking Streaks': 'مسلسل چہل قدمی',
    'Goal Progress': 'ہدف کی پیش رفت',
    'Weekly Comparison': 'ہفتہ وار موازنہ',
    'Your Best Day': 'آپ کا بہترین دن',
    'Daily Activity History': 'روزانہ سرگرمی کی تاریخ',
    'Export Report': 'رپورٹ برآمد کریں',
    'Select date range': 'تاریخ کی حد منتخب کریں',
    'Export report': 'رپورٹ برآمد کریں',
    'Could not load activity records.': 'سرگرمی کے ریکارڈ لوڈ نہیں ہو سکے۔',
    'Today': 'آج',
    'Daily': 'روزانہ',
    'Weekly': 'ہفتہ وار',
    'Monthly': 'ماہانہ',
    'Steps': 'قدم',
    'Water': 'پانی',
    'Small': 'چھوٹا',
    'Medium': 'درمیانہ',
    'Default': 'ڈیفالٹ',
    'Large': 'بڑا',
    'XL': 'بہت بڑا',
    'High Contrast': 'زیادہ رنگین تضاد',
    'Reduce Motion': 'حرکت کم کریں',
    'Permission denied': 'اجازت مسترد ہوگئی',
    'Permission required': 'اجازت درکار ہے',
    'Sensor unavailable': 'سینسر دستیاب نہیں',
    'Sensor error': 'سینسر میں خرابی',
    'Open settings': 'ترتیبات کھولیں',
    'Allow access': 'رسائی کی اجازت دیں',
    'Step tracking is not available right now.':
        'فی الحال قدموں کی نگرانی دستیاب نہیں ہے۔',
    'years': 'سال',
    'Optional': 'اختیاری',
  };

  static String translate(BuildContext context, String source) {
    final locale = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    if (locale == null || locale.localeName != 'ur') return source;
    if (_urdu.containsKey(source)) return _urdu[source]!;
    return source
        .replaceAll(' steps', ' قدم')
        .replaceAll(' daily goal', ' روزانہ ہدف')
        .replaceAll(' years', ' سال')
        .replaceAll(' minutes', ' منٹ')
        .replaceAll(' hours', ' گھنٹے');
  }
}

class LocalizedText extends StatelessWidget {
  const LocalizedText(
    this.source, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.semanticsLabel,
  });

  final String source;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Text(
      AppStrings.translate(context, source),
      style: style,
      textAlign: textAlign ?? TextAlign.start,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      semanticsLabel: semanticsLabel,
    );
  }
}
