import 'package:flutter/material.dart';
import 'package:step_counting/l10n/app_localizations.dart';

abstract final class AppStrings {
  static const Map<String, String> _urdu = {
    'Home': 'گھر',
    'Reports': 'رپورٹس',
    'Activity Reports': 'سرگرمی کی رپورٹس',
    'Track your walking progress': 'اپنی چہل قدمی کی پیش رفت دیکھیں',
    'Activity Graph': 'سرگرمی کا گراف',
    'Tap a point for details': 'تفصیل کے لیے کسی نقطے پر دبائیں',
    'No activity available for this period.': 'اس مدت کے لیے کوئی سرگرمی دستیاب نہیں۔',
    'Total Steps': 'کل قدم',
    'Not completed': 'مکمل نہیں',
    'Active days': 'فعال دن',
    'This Week': 'اس ہفتے',
    'Last Week': 'گزشتہ ہفتے',
    'Activity Statistics': 'سرگرمی کے اعداد و شمار',
    'Est. Calories': 'تخمینی کیلوری',
    'No recorded day in this period.': 'اس مدت میں کوئی ریکارڈ شدہ دن نہیں۔',
    'Goal completed': 'ہدف مکمل ہوگیا',
    'Goal in progress': 'ہدف جاری ہے',
    'No historical activity recorded for this period.':
        'اس مدت کے لیے کوئی تاریخی سرگرمی ریکارڈ نہیں کی گئی۔',
    'Achievements': 'کامیابیاں',
    'Create a PDF report and share it':
        'PDF رپورٹ بنائیں اور اسے شیئر کریں',
    'Estimated calories': 'تخمینی کیلوری',
    'No activity recorded for this period':
        'اس مدت کے لیے کوئی سرگرمی ریکارڈ نہیں کی گئی',
    'average steps per recorded day': 'فی ریکارڈ شدہ دن اوسط قدم',
    'goals completed': 'ہدف مکمل ہوئے',
    'Activity is steady compared with last week':
        'گزشتہ ہفتے کے مقابلے سرگرمی برقرار ہے',
    'Activity improved by': 'سرگرمی میں بہتری ہوئی',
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
    'Set Goal': 'ہدف مقرر کریں',
    'Unlock': 'غیر مقفل کریں',
    'Add': 'شامل کریں',
    'Retry': 'دوبارہ کوشش کریں',
    'Close': 'بند کریں',
    'Profile': 'پروفائل',
    'Save Profile': 'پروفائل محفوظ کریں',
    'Custom Step Goal': 'حسبِ ضرورت قدموں کا ہدف',
    'Open Android App Settings': 'Android ایپ کی ترتیبات کھولیں',
    'Manage Android Permissions': 'Android اجازتوں کا انتظام کریں',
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
    'Your full name': 'آپ کا پورا نام',
    'Please enter your full name.': 'براہ کرم اپنا پورا نام درج کریں۔',
    'Please enter your full name, not a single character.':
        'ایک حرف نہیں، اپنا پورا نام درج کریں۔',
    'A simpler way to move more,\nbuild healthy habits, and celebrate every step.': 'مزید حرکت کرنے، صحت مند عادات بنانے اور ہر قدم کا جشن منانے کا آسان طریقہ۔',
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
    'Personal Information': 'ذاتی معلومات',
    'Profile, birthday, height and weight':
        'پروفائل، تاریخِ پیدائش، قد اور وزن',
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
    'Daily Activity': 'روزانہ سرگرمی',
    'Tap a square for details': 'تفصیل کے لیے خانے پر دبائیں',
    'No saved record': 'کوئی محفوظ ریکارڈ نہیں',
    'No record': 'کوئی ریکارڈ نہیں',
    'Walking Session': 'چہل قدمی کا دور',
    'Session in progress': 'دور جاری ہے',
    'Session paused': 'دور موقوف ہے',
    'Start a verified sensor session': 'تصدیق شدہ سینسر دور شروع کریں',
    'Active time': 'فعال وقت',
    'Session': 'دور',
    'TODAY\'S STEPS': 'آج کے قدم',
    'INITIALIZING SENSOR...': 'سینسر شروع کیا جا رہا ہے...',
    'In progress': 'جاری ہے',
    "Today's Activity": 'آج کی سرگرمی',
    'Duration': 'مدت',
    'Water Goal Completed!': 'پانی کا ہدف مکمل ہوگیا!',
    'Step Goal Completed!': 'قدموں کا ہدف مکمل ہوگیا!',
    'Every step counts. Ready to set your next goal?':
        'ہر قدم اہم ہے۔ کیا آپ اگلا ہدف مقرر کرنا چاہتے ہیں؟',
    'Great progress. Would you like to review your next daily water goal?':
        'بہت اچھی پیش رفت۔ کیا آپ اپنے اگلے روزانہ پانی کے ہدف کا جائزہ لینا چاہیں گے؟',
    'Review Next Goal': 'اگلا ہدف دیکھیں',
    'Review Water Goal': 'پانی کا ہدف دیکھیں',
    'Not now': 'ابھی نہیں',
    'Choose your daily goal': 'اپنا روزانہ ہدف منتخب کریں',
    'Custom Goal': 'حسبِ ضرورت ہدف',
    'Add water': 'پانی شامل کریں',
    'Custom Amount': 'حسبِ ضرورت مقدار',
    'Every Step Makes a Difference': 'ہر قدم فرق پیدا کرتا ہے',
    'Keep moving. You are making progress.':
        'حرکت جاری رکھیں۔ آپ پیش رفت کر رہے ہیں۔',
    'Daily goal completed. You made every step count!':
        'روزانہ ہدف مکمل ہوگیا۔ آپ نے ہر قدم کو اہم بنایا!',
    'You are halfway there. Keep your momentum going.':
        'آپ آدھا راستہ طے کر چکے ہیں۔ رفتار برقرار رکھیں۔',
    'Every step makes a difference. Keep moving forward.':
        'ہر قدم فرق پیدا کرتا ہے۔ آگے بڑھتے رہیں۔',
    'No saved activity is available for the last seven days.':
        'آخری سات دنوں کی کوئی محفوظ سرگرمی دستیاب نہیں۔',
    'Hourly activity appears when the Android sensor provides reliable hourly data.':
        'جب Android سینسر قابل اعتماد گھنٹہ وار ڈیٹا فراہم کرتا ہے تو گھنٹہ وار سرگرمی دکھائی دیتی ہے۔',
    'Avg.': 'اوسط',
    'Jan': 'جنوری',
    'Feb': 'فروری',
    'Mar': 'مارچ',
    'Apr': 'اپریل',
    'May': 'مئی',
    'Jun': 'جون',
    'Jul': 'جولائی',
    'Aug': 'اگست',
    'Sep': 'ستمبر',
    'Oct': 'اکتوبر',
    'Nov': 'نومبر',
    'Dec': 'دسمبر',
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
    'Manage your app and preferences': 'اپنی ایپ اور ترجیحات کا انتظام کریں',
    'Permission, sensor and troubleshooting': 'اجازت، سینسر اور مسئلہ حل',
    'Distance, weight, height and water': 'فاصلہ، وزن، قد اور پانی',
    'Walking, goal, summary and water': 'چہل قدمی، ہدف، خلاصہ اور پانی',
    'Preview and Android widget instructions':
        'پیش نظارہ اور Android ویجٹ کی ہدایات',
    'Interface sounds and vibration': 'انٹرفیس کی آواز اور تھرتھراہٹ',
    'Interface Sounds': 'انٹرفیس کی آوازیں',
    'Play a subtle sound for supported actions': 'معاون کارروائیوں کے لیے ہلکی آواز چلائیں',
    'Haptic Feedback': 'تھرتھراہٹ کی प्रतिक्रिया',
    'Use device vibration for key actions': 'اہم کارروائیوں کے لیے ڈیوائس کی تھرتھراہٹ استعمال کریں',
    'Every day': 'ہر روز',
    'Weekdays': 'ہفتہ کے دن',
    'Custom': 'حسبِ ضرورت',
    'Widget size': 'ویجٹ کا حجم',
    'Primary metric': 'بنیادی پیمائش',
    'Text size': 'متن کا حجم',
    'Share Feedback': 'رائے شیئر کریں',
    'Refresh activity': 'سرگرمی تازہ کریں',
    '1 hr': '1 گھنٹا',
    '2 hr': '2 گھنٹے',
    '3 hr': '3 گھنٹے',
    'Water Reminder': 'پانی کی یاد دہانی',
    "Reset Today's Water Log": 'آج کے پانی کا ریکارڈ دوبارہ ترتیب دیں',
    "Today's water log was reset.": 'آج کے پانی کا ریکارڈ دوبارہ ترتیب دے دیا گیا۔',
    'Backup restored successfully.': 'بیک اپ کامیابی سے بحال ہوگیا۔',
    'No activity history to export.': 'برآمد کرنے کے لیے سرگرمی کی کوئی تاریخ نہیں۔',
    'PDF export failed.': 'PDF برآمد کرنے میں ناکامی ہوئی۔',
    'CSV export failed.': 'CSV برآمد کرنے میں ناکامی ہوئی۔',
    'Text size, contrast and motion': 'متن کا حجم، رنگین تضاد اور حرکت',
    'Backup, restore, export and reset':
        'بیک اپ، بحالی، برآمد اور دوبارہ ترتیب',
    'Local storage and Android permissions':
        'مقامی اسٹوریج اور Android اجازتیں',
    'Device authentication enabled': 'ڈیوائس کی تصدیق فعال ہے',
    'Device authentication off': 'ڈیوائس کی تصدیق بند ہے',
    'Local-only storage always enabled': 'مقامی اسٹوریج ہمیشہ فعال ہے',
    'Privacy Policy': 'رازداری کی پالیسی',
    'Data Storage Information': 'ڈیٹا اسٹوریج کی معلومات',
    'How local app data is handled': 'مقامی ایپ ڈیٹا کیسے سنبھالا جاتا ہے',
    'Preferences and activity are stored locally':
        'ترجیحات اور سرگرمی مقامی طور پر محفوظ ہیں',
    'StepTrack stores profile details, preferences, daily activity and water records on this device. The app does not include advertising or analytics services.': 'StepTrack پروفائل کی تفصیلات، ترجیحات، روزانہ سرگرمی اور پانی کے ریکارڈ اس ڈیوائس پر محفوظ کرتا ہے۔ ایپ میں اشتہاری یا تجزیاتی خدمات شامل نہیں ہیں۔',
    'Physical activity permission is used only to read Android step sensor data. Notification permission is used only for reminders you enable.': 'جسمانی سرگرمی کی اجازت صرف Android قدم سینسر کا ڈیٹا پڑھنے کے لیے استعمال ہوتی ہے۔ اطلاع کی اجازت صرف آپ کی فعال کردہ یاد دہانیوں کے لیے استعمال ہوتی ہے۔',
    'Backup files are created only when you choose Backup Activity Data and are shared through Android. You can delete activity history or reset all app data from Data & Storage.': 'بیک اپ فائل صرف آپ کے "سرگرمی ڈیٹا کا بیک اپ" منتخب کرنے پر بنائی جاتی ہے اور Android کے ذریعے شیئر کی جاتی ہے۔ آپ "ڈیٹا اور اسٹوریج" سے سرگرمی کی تاریخ حذف یا تمام ایپ ڈیٹا ری سیٹ کر سکتے ہیں۔',
    'StepTrack uses Android local storage for profile information, preferences, activity records and water entries. No cloud account is required.': 'StepTrack پروفائل کی معلومات، ترجیحات، سرگرمی کے ریکارڈ اور پانی کی اندراجات کے لیے Android مقامی اسٹوریج استعمال کرتا ہے۔ کلاؤڈ اکاؤنٹ درکار نہیں۔',
    'Clear Activity History removes saved daily activity records. Reset Application Data removes profile, goals, preferences, water entries and activity history.': 'سرگرمی کی تاریخ صاف کرنے سے محفوظ روزانہ سرگرمی کے ریکارڈ حذف ہوتے ہیں۔ ایپ ڈیٹا ری سیٹ کرنے سے پروفائل، اہداف، ترجیحات، پانی کی اندراجات اور سرگرمی کی تاریخ حذف ہوتی ہے۔',
    'Notification permission is required.': 'اطلاع کی اجازت درکار ہے۔',
    'Enter a step goal between 1,000 and 50,000.':
        '1,000 سے 50,000 کے درمیان قدموں کا ہدف درج کریں۔',
    'Keep at least one reminder day selected.':
        'کم از کم ایک یاد دہانی کا دن منتخب رکھیں۔',
    'Compatible step counter available': 'موافق قدم گننے والا سینسر دستیاب ہے',
    'Compatible step counter unavailable':
        'موافق قدم گننے والا سینسر دستیاب نہیں',
    'Checking sensor availability...': 'سینسر کی دستیابی چیک کی جا رہی ہے...',
    'Require Device Authentication': 'ڈیوائس کی تصدیق لازم کریں',
    'Use Android biometric or device credential when opening the app':
        'ایپ کھولتے وقت Android بایومٹرک یا ڈیوائس اسناد استعمال کریں',
    'App lock is optional and uses Android device authentication. StepTrack does not store your biometric data.':
        'ایپ لاک اختیاری ہے اور Android ڈیوائس کی تصدیق استعمال کرتا ہے۔ StepTrack آپ کا بایومٹرک ڈیٹا محفوظ نہیں کرتا۔',
    'Selected days are used by enabled walking, summary, motivation and water reminders.':
        'منتخب دن فعال چہل قدمی، خلاصہ، حوصلہ افزائی اور پانی کی یاد دہانیوں کے لیے استعمال ہوتے ہیں۔',
    'StepTrack currently stores activity, profile and preferences locally. No advertising or analytics SDK is included.':
        'StepTrack فی الحال سرگرمی، پروفائل اور ترجیحات مقامی طور پر محفوظ کرتا ہے۔ اشتہاری یا تجزیاتی SDK شامل نہیں ہے۔',
    'The selected preview preference is saved. Android native widgets must still be added from the Home Screen widget menu.':
        'منتخب پیش نظارہ کی ترجیح محفوظ ہوگئی ہے۔ Android کے مقامی ویجٹس اب بھی ہوم اسکرین کے ویجٹ مینو سے شامل کرنے ہوں گے۔',
    'Share feedback through Android. StepTrack does not send feedback automatically.':
        'Android کے ذریعے رائے شیئر کریں۔ StepTrack خود بخود رائے نہیں بھیجتا۔',
    'No verified walking sessions have been saved.':
        'کوئی تصدیق شدہ چہل قدمی کا دور محفوظ نہیں کیا گیا۔',
    'Reminder days': 'یاد دہانی کے دن',
    'Week': 'ہفتہ',
    'M': 'پ',
    'T': 'م',
    'W': 'ب',
    'F': 'ج',
    'S': 'ہ',
    'Achievement details': 'کامیابی کی تفصیلات',
    'Unable to restore saved app data.': 'محفوظ ایپ ڈیٹا بحال نہیں ہو سکا۔',
    'Daily Walking Reminder': 'روزانہ چہل قدمی کی یاد دہانی',
    'Goal Completion Notification': 'ہدف مکمل ہونے کی اطلاع',
    'Daily Activity Summary': 'روزانہ سرگرمی کا خلاصہ',
    'Walking Motivation Reminder': 'چہل قدمی کی حوصلہ افزائی کی یاد دہانی',
    'Granted': 'اجازت دی گئی',
    'Denied': 'انکار کردیا گیا',
    'Physical Activity Permission': 'جسمانی سرگرمی کی اجازت',
    'Notification Permission': 'اطلاعات کی اجازت',
    'Sensor Availability': 'سینسر کی دستیابی',
    'Daily Water Goal': 'روزانہ پانی کا ہدف',
    'Water Unit': 'پانی کی اکائی',
    'Milliliters': 'ملی لیٹر',
    'Fluid Ounces': 'فلوئڈ اونس',
    'Reminder Interval': 'یاد دہانی کا وقفہ',
    'Personal Details': 'ذاتی معلومات',
    'Birthday': 'تاریخ پیدائش',
    'Height': 'قد',
    'Weight': 'وزن',
    'Gender': 'صنف',
    'Age': 'عمر',
    'Why is permission required?': 'اجازت کیوں درکار ہے؟',
    'Physical activity permission allows Android to provide sensor data.':
        'جسمانی سرگرمی کی اجازت Android کو سینسر ڈیٹا فراہم کرنے دیتی ہے۔',
    'How do I add widgets?': 'میں ویجٹس کیسے شامل کروں؟',
    'Long press your Android Home Screen, choose Widgets, then select StepTrack.':
        'Android ہوم اسکرین کو دیر تک دبائیں، ویجٹس منتخب کریں، پھر StepTrack چنیں۔',
    'What if the sensor is unavailable?': 'اگر سینسر دستیاب نہ ہو تو کیا کریں؟',
    'Check Android permission, sensor support and restart the app.':
        'Android کی اجازت، سینسر کی سپورٹ اور ایپ دوبارہ شروع کرنے کی جانچ کریں۔',
    'StepTrack is a local-first walking and activity companion. The app does not display advertisements or subscriptions.':
        'StepTrack مقامی طور پر محفوظ رہنے والا چہل قدمی اور سرگرمی کا ساتھی ہے۔ ایپ اشتہارات یا سبسکرپشن نہیں دکھاتی۔',
    'Developer information: StepTrack application. Terms and conditions are provided with the app release.':
        'ڈویلپر کی معلومات: StepTrack ایپلیکیشن۔ شرائط و ضوابط ایپ ریلیز کے ساتھ فراہم کیے گئے ہیں۔',
    'Mon': 'پیر',
    'Tue': 'منگل',
    'Wed': 'بدھ',
    'Thu': 'جمعرات',
    'Fri': 'جمعہ',
    'Sat': 'ہفتہ',
    'Sun': 'اتوار',
    'Weekly Streak': 'ہفتہ وار تسلسل',
    'Monthly Streak': 'ماہانہ تسلسل',
    'Welcome to Home': 'ہوم میں خوش آمدید',
    'Home Step Counter': 'ہوم قدم شمار',
    'Your Home dashboard brings today’s walking and wellness information together.':
        'آپ کا ہوم ڈیش بورڈ آج کی چہل قدمی اور تندرستی کی معلومات ایک جگہ دکھاتا ہے۔',
    'Track your daily steps automatically and monitor your walking progress.':
        'اپنے روزانہ قدم خودکار طور پر شمار کریں اور چہل قدمی کی پیش رفت دیکھیں۔',
    'Set your daily walking goal and see how much remains.':
        'اپنا روزانہ چہل قدمی کا ہدف مقرر کریں اور باقی مقدار دیکھیں۔',
    'Add water entries and monitor your daily hydration progress.':
        'پانی کے اندراجات شامل کریں اور روزانہ پانی پینے کی پیش رفت دیکھیں۔',
    'Explore daily, weekly and monthly activity reports.':
        'روزانہ، ہفتہ وار اور ماہانہ سرگرمی کی رپورٹس دیکھیں۔',
    'Review verified goal achievements and personal records.':
        'تصدیق شدہ ہدف کی کامیابیاں اور ذاتی ریکارڈ دیکھیں۔',
    'Keep your verified walking streak growing one completed day at a time.':
        'اپنا تصدیق شدہ چہل قدمی کا تسلسل ہر مکمل دن کے ساتھ بڑھاتے رہیں۔',
    'Manage personal information, goals, notifications and preferences.':
        'ذاتی معلومات، اہداف، اطلاعات اور ترجیحات کا انتظام کریں۔',
    'Close tutorial': 'ٹیوٹوریل بند کریں',
    'Daily Walking': 'روزانہ چہل قدمی',
    'Improve Daily Activity': 'روزانہ سرگرمی بہتر کریں',
    'Build a Walking Habit': 'چہل قدمی کی عادت بنائیں',
    'General Fitness': 'عمومی تندرستی',
    'Physical Activity': 'جسمانی سرگرمی',
    'Count your steps throughout the day and keep your progress up to date.':
        'دن بھر اپنے قدم شمار کریں اور پیش رفت تازہ رکھیں۔',
    'Get gentle reminders to move. This permission is optional.':
        'حرکت کی ہلکی یاد دہانی حاصل کریں۔ یہ اجازت اختیاری ہے۔',
    'e.g. 7,500': 'مثلاً 7,500',
    'Notifications are enabled.': 'اطلاعات فعال ہیں۔',
    'Enable optional reminders to keep your walking habit going.':
        'اپنی چہل قدمی کی عادت جاری رکھنے کے لیے اختیاری یاد دہانییں فعال کریں۔',
    'Enabled': 'فعال',
    'Enable Notifications': 'اطلاعات فعال کریں',
    'StepTrack reminders': 'StepTrack یاد دہانییں',
    'Rate StepTrack': 'StepTrack کو ریٹ کریں',
    'Open the Android Play Store listing': 'Android Play Store کی لسٹنگ کھولیں',
    'Share StepTrack': 'StepTrack شیئر کریں',
    'Share the app through Android': 'Android کے ذریعے ایپ شیئر کریں',
    'Try StepTrack - Every Step Counts': 'StepTrack آزمائیں - ہر قدم اہم ہے',
    'Previous month has no recorded activity.': 'گزشتہ مہینہ میں کوئی سرگرمی ریکارڈ نہیں۔',
    'Activity is steady compared with the previous month.':
        'گزشتہ مہینہ کے مقابلے سرگرمی مستحکم ہے۔',
    'No reliable walking duration available':
        'قابل اعتماد چہل قدمی کی مدت دستیاب نہیں',
  };

