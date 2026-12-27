import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_store.dart';

/// Supported languages across Vishnu Enterprises (Owner, Labor & Customer apps).
enum AppLanguage {
  en('en', 'English', 'English'),
  hi('hi', 'हिन्दी', 'Hindi'),
  bn('bn', 'বাংলা', 'Bengali'),
  mr('mr', 'मराठी', 'Marathi'),
  gu('gu', 'ગુજરાતી', 'Gujarati'),
  pa('pa', 'ਪੰਜਾਬੀ', 'Punjabi'),
  ta('ta', 'தமிழ்', 'Tamil'),
  te('te', 'తెలుగు', 'Telugu');

  const AppLanguage(this.code, this.nativeName, this.englishName);

  final String code;
  final String nativeName;
  final String englishName;

  static AppLanguage fromCode(String? code) {
    for (final lang in AppLanguage.values) {
      if (lang.code == code) return lang;
    }
    return AppLanguage.en;
  }
}

/// Lightweight, zero-dependency localization lookup for all 3 apps.
/// Falls back cleanly to English if a string key is not yet translated.
class AppStrings {
  const AppStrings(this.lang);

  final AppLanguage lang;

  /// Reads the active language from [AppStore] in the widget tree.
  /// Returns English safely if used inside an isolated test without [AppStore].
  static AppStrings of(BuildContext context) {
    try {
      return AppStrings(context.watch<AppStore>().language);
    } catch (_) {
      return const AppStrings(AppLanguage.en);
    }
  }

  String _t(String key) {
    return _translations[lang.code]?[key] ?? _translations['en']![key] ?? key;
  }

  // --- Language Picker ---
  String get chooseLanguage => _t('choose_language');
  String get chooseLanguageSub => _t('choose_language_sub');
  String get continueText => _t('continue');
  String get language => _t('language');
  String get changeLanguage => _t('change_language');

  // --- Auth & Common ---
  String get signOut => _t('sign_out');
  String get signInWithGoogle => _t('sign_in_google');
  String get signingIn => _t('signing_in');
  String get signIn => _t('sign_in');
  String get ownerSignIn => _t('owner_sign_in');
  String get workerSignIn => _t('worker_sign_in');
  String get customerSignIn => _t('customer_sign_in');
  String get ownerPortalTitle => _t('owner_portal_title');
  String get workerPortalTitle => _t('worker_portal_title');
  String get customerPortalTitle => _t('customer_portal_title');
  String get ownerLoginSub => _t('owner_login_sub');
  String get workerLoginSub => _t('worker_login_sub');
  String get customerLoginSub => _t('customer_login_sub');
  String get staySignedIn => _t('stay_signed_in');
  String get workerName => _t('worker_name');
  String get password => _t('password');
  String get completeProfile => _t('complete_profile');
  String get oneTimeSetup => _t('one_time_setup');
  String get fullNameShop => _t('full_name_shop');
  String get mobileNumber => _t('mobile_number');
  String get saveOpenCatalog => _t('save_open_catalog');
  String get cancel => _t('cancel');
  String get save => _t('save');

  // --- Owner Tabs ---
  String get ownerDashboard => _t('owner_dashboard');
  String get ordersAndDispatch => _t('orders_dispatch');
  String get imageBillMaker => _t('image_bill_maker');
  String get laborAndApprovals => _t('labor_approvals');
  String get ledgersAndRates => _t('ledgers_rates');
  String get tabHome => _t('tab_home');
  String get tabOrders => _t('tab_orders');
  String get tabBills => _t('tab_bills');
  String get tabLabor => _t('tab_labor');
  String get tabLedgers => _t('tab_ledgers');

  // --- Owner Dashboard ---
  String get todaysOutput => _t('todays_output');
  String get customerRates => _t('customer_rates');
  String get addLabor => _t('add_labor');
  String get addCustomer => _t('add_customer');
  String get addProduct => _t('add_product');
  String get quickActions => _t('quick_actions');