  static String translate(BuildContext context, String source) {
    final locale = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    if (locale == null || locale.localeName != 'ur') return source;
    if (_urdu.containsKey(source)) return _urdu[source]!;
    var translated = source
        .replaceAll('Birthday:', 'تاریخ پیدائش:')
        .replaceAll('Reminder time:', 'یاد دہانی کا وقت:')
        .replaceAll('Data operation failed:', 'ڈیٹا کارروائی ناکام ہوگئی:')
        .replaceAll('PDF export failed.', 'PDF برآمد کرنے میں ناکامی ہوئی۔')
        .replaceAll('CSV export failed.', 'CSV برآمد کرنے میں ناکامی ہوئی۔')
        .replaceAll('PDF export failed.', 'PDF برآمد کرنے میں ناکامی ہوئی۔')
        .replaceAll('CSV export failed.', 'CSV برآمد کرنے میں ناکامی ہوئی۔')
        .replaceAll('Data operation failed:', 'ڈیٹا کارروائی ناکام ہوگئی:')
        .replaceAll(' daily goal', ' روزانہ ہدف')
        .replaceAll(' average steps per recorded day', ' فی ریکارڈ شدہ دن اوسط قدم')
        .replaceAll(' goals completed', ' ہدف مکمل ہوئے')
        .replaceAll(' steps/day', ' قدم/دن')
        .replaceAll(' steps', ' قدم')
        .replaceAll(' Steps', ' قدم')
        .replaceAll(' Activity improved by ', ' سرگرمی میں بہتری ہوئی ')
        .replaceAll(' compared with last week', ' گزشتہ ہفتے کے مقابلے')
        .replaceAll('Average:', 'اوسط:')
        .replaceAll('Current Streak:', 'موجودہ تسلسل:')
        .replaceAll('Longest Streak:', 'طویل ترین تسلسل:')
        .replaceAll(' Days', ' دن')
        .replaceAll('Achievements Unlocked', 'کامیابیاں حاصل ہوگئیں')
        .replaceAll('overall progress', 'مجموعی پیش رفت')
        .replaceAll(' years', ' سال')
        .replaceAll(' minutes', ' منٹ')
        .replaceAll(' hours', ' گھنٹے')
        .replaceAll(' steps', ' قدم')
        .replaceAll(' days', ' دن')
        .replaceAll(' day', ' دن')
        .replaceAll(' active ', ' فعال ')
        .replaceAll(' · estimate', ' · اندازہ')
        .replaceAll('Jan', 'جنوری')
        .replaceAll('Feb', 'فروری')
        .replaceAll('Mar', 'مارچ')
        .replaceAll('Apr', 'اپریل')
        .replaceAll('May', 'مئی')
        .replaceAll('Jun', 'جون')
        .replaceAll('Jul', 'جولائی')
        .replaceAll('Aug', 'اگست')
        .replaceAll('Sep', 'ستمبر')
        .replaceAll('Oct', 'اکتوبر')
        .replaceAll('Nov', 'نومبر')
        .replaceAll('Dec', 'دسمبر');
    return translated;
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