  // --- Labor Tabs & Labels ---
  String get tabLogWork => _t('tab_log_work');
  String get tabHistory => _t('tab_history');
  String get tabMyLedger => _t('tab_my_ledger');
  String get submitWork => _t('submit_work');
  String get salariedStaff => _t('salaried_staff');

  // --- Customer Tabs & Labels ---
  String get tabCatalog => _t('tab_catalog');
  String get tabMyOrders => _t('tab_my_orders');
  String get visorCatalog => _t('visor_catalog');
  String get searchProductHint => _t('search_product_hint');
  String get placeOrder => _t('place_order');
  String get billsAndLedger => _t('bills_and_ledger');

  // --- Internet & Update Gate ---
  String get checkingInternet => _t('checking_internet');
  String get internetRequired => _t('internet_required');
  String get internetRequiredSub => _t('internet_required_sub');
  String get retryConnection => _t('retry_connection');
  String get updateAvailable => _t('update_available');
  String get downloadInstall => _t('download_install');

  // --- Launcher ---
  String get selectWorkspace => _t('select_workspace');
  String get ownerApp => _t('owner_app');
  String get laborApp => _t('labor_app');
  String get customerApp => _t('customer_app');

  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'choose_language': 'Choose Your Language',
      'choose_language_sub': 'Select your preferred language. You can change it anytime from the top bar.',
      'continue': 'Continue',
      'language': 'Language',
      'change_language': 'Change Language',
      'sign_out': 'Sign out',
      'sign_in_google': 'Sign in with Google',
      'signing_in': 'Signing in...',
      'sign_in': 'Sign In',
      'owner_sign_in': 'Owner Sign In',
      'worker_sign_in': 'Worker Sign In',
      'customer_sign_in': 'Customer Sign In',
      'owner_portal_title': 'Vishnu Enterprises — Owner Portal',
      'worker_portal_title': 'Vishnu Enterprises — Worker App',
      'customer_portal_title': 'Vishnu Enterprises Buyer Portal',
      'owner_login_sub': 'One-time Google sign-in restricted to authorized admin email.',
      'worker_login_sub': 'Login once with your name and password given by the Owner.',
      'customer_login_sub': 'One-time Google sign-in. Returning buyers go straight in; new buyers enter Name & Phone once.',
      'stay_signed_in': 'Stay signed in automatically after your first login.',
      'worker_name': 'Worker Name',
      'password': 'Password',
      'complete_profile': 'Complete Your Profile',
      'one_time_setup': 'One-time Setup',
      'full_name_shop': 'Full Name / Shop Name',
      'mobile_number': 'Mobile Number',
      'save_open_catalog': 'Save & Open Catalog',
      'cancel': 'Cancel',
      'save': 'Save',
      'owner_dashboard': 'Owner Dashboard',
      'orders_dispatch': 'Orders & Dispatch',
      'image_bill_maker': 'Image Bill Maker',
      'labor_approvals': 'Labor & Approvals',
      'ledgers_rates': 'Ledgers & Rates',
      'tab_home': 'Home',
      'tab_orders': 'Orders',
      'tab_bills': 'Bills',
      'tab_labor': 'Labor',
      'tab_ledgers': 'Ledgers',
      'todays_output': "TODAY'S OUTPUT (ASSEMBLY & CUTTING)",
      'customer_rates': 'Customer Rates',
      'add_labor': 'Add Labor',
      'add_customer': 'Add Customer',
      'add_product': 'Add Product',
      'quick_actions': 'Quick Actions',
      'tab_log_work': 'Log Work',
      'tab_history': 'History',
      'tab_my_ledger': 'My Ledger',
      'submit_work': 'Submit Work',
      'salaried_staff': 'Salaried Staff',
      'tab_catalog': 'Catalog',
      'tab_my_orders': 'My Orders',
      'visor_catalog': 'Visor Catalog',
      'search_product_hint': 'Search product name, SKU, or category...',
      'place_order': 'Place Order',
      'bills_and_ledger': 'Bills & Ledger',
      'checking_internet': 'Checking internet & updates...',
      'internet_required': 'Internet Connection Required',
      'internet_required_sub': 'Vishnu Enterprises works online only so your orders, bills, ledgers, and updates stay live and accurate.',
      'retry_connection': 'Retry Connection',
      'update_available': 'Update Available',
      'download_install': 'Download & Install Update',
      'select_workspace': 'Select App Workspace',
      'owner_app': 'Owner App',
      'labor_app': 'Labor App',
      'customer_app': 'Customer App',
    },
    'hi': {
      'choose_language': 'अपनी भाषा चुनें',
      'choose_language_sub': 'अपनी पसंदीदा भाषा चुनें। आप इसे कभी भी ऊपर के आइकन से बदल सकते हैं।',
      'continue': 'आगे बढ़ें',
      'language': 'भाषा',
      'change_language': 'भाषा बदलें',
      'sign_out': 'लॉग आउट',
      'sign_in_google': 'Google से लॉगिन करें',
      'signing_in': 'लॉगिन हो रहा है...',
      'sign_in': 'लॉगिन करें',
      'owner_sign_in': 'ओनर लॉगिन',
      'worker_sign_in': 'लेबर लॉगिन',
      'customer_sign_in': 'कस्टमर लॉगिन',
      'owner_portal_title': 'विष्णु एंटरप्राइजेज — ओनर पोर्टल',
      'worker_portal_title': 'विष्णु एंटरप्राइजेज — लेबर ऐप',
      'customer_portal_title': 'विष्णु एंटरप्राइजेज कस्टमर पोर्टल',
      'owner_login_sub': 'केवल अधिकृत ओनर ईमेल से एक बार Google लॉगिन करें।',
      'worker_login_sub': 'ओनर द्वारा दिए गए नाम और पासवर्ड से एक बार लॉगिन करें।',
      'customer_login_sub': 'एक बार Google लॉगिन। पुराने ग्राहक सीधे खुलेंगे; नए ग्राहक एक बार नाम व नंबर भरें।',
      'stay_signed_in': 'पहली बार लॉगिन के बाद आप हमेशा लॉगिन रहेंगे।',
      'worker_name': 'कारीगर का नाम',
      'password': 'पासवर्ड',
      'complete_profile': 'प्रोफ़ाइल पूरी करें',
      'one_time_setup': 'एक बार का सेटअप',
      'full_name_shop': 'पूरा नाम / दुकान का नाम',
      'mobile_number': 'मोबाइल नंबर',
      'save_open_catalog': 'सेव करें और कैटलॉग खोलें',
      'cancel': 'रद्द करें',
      'save': 'सेव करें',
      'owner_dashboard': 'ओनर डैशबोर्ड',
      'orders_dispatch': 'ऑर्डर और डिस्पैच',
      'image_bill_maker': 'बिल / इनवॉइस मेकर',
      'labor_approvals': 'लेबर और अप्रूवल',
      'ledgers_rates': 'लेजर और रेट्स',
      'tab_home': 'होम',
      'tab_orders': 'ऑर्डर',
      'tab_bills': 'बिल',
      'tab_labor': 'लेबर',
      'tab_ledgers': 'लेजर',
      'todays_output': 'आज का काम (असेंबली और कटिंग)',
      'customer_rates': 'कस्टमर रेट्स',
      'add_labor': 'लेबर जोड़ें',
      'add_customer': 'कस्टमर जोड़ें',
      'add_product': 'प्रोडक्ट जोड़ें',
      'quick_actions': 'त्वरित कार्य',
      'tab_log_work': 'काम दर्ज',
      'tab_history': 'इतिहास',
      'tab_my_ledger': 'मेरा लेजर',
      'submit_work': 'काम भेजें',
      'salaried_staff': 'वेतन कर्मचारी',
      'tab_catalog': 'कैटलॉग',
      'tab_my_orders': 'मेरे ऑर्डर',
      'visor_catalog': 'वाइज़र कैटलॉग',
      'search_product_hint': 'प्रोडक्ट नाम, SKU या कैटेगरी खोजें...',
      'place_order': 'ऑर्डर करें',
      'bills_and_ledger': 'बिल और लेजर',
      'checking_internet': 'इंटरनेट और अपडेट जाँचे जा रहे हैं...',
      'internet_required': 'इंटरनेट कनेक्शन ज़रूरी है',
      'internet_required_sub': 'विष्णु एंटरप्राइजेज केवल ऑनलाइन चलता है ताकि सभी ऑर्डर, बिल, लेजर और अपडेट लाइव रहें।',
      'retry_connection': 'फिर से कोशिश करें',
      'update_available': 'नया अपडेट उपलब्ध है',
      'download_install': 'अपडेट डाउनलोड और इंस्टॉल करें',
      'select_workspace': 'ऐप चुनें',
      'owner_app': 'ओनर ऐप',
      'labor_app': 'लेबर ऐप',
      'customer_app': 'कस्टमर ऐप',
    },
    'bn': {
      'choose_language': 'আপনার ভাষা বেছে নিন',
      'choose_language_sub': 'আপনার পছন্দের ভাষা নির্বাচন করুন। পরে যেকোনো সময় পরিবর্তন করতে পারবেন।',
      'continue': 'এগিয়ে যান',
      'language': 'ভাষা',
      'change_language': 'ভাষা পরিবর্তন',
      'sign_out': 'লগ আউট',
      'sign_in_google': 'Google দিয়ে লগইন',
      'signing_in': 'লগইন হচ্ছে...',
      'sign_in': 'লগইন',
      'owner_sign_in': 'ওনার লগইন',
      'worker_sign_in': 'লেবার লগইন',
      'customer_sign_in': 'কাস্টমার লগইন',
      'worker_name': 'কর্মীর নাম',
      'password': 'পাসওয়ার্ড',
      'owner_dashboard': 'ওনার ড্যাশবোর্ড',
      'orders_dispatch': 'অর্ডার ও ডিসপ্যাচ',
      'image_bill_maker': 'বিল মেকার',
      'labor_approvals': 'লেবার ও অনুমোদন',
      'ledgers_rates': 'লেজার ও রেট',
      'tab_home': 'হোম',
      'tab_orders': 'অর্ডার',
      'tab_bills': 'বিল',
      'tab_labor': 'লেবার',
      'tab_ledgers': 'লেজার',
      'customer_rates': 'কাস্টমার রেট',
      'add_labor': 'লেবার যোগ',
      'add_customer': 'কাস্টমার যোগ',
      'add_product': 'পণ্য যোগ',
      'tab_log_work': 'কাজ লিখুন',
      'tab_history': 'ইতিহাস',
      'tab_my_ledger': 'আমার লেজার',
      'tab_catalog': 'ক্যাটালগ',
      'tab_my_orders': 'আমার অর্ডার',
      'internet_required': 'ইন্টারনেট সংযোগ প্রয়োজন',
      'retry_connection': 'আবার চেষ্টা করুন',
      'update_available': 'নতুন আপডেট আছে',
      'download_install': 'ডাউনলোড ও ইনস্টল করুন',
    },
    'mr': {
      'choose_language': 'तुमची भाषा निवडा',
      'choose_language_sub': 'पसंतीची भाषा निवडा. तुम्ही नंतर कधीही बदलू शकता.',
      'continue': 'पुढे जा',
      'language': 'भाषा',
      'change_language': 'भाषा बदला',
      'sign_out': 'लॉग आउट',
      'sign_in_google': 'Google ने लॉगिन करा',
      'signing_in': 'लॉगिन होत आहे...',
      'sign_in': 'लॉगिन',
      'owner_sign_in': 'ओनर लॉगिन',
      'worker_sign_in': 'कामगार लॉगिन',
      'customer_sign_in': 'ग्राहक लॉगिन',
      'worker_name': 'कामगाराचे नाव',
      'password': 'पासवर्ड',
      'owner_dashboard': 'ओनर डॅशबोर्ड',
      'orders_dispatch': 'ऑर्डर आणि डिस्पॅच',
      'image_bill_maker': 'बिल मेकर',
      'labor_approvals': 'कामगार आणि मंजुरी',
      'ledgers_rates': 'लेजर आणि दर',
      'tab_home': 'होम',
      'tab_orders': 'ऑर्डर',
      'tab_bills': 'बिल',
      'tab_labor': 'कामगार',
      'tab_ledgers': 'लेजर',
      'customer_rates': 'ग्राहक दर',
      'add_labor': 'कामगार जोडा',
      'add_customer': 'ग्राहक जोडा',
      'add_product': 'प्रोडक्ट जोडा',
      'tab_log_work': 'काम नोंदवा',
      'tab_history': 'इतिहास',
      'tab_my_ledger': 'माझे लेजर',
      'tab_catalog': 'कॅटलॉग',
      'tab_my_orders': 'माझ्या ऑर्डर',
      'internet_required': 'इंटरनेट कनेक्शन आवश्यक आहे',
      'retry_connection': 'पुन्हा प्रयत्न करा',
      'update_available': 'नवीन अपडेट उपलब्ध',
      'download_install': 'अपडेट डाउनलोड करा',
    },
    'gu': {
      'choose_language': 'તમારી ભાષા પસંદ કરો',
      'choose_language_sub': 'તમારી પસંદની ભાષા પસંદ કરો. તમે ગમે ત્યારે બદલી શકો છો.',
      'continue': 'આગળ વધો',
      'language': 'ભાષા',
      'change_language': 'ભાષા બદલો',
      'sign_out': 'લોગ આઉટ',
      'sign_in_google': 'Google થી સાઇન ઇન',
      'signing_in': 'સાઇન ઇન થઈ રહ્યું છે...',
      'sign_in': 'સાઇન ઇન',
      'owner_sign_in': 'ઓનર લોગિન',
      'worker_sign_in': 'લેબર લોગિન',
      'customer_sign_in': 'ગ્રાહક લોગિન',
      'worker_name': 'કારીગરનું નામ',
      'password': 'પાસવર્ડ',
      'owner_dashboard': 'ઓનર ડેશબોર્ડ',
      'orders_dispatch': 'ઓર્ડર અને ડિસ્પેચ',
      'image_bill_maker': 'બિલ મેકર',
      'labor_approvals': 'લેબર અને મંજૂરી',
      'ledgers_rates': 'લેજર અને ભાવ',
      'tab_home': 'હોમ',
      'tab_orders': 'ઓર્ડર',
      'tab_bills': 'બિલ',
      'tab_labor': 'લેબર',
      'tab_ledgers': 'લેજર',
      'customer_rates': 'ગ્રાહક ભાવ',
      'add_labor': 'લેબર ઉમેરો',
      'add_customer': 'ગ્રાહક ઉમેરો',
      'add_product': 'પ્રોડક્ટ ઉમેરો',
      'tab_log_work': 'કામ નોંધો',
      'tab_history': 'ઇતિહાસ',
      'tab_my_ledger': 'મારું લેજર',
      'tab_catalog': 'કેટલોગ',
      'tab_my_orders': 'મારા ઓર્ડર',
      'internet_required': 'ઇન્ટરનેટ કનેક્શન જરૂરી છે',
      'retry_connection': 'ફરી પ્રયત્ન કરો',
      'update_available': 'નવું અપડેટ ઉપલબ્ધ છે',
      'download_install': 'ડાઉનલોડ અને ઇન્સ્ટોલ કરો',
    },
    'pa': {
      'choose_language': 'ਆਪਣੀ ਭਾਸ਼ਾ ਚੁਣੋ',
      'choose_language_sub': 'ਆਪਣੀ ਪਸੰਦ ਦੀ ਭਾਸ਼ਾ ਚੁਣੋ। ਤੁਸੀਂ ਕਦੇ ਵੀ ਬਦਲ ਸਕਦੇ ਹੋ।',
      'continue': 'ਅੱਗੇ ਵਧੋ',
      'language': 'ਭਾਸ਼ਾ',
      'change_language': 'ਭਾਸ਼ਾ ਬਦਲੋ',
      'sign_out': 'ਲਾਗ ਆਉਟ',
      'sign_in_google': 'Google ਨਾਲ ਲਾਗਇਨ ਕਰੋ',
      'signing_in': 'ਲਾਗਇਨ ਹੋ ਰਿਹਾ ਹੈ...',
      'sign_in': 'ਲਾਗਇਨ',
      'owner_sign_in': 'ਓਨਰ ਲਾਗਇਨ',
      'worker_sign_in': 'ਲੇਬਰ ਲਾਗਇਨ',
      'customer_sign_in': 'ਗਾਹਕ ਲਾਗਇਨ',
      'worker_name': 'ਕਾਮੇ ਦਾ ਨਾਮ',
      'password': 'ਪਾਸਵਰਡ',
      'owner_dashboard': 'ਓਨਰ ਡੈਸ਼ਬੋਰਡ',
      'orders_dispatch': 'ਆਰਡਰ ਅਤੇ ਡਿਸਪੈਚ',
      'image_bill_maker': 'ਬਿੱਲ ਮੇਕਰ',
      'labor_approvals': 'ਲੇਬਰ ਅਤੇ ਮਨਜ਼ੂਰੀ',
      'ledgers_rates': 'ਲੇਜਰ ਅਤੇ ਰੇਟ',
      'tab_home': 'ਹੋਮ',
      'tab_orders': 'ਆਰਡਰ',
      'tab_bills': 'ਬਿੱਲ',
      'tab_labor': 'ਲੇਬਰ',
      'tab_ledgers': 'ਲੇਜਰ',
      'customer_rates': 'ਗਾਹਕ ਰੇਟ',
      'add_labor': 'ਲੇਬਰ ਜੋੜੋ',
      'add_customer': 'ਗਾਹਕ ਜੋੜੋ',
      'add_product': 'ਪ੍ਰੋਡਕਟ ਜੋੜੋ',
      'tab_log_work': 'ਕੰਮ ਦਰਜ ਕਰੋ',
      'tab_history': 'ਇਤਿਹਾਸ',
      'tab_my_ledger': 'ਮੇਰਾ ਲੇਜਰ',
      'tab_catalog': 'ਕੈਟਾਲਾਗ',
      'tab_my_orders': 'ਮੇਰੇ ਆਰਡਰ',
      'internet_required': 'ਇੰਟਰਨੈੱਟ ਕਨੈਕਸ਼ਨ ਜ਼ਰੂਰੀ ਹੈ',
      'retry_connection': 'ਦੁਬਾਰਾ ਕੋਸ਼ਿਸ਼ ਕਰੋ',
      'update_available': 'ਨਵਾਂ ਅਪਡੇਟ ਉਪਲਬਧ ਹੈ',
      'download_install': 'ਡਾਊਨਲੋਡ ਅਤੇ ਇੰਸਟਾਲ ਕਰੋ',
    },
    'ta': {
      'choose_language': 'உங்கள் மொழியைத் தேர்வுசெய்யவும்',
      'choose_language_sub': 'விருப்பமான மொழியைத் தேர்ந்தெடுக்கவும். எப்போது வேண்டுமானாலும் மாற்றலாம்.',
      'continue': 'தொடரவும்',
      'language': 'மொழி',
      'change_language': 'மொழியை மாற்று',
      'sign_out': 'வெளியேறு',
      'sign_in_google': 'Google மூலம் உள்நுழையவும்',
      'signing_in': 'உள்நுழைகிறது...',
      'sign_in': 'உள்நுழை',
      'owner_sign_in': 'உரிமையாளர் உள்நுழைவு',
      'worker_sign_in': 'தொழிலாளர் உள்நுழைவு',
      'customer_sign_in': 'வாடிக்கையாளர் உள்நுழைவு',
      'worker_name': 'தொழிலாளர் பெயர்',
      'password': 'கடவுச்சொல்',
      'owner_dashboard': 'உரிமையாளர் பலகை',
      'orders_dispatch': 'ஆர்டர்கள் & அனுப்புதல்',
      'image_bill_maker': 'பில் மேக்கர்',
      'labor_approvals': 'தொழிலாளர் & ஒப்புதல்',
      'ledgers_rates': 'லெட்ஜர் & விலைகள்',
      'tab_home': 'முகப்பு',
      'tab_orders': 'ஆர்டர்கள்',
      'tab_bills': 'பில்கள்',
      'tab_labor': 'தொழிலாளர்',
      'tab_ledgers': 'லெட்ஜர்',
      'customer_rates': 'வாடிக்கையாளர் விலைகள்',
      'add_labor': 'தொழிலாளர் சேர்',
      'add_customer': 'வாடிக்கையாளர் சேர்',
      'add_product': 'பொருள் சேர்',
      'tab_log_work': 'வேலை பதிவு',
      'tab_history': 'வரலாறு',
      'tab_my_ledger': 'என் லெட்ஜர்',
      'tab_catalog': 'பட்டியல்',
      'tab_my_orders': 'என் ஆர்டர்கள்',
      'internet_required': 'இணைய இணைப்பு தேவை',
      'retry_connection': 'மீண்டும் முயற்சிக்கவும்',
      'update_available': 'புதிய புதுப்பிப்பு உள்ளது',
      'download_install': 'பதிவிறக்கி நிறுவவும்',
    },
    'te': {
      'choose_language': 'మీ భాషను ఎంచుకోండి',
      'choose_language_sub': 'మీకు ఇష్టమైన భాషను ఎంచుకోండి. ఎప్పుడైనా మార్చుకోవచ్చు.',
      'continue': 'కొనసాగించు',
      'language': 'భాష',
      'change_language': 'భాష మార్చు',
      'sign_out': 'లాగ్ అవుట్',
      'sign_in_google': 'Google తో సైన్ ఇన్',
      'signing_in': 'సైన్ ఇన్ అవుతోంది...',
      'sign_in': 'సైన్ ఇన్',
      'owner_sign_in': 'ఓనర్ లాగిన్',
      'worker_sign_in': 'లేబర్ లాగిన్',
      'customer_sign_in': 'కస్టమర్ లాగిన్',
      'worker_name': 'కార్మికుని పేరు',
      'password': 'పాస్‌వర్డ్',
      'owner_dashboard': 'ఓనర్ డ్యాష్‌బోర్డ్',
      'orders_dispatch': 'ఆర్డర్లు & డిస్పాచ్',
      'image_bill_maker': 'బిల్ మేకర్',
      'labor_approvals': 'లేబర్ & ఆమోదాలు',
      'ledgers_rates': 'లెడ్జర్ & ధరలు',
      'tab_home': 'హోమ్',
      'tab_orders': 'ఆర్డర్లు',
      'tab_bills': 'బిల్లులు',
      'tab_labor': 'లేబర్',
      'tab_ledgers': 'లెడ్జర్',
      'customer_rates': 'కస్టమర్ ధరలు',
      'add_labor': 'లేబర్ జోడించు',
      'add_customer': 'కస్టమర్ జోడించు',
      'add_product': 'ప్రొడక్ట్ జోడించు',
      'tab_log_work': 'పని నమోదు',
      'tab_history': 'చరిత్ర',
      'tab_my_ledger': 'నా లెడ్జర్',
      'tab_catalog': 'కేటలాగ్',
      'tab_my_orders': 'నా ఆర్డర్లు',
      'internet_required': 'ఇంటర్నెట్ కనెక్షన్ అవసరం',
      'retry_connection': 'మళ్లీ ప్రయత్నించండి',
      'update_available': 'కొత్త అప్‌డేట్ ఉంది',
      'download_install': 'డౌన్‌లోడ్ & ఇన్‌స్టాల్ చేయండి',
    },
  };
}
