// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Amharic (`am`).
class AppLocalizationsAm extends AppLocalizations {
  AppLocalizationsAm([String locale = 'am']) : super(locale);

  @override
  String get appTitle => 'Maida SACCO';

  @override
  String get slogan => 'አብረን እናድን። አብረን እናድግ።';

  @override
  String get continueLabel => 'ቀጥል';

  @override
  String get getStarted => 'ጀምር';

  @override
  String get skip => 'ዝለል';

  @override
  String get back => 'ተመለስ';

  @override
  String get next => 'ቀጥል';

  @override
  String get done => 'ተከናውኗል';

  @override
  String get languageTitle => 'ቋንቋዎን ይምረጡ';

  @override
  String get languageSubtitle => 'ይህን በኋላ በቅንብሮች ውስጥ መቀየር ይችላሉ።';

  @override
  String get english => 'English';

  @override
  String get amharic => 'አማርኛ';

  @override
  String get oromo => 'Afaan Oromoo';

  @override
  String get onboardingTitle1 => 'ሳኮ የእርስዎ የትብብር ማህበር ነው';

  @override
  String get onboardingBody1 =>
      'አባላት ገንዘብ በመሰብሰብ ያለ ወለድ እርስ በርስ ይደጋገፋሉ፣ ግልጽ መዝገብ እና የጋራ ባለቤትነት አላቸው።';

  @override
  String get onboardingTitle2 => 'ድርሻዎች የጋራ ዋጋ ይገነባሉ';

  @override
  String get onboardingBody2 =>
      'እያንዳንዱ ድርሻ የእርስዎን ድርሻ ይወክላል። የአሁኑ የድርሻ ዋጋ ከተሰበሰበ ገንዘብ እና ሌሎች የተጣራ ሀብቶች ይሰላል።';

  @override
  String get onboardingTitle3 => 'በንድፈ ሀሳብ ያለ ወለድ';

  @override
  String get onboardingBody3 =>
      'ማይዳ ሳኮ አባላትን ያለ ወለድ ያጠናክራል። አብረን እናድን። አብረን እናድግ።';

  @override
  String get register => 'ይመዝገቡ';

  @override
  String get login => 'ግባ';

  @override
  String get welcomeBack => 'እንኳን ደህና መጡ';

  @override
  String get createAccount => 'መለያ ይፍጠሩ';

  @override
  String get alreadyMember => 'አባል ነዎት?';

  @override
  String get noAccount => 'ለማይዳ ሳኮ አዲስ ነዎት?';

  @override
  String get email => 'ኢሜይል';

  @override
  String get phoneNumber => 'ስልክ ቁጥር';

  @override
  String get phoneHint => '+251 9XXXXXXXX ወይም +251 7XXXXXXXX';

  @override
  String get sendOtp => 'ኮድ ላክ';

  @override
  String get phoneRequired => 'ስልክ ቁጥርዎን ያስገቡ።';

  @override
  String get otpTitle => 'የማረጋገጫ ኮድ ያስገቡ';

  @override
  String get enterOtp => 'ባለ 6 አሃዝ ኮድ ያስገቡ';

  @override
  String otpSentTo(String phone) {
    return 'ባለ 6 አሃዝ ኮድ ወደ $phone ተልኳል።';
  }

  @override
  String get verify => 'አረጋግጥ';

  @override
  String resendIn(int seconds) {
    return 'በ$seconds ሰከንድ እንደገና ይላክ';
  }

  @override
  String get resend => 'ኮድ እንደገና ላክ';

  @override
  String attemptsRemaining(int count) {
    return 'የቀሩ ሙከራዎች፡ $count';
  }

  @override
  String get attemptsExceeded => 'ብዙ ሙከራዎች። አዲስ ኮድ ይጠይቁ።';

  @override
  String get invalidOtp => 'ኮዱ ትክክል አይደለም ወይም አልፎበታል። እንደገና ይሞክሩ።';

  @override
  String get otpExpired => 'ይህ ኮድ አልፎበታል። አዲስ ኮድ ይጠይቁ።';

  @override
  String get profileTitle => 'መገለጫዎን ያሟሉ';

  @override
  String get fullName => 'ሙሉ ስም';

  @override
  String get emailOptional => 'ኢሜይል (አማራጭ)';

  @override
  String get town => 'ቀበሌ / ከተማ';

  @override
  String get occupation => 'ሙያ';

  @override
  String get referrerMemberNo => 'የጠሪ አባል ቁጥር (አማራጭ)';

  @override
  String get memberNoLabel => 'የአባል ቁጥር';

  @override
  String get emailLabel => 'ኢሜይል';

  @override
  String get townLabel => 'ከተማ';

  @override
  String get occupationLabel => 'ሙያ';

  @override
  String get requiredField => 'ይህ መስክ ያስፈልጋል።';

  @override
  String get invalidPhone => '+251 9XXXXXXXX ወይም +251 7XXXXXXXX ይጠቀሙ።';

  @override
  String get invalidEmail => 'ትክክለኛ ኢሜይል ያስገቡ።';

  @override
  String get invalidMemberNo => 'ቅርጸት MD-000001 ይጠቀሙ።';

  @override
  String get positiveNumber => 'አዎንታዊ ሙሉ ቁጥር ያስገቡ።';

  @override
  String get invalidAmount => 'ትክክለኛ መጠን ያስገቡ።';

  @override
  String get idPhotoTitle => 'የመታወቂያ ሰነድ';

  @override
  String get chooseCamera => 'ፎቶ አንሳ';

  @override
  String get chooseGallery => 'ከጋለሪ ይምረጡ';

  @override
  String get uploadId => 'የመታወቂያ ፎቶ ይስቀሉ';

  @override
  String get idPhotoRequired => 'የመታወቂያ ሰነድ ፎቶ ይስቀሉ።';

  @override
  String get photoTooLarge => 'የተመረጠው ፎቶ አሁንም ትልቅ ነው። ትንሽ ምስል ይምረጡ።';

  @override
  String get photoCompressionFailed => 'ፎቶውን ማዘጋጀት አልተቻለም። ሌላ ምስል ይሞክሩ።';

  @override
  String get consent => 'መረጃው ትክክል መሆኑን አረጋግጣለሁ እና የሳኮ ውሎችን እቀበላለሁ።';

  @override
  String get consentRequired => 'የስምምነት መግለጫውን ማረጋገጥ አለብዎት።';

  @override
  String get submit => 'አስገባ';

  @override
  String get underReviewTitle => 'በግምገማ ላይ';

  @override
  String get underReviewBody =>
      'ምዝገባዎ ተጠናቅቋል። ቡድናችን የመታወቂያ ሰነድዎን እያየ ነው። ከማረጋገጫ በኋላ የአባል ባህሪያትን መጠቀም ይችላሉ።';

  @override
  String get refreshStatus => 'ሁኔታ አድስ';

  @override
  String get accountRejected => 'ምዝገባዎ ተቀባይነት አላገኘም። እባክዎ የሳኮ ቢሮን ያግኙ።';

  @override
  String get accountSuspended => 'መለያዎ ታግዷል። እባክዎ የሳኮ ቢሮን ያግኙ።';

  @override
  String get statusUnknown => 'የመለያ ሁኔታ አይገኝም።';

  @override
  String get currentShareValue => 'የአሁኑ የድርሻ ዋጋ';

  @override
  String get soldShares => 'የተሸጡ ድርሻዎች';

  @override
  String get remainingShares => 'የቀሩ ድርሻዎች';

  @override
  String get pooledCash => 'የተሰበሰበ ገንዘብ';

  @override
  String get offerPrice => 'የሽያጭ ዋጋ';

  @override
  String asOf(String time) {
    return 'ከ$time ጀምሮ (የአዲስ አበባ ሰዓት)';
  }

  @override
  String get updatedJustNow => 'አሁን ተዘምኗል';

  @override
  String staleBadge(String time) {
    return 'ከ$time የተቀመጠ ዋጋ';
  }

  @override
  String offlineStale(String time) {
    return 'ከመስመር ውጭ፡ ከ$time የተቀመጠ ዋጋ በማሳየት ላይ';
  }

  @override
  String get refresh => 'አድስ';

  @override
  String get shareHistory => 'የድርሻ ዋጋ ታሪክ';

  @override
  String get shareValueHelp =>
      'የአሁኑ ዋጋ የተሰበሰበ ገንዘብ እና የተጣራ ሌሎች ሀብቶች ድምር ለተሸጡ ድርሻዎች ሲካፈል ነው። ድርሻ ካልተሸጠ ከሽያጭ ዋጋ ጋር እኩል ነው።';

  @override
  String get myShares => 'የእኔ ድርሻዎች';

  @override
  String get mySharesCard => 'የእርስዎ ድርሻዎች';

  @override
  String get sharesHeld => 'የተያዙ ድርሻዎች';

  @override
  String get currentValue => 'የአሁኑ ዋጋ';

  @override
  String get noHoldings => 'እስካሁን ምንም ድርሻ አልተመዘገበም።';

  @override
  String get requestBuyShares => 'ድርሻ ለመግዛት ይጠይቁ';

  @override
  String get sharesToBuy => 'የሚገዙት ድርሻ';

  @override
  String get total => 'ጠቅላላ';

  @override
  String remainingAvailable(int count) {
    return '$count ድርሻዎች ይገኛሉ';
  }

  @override
  String get submitRequest => 'ጥያቄ አስገባ';

  @override
  String get myRequests => 'የእኔ ጥያቄዎች';

  @override
  String get noRequests => 'እስካሁን ጥያቄ የለም።';

  @override
  String get transactions => 'ግብይቶች';

  @override
  String get noTransactions => 'እስካሁን ግብይት የለም።';

  @override
  String get loadMore => 'ተጨማሪ ጫን';

  @override
  String get requestSubmitted => 'የግዢ ጥያቄ ተልኳል።';

  @override
  String get purchaseConfirmed => 'ግዢ ተረጋግጧል።';

  @override
  String get requestStatusPending => 'በመጠባበቅ ላይ';

  @override
  String get requestStatusConfirmed => 'ተረጋግጧል';

  @override
  String get requestStatusRejected => 'ተቀባይነት አላገኘም';

  @override
  String get requestStatusCancelled => 'ተሰርዟል';

  @override
  String get requestStatusExpired => 'አልፎበታል';

  @override
  String get settings => 'ቅንብሮች';

  @override
  String get language => 'ቋንቋ';

  @override
  String get profile => 'መገለጫ';

  @override
  String get logout => 'ውጣ';

  @override
  String get logoutConfirm => 'መውጣት?';

  @override
  String get confirmLogoutBody => 'የተቀመጠ መረጃ ከዚህ መሣሪያ ይሰረዛል።';

  @override
  String get cancel => 'ሰርዝ';

  @override
  String get requestDataDeletion => 'የመረጃ ስረዛ ይጠይቁ';

  @override
  String get dataDeletionUnavailable =>
      'የመረጃ ስረዛ ጥያቄዎች በአሁኑ የባክኤንድ ውል አልተካተቱም። እባክዎ የሳኮ ቢሮን ያግኙ።';

  @override
  String get dataDeletionBody =>
      'የመረጃ ስረዛ ጥያቄ ሳኮው በህጋዊ መልኩ ከፈቀደ የግል መረጃዎን እንዲያስወግድ ይጠይቃል።';

  @override
  String get contactSupport => 'ድጋፍ ያግኙ';

  @override
  String get loggedOut => 'ወጥተዋል።';

  @override
  String get deleteCacheDone => 'የተቀመጠ መረጃ ተሰርዟል።';

  @override
  String get staffDashboard => 'የሰራተኞች ዳሽቦርድ';

  @override
  String get dashboard => 'ዳሽቦርድ';

  @override
  String get balanceCheck => 'የባላንስ ምርመራ';

  @override
  String get allChecksPass => 'ሁሉም የባላንስ ምርመራዎች አልፈዋል።';

  @override
  String get failedChecks => 'ያልተሳኩ ምርመራዎች';

  @override
  String get pendingRequests => 'በመጠባበቅ ላይ ያሉ የግዢ ጥያቄዎች';

  @override
  String get confirmPurchase => 'ግዢ አረጋግጥ';

  @override
  String get cashReceived => 'የተቀበለው ገንዘብ';

  @override
  String get paymentReference => 'የክፍያ ማጣቀሻ';

  @override
  String get confirm => 'አረጋግጥ';

  @override
  String get reject => 'አትቀበል';

  @override
  String get reason => 'ምክንያት';

  @override
  String get postCashEntry => 'የገንዘብ መዝገብ አስገባ';

  @override
  String get amount => 'መጠን';

  @override
  String get memo => 'ማስታወሻ';

  @override
  String get category => 'ምድብ';

  @override
  String get direction => 'አቅጣጫ';

  @override
  String get redeemShares => 'ድርሻ ቤዛ';

  @override
  String get memberId => 'የአባል መለያ';

  @override
  String get approvals => 'ማጽደቆች';

  @override
  String get setOfferPrice => 'የሽያጭ ዋጋ ወስን';

  @override
  String get newPrice => 'አዲስ የሽያጭ ዋጋ';

  @override
  String get increaseAuthorizedShares => 'የተፈቀዱ ድርሻዎችን ጨምር';

  @override
  String get additionalShares => 'ተጨማሪ ድርሻዎች';

  @override
  String get memberQueue => 'የአባል ግምገማ ወረፋ';

  @override
  String get verifyMember => 'አባል አረጋግጥ';

  @override
  String get rejectMember => 'አባል አትቀበል';

  @override
  String get note => 'ማስታወሻ';

  @override
  String get auditLog => 'የኦዲት መዝገብ';

  @override
  String get noAuditEntries => 'እስካሁን የኦዲት መዝገብ የለም።';

  @override
  String get readOnlyNotice => 'ለንባብ ብቻ፡ የቁጥጥር ኮሚቴ አባላት ለውጥ ማድረግ አይችሉም።';

  @override
  String get viewPhoto => 'የመታወቂያ ፎቶ ይመልከቱ';

  @override
  String get photoUnavailable => 'የመታወቂያ ፎቶ አይገኝም።';

  @override
  String get signedUrlFailed => 'የመታወቂያ ፎቶ መክፈት አልተቻለም።';

  @override
  String get purchaseRejected => 'የግዢ ጥያቄ ተቀባይነት አላገኘም።';

  @override
  String get memberVerified => 'አባል ተረጋግጧል።';

  @override
  String get memberRejected => 'አባል ተቀባይነት አላገኘም።';

  @override
  String get priceUpdated => 'የሽያጭ ዋጋ ተዘምኗል።';

  @override
  String get authorizedSharesUpdated => 'የተፈቀዱ ድርሻዎች ተዘምነዋል።';

  @override
  String get cashPosted => 'የገንዘብ መዝገብ ገብቷል።';

  @override
  String get sharesRedeemed => 'ድርሻዎች ተቤዝዋል።';

  @override
  String get approvalRecorded => 'ማጽደቅ ተመዝግቧል።';

  @override
  String get requestId => 'የጥያቄ መለያ';

  @override
  String get paymentRef => 'የክፍያ ማጣቀሻ';

  @override
  String get cashReceivedHint => 'በETB የተቀበሉት መጠን';

  @override
  String get offerPriceHint => 'አዲስ ዋጋ በድርሻ';

  @override
  String get sharesHint => 'የድርሻ ብዛት';

  @override
  String get memberIdHint => 'የአባል UUID';

  @override
  String get reasonHint => 'ምክንያቱን ያብራሩ';

  @override
  String get noteHint => 'አማራጭ ማስታወሻ';

  @override
  String get staffOnly => 'ለሰራተኞች ብቻ';

  @override
  String get accessDenied => 'ይህን ክፍል የማግኘት ፈቃድ የለዎትም።';

  @override
  String get roleMember => 'አባል';

  @override
  String get roleSecretary => 'ጸሐፊ';

  @override
  String get roleTreasurer => 'ገንዘብ ያዥ';

  @override
  String get roleBoardChair => 'የቦርድ ሰብሳቢ';

  @override
  String get roleControlCommittee => 'የቁጥጥር ኮሚቴ';

  @override
  String get roleAdmin => 'አስተዳዳሪ';

  @override
  String get shareValueHelpTitle => 'እንዴት ይሰላል?';

  @override
  String get remainingFormula => 'የቀሩ ድርሻዎች = የተፈቀዱ ድርሻዎች - የተሸጡ ድርሻዎች';

  @override
  String get currentValueFormula =>
      'የአሁኑ የድርሻ ዋጋ = (የተሰበሰበ ገንዘብ + የተጣራ ሌሎች ሀብቶች) / የተሸጡ ድርሻዎች';

  @override
  String get confirmTitle => 'ይህን እርምጃ ያረጋግጡ';

  @override
  String get exactNumbers => 'ከማስገባትዎ በፊት ትክክለኛውን ቁጥሮች ያረጋግጡ።';

  @override
  String get cannotWriteOffline => 'ከመስመር ውጭ ነዎት። የመጻፍ እርምጃዎች ተሰናክለዋል።';

  @override
  String get offlineBanner => 'ከመስመር ውጭ ነዎት። የመጻፍ እርምጃዎች ተሰናክለዋል።';

  @override
  String get genericError => 'ችግኝ ተፈጥሯል። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get tryAgain => 'እንደገና ይሞክሩ';

  @override
  String get loading => 'በመጫን ላይ...';

  @override
  String get noData => 'እስካሁን የሚታይ ነገር የለም።';

  @override
  String get loadFailed => 'ይህን ገጽ መጫን አልተቻለም።';

  @override
  String get networkError => 'የኢንተርኔት ግንኙነት የለም። ኔትወርክዎን ያረጋግጡ።';

  @override
  String get timeoutError => 'ጥያቄው በጣም ረጅም ወስዷል። እንደገና ይሞክሩ።';

  @override
  String get unauthorizedError => 'ክፍለ ጊዜዎ አልፎበታል። እባክዎ እንደገና ይግቡ።';

  @override
  String get invalidCredentialsError => 'የተሳሳተ ኢሜይል ወይም የይለፍ ቃል።';

  @override
  String get emailNotConfirmedError => 'ከመግባትዎ በፊት እባክዎ ኢሜይልዎን ያረጋግጡ።';

  @override
  String get captchaError => 'የካፕቻ ማረጋገጫ አልተሳካም። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get forbiddenError => 'ይህን እርምጃ ለማከናወን ፈቃድ የለዎትም።';

  @override
  String get validationError => 'ያስገቡትን መረጃ ያረጋግጡ።';

  @override
  String get rateLimitedError => 'ብዙ ሙከራዎች። ጥቂት ጠብቀው ይሞክሩ።';

  @override
  String get conflictError => 'ይህ እርምጃ ከቅርብ ለውጥ ጋር ይጋጫል። አድስተው ይሞክሩ።';

  @override
  String get insufficientSharesError => 'ለዚህ ጥያቄ በቂ ድርሻ የለም።';

  @override
  String get insufficientCashError => 'ለዚህ እርምጃ በቂ ገንዘብ የለም።';

  @override
  String get approvalRequiredError => 'ይህ እርምጃ ከመተገበሩ በፊት ማጽደቅ ይፈልጋል።';

  @override
  String get notVerifiedError => 'ይህን እርምጃ ከመፈጸምዎ በፊት መለያዎ መረጋገጥ አለበት።';

  @override
  String get serverError => 'የአገልጋይ ስህተት ተፈጥሯል። በኋላ ይሞክሩ።';

  @override
  String get unknownError => 'ችግኝ ተፈጥሯል። እንደገና ይሞክሩ።';

  @override
  String get otpRateLimited => 'ብዙ የኮድ ጥያቄዎች። ከመሞከርዎ በፊት ይጠብቁ።';

  @override
  String stepOf(int current, int total) {
    return 'ደረጃ $current ከ$total';
  }

  @override
  String appVersion(String version) {
    return 'ስሪት $version';
  }

  @override
  String memberSince(String date) {
    return 'አባል ከ$date';
  }

  @override
  String get shareValueUpdated => 'የድርሻ ዋጋ ተዘምኗል።';

  @override
  String get requestFailed => 'ጥያቄውን ማጠናቀቅ አልተቻለም።';

  @override
  String get photoSelected => 'የመታወቂያ ፎቶ ተመርጧል።';

  @override
  String purchaseRequestedBy(int shares, String amount) {
    return '$shares ድርሻ በETB $amount ተጠይቋል';
  }

  @override
  String get approvalPending => 'ማጽደቅ በመጠባበቅ ላይ';

  @override
  String get approvedStatus => 'ጸድቋል';

  @override
  String get rejectedStatus => 'ተቀባይነት አላገኘም';

  @override
  String get statusLabel => 'ሁኔታ';

  @override
  String get dateLabel => 'ቀን';

  @override
  String get sharesLabel => 'ድርሻዎች';

  @override
  String get amountLabel => 'መጠን';

  @override
  String get cashDirectionIn => 'ገንዘብ ገቢ';

  @override
  String get cashDirectionOut => 'ገንዘብ ወጪ';

  @override
  String get categorySharePurchase => 'የድርሻ ግዢ';

  @override
  String get categoryShareRedemption => 'የድርሻ ቤዛ';

  @override
  String get categoryDeposit => 'ተቀማጭ';

  @override
  String get categoryWithdrawal => 'ወጪ';

  @override
  String get categoryExpense => 'ወጪ';

  @override
  String get categoryIncome => 'ገቢ';

  @override
  String get categoryAdjustment => 'ማስተካከያ';

  @override
  String get memberNumberOptional => 'ለምሳሌ MD-000001';

  @override
  String get phoneExample => '+251 912 345 678';

  @override
  String shareCount(int count) {
    return '$count ድርሻዎች';
  }

  @override
  String etbAmount(String amount) {
    return 'ETB $amount';
  }

  @override
  String percentValue(String value) {
    return '$value%';
  }

  @override
  String get addOffering => 'አቅርቦት ጨምር';

  @override
  String get addStaff => 'ሰራተኛ ጨምር';

  @override
  String get adminModules => 'አስተዳደር';

  @override
  String get allCaughtUp => 'ሁሉንም አይተዋለህ';

  @override
  String get allStatuses => 'ሁሉም ሁኔታዎች';

  @override
  String get allocateToPool => 'ወደ ገንዘብ ገንዳ ይመድቡ';

  @override
  String get allocated => 'ተመድቧል';

  @override
  String allowedRange(String min, String max) {
    return 'የተፈቀደው ክልል፡ $min% - $max%';
  }

  @override
  String get announcementManagement => 'ማስታወቂያዎች';

  @override
  String get announcementManagementSubtitle => 'የአባል ማስታወቂያዎችን ያዘጋጁ እና ያትሙ';

  @override
  String get announcementSaved => 'ማስታወቂያው ተስቷል';

  @override
  String get announcementsSubtitle => 'ከሳኮዎ የሚመጡ ዜናዎች';

  @override
  String get announcementsTitle => 'ማስታወቂያዎች';

  @override
  String get approvalsDecided => 'ይሁንታዎች ተወስነዋል';

  @override
  String get approve => 'ይሁን ይበሉ';

  @override
  String get approvePolicy => 'ፖሊሲውን ይሁን ይበሉ';

  @override
  String get archiveAnnouncement => 'ወደ ማህደር ያስገቡ';

  @override
  String get archiveCourse => 'ስልጠናውን ወደ ማህደር ያስገቡ';

  @override
  String get assignDuty => 'ግዴታ ይመድቡ';

  @override
  String get audience => 'ታላሚ';

  @override
  String get audienceAll => 'ሁሉም';

  @override
  String get audienceMembers => 'አባላት';

  @override
  String get audienceStaff => 'ሰራተኞች';

  @override
  String get auditActions => 'የምርመራ ተግባራት';

  @override
  String get backToSignIn => 'ወደ ግባ ተመለስ';

  @override
  String get bodyLabel => 'መልዕክት';

  @override
  String get capacity => 'አቅም';

  @override
  String get certificateIssued => 'የምስክር ወረቀት ተሰጥቷል';

  @override
  String get changePassword => 'የይለፍ ቃል ቀይር';

  @override
  String get completeCourse => 'ስልጠናው ተጠናቀቀ';

  @override
  String get confirmPassword => 'የይለፍ ቃል አረጋግጥ';

  @override
  String get courseApplied => 'ለስልጠና አመልክቷል';

  @override
  String get courseApply => 'አመልክት';

  @override
  String get courseCatalog => 'የስልጠናዎች ዝርዝር';

  @override
  String get courseCategoryCooperative => 'ትብብር';

  @override
  String get courseCategoryEntrepreneurship => 'ስራ ፈጣሪነት';

  @override
  String get courseCategoryFinancial => 'የገንዘብ ግንዛቤ';

  @override
  String get courseCategoryGeneral => 'አጠቃላይ';

  @override
  String courseCertificate(String code) {
    return 'የምስክር ወረቀት $code';
  }

  @override
  String get courseCode => 'የስልጠና ኮድ';

  @override
  String get courseDescription => 'መግለጫ';

  @override
  String get courseFull => 'ስልጠናው ሞልቷል';

  @override
  String get courseManagement => 'ስልጠናዎች';

  @override
  String get courseManagementSubtitle => 'ስልጠናዎችን፣ አቅርቦቶችን እና ምዝገባዎችን ያስተዳድሩ';

  @override
  String get courseSaved => 'ስልጠናው ተስቷል';

  @override
  String courseSeats(int taken, int capacity) {
    return '$taken/$capacity መቀመጫ';
  }

  @override
  String get courseStatusApplied => 'አመልክቷል';

  @override
  String get courseStatusApproved => 'ተቀባይነት አግኝቷል';

  @override
  String get courseStatusCompleted => 'ተጠናቀቀ';

  @override
  String get courseStatusRejected => 'ተቀባይነት አላገኘም';

  @override
  String get courseStatusWithdrawn => 'ተሰርዟል';

  @override
  String get courseSummary => 'ማጠቃለያ';

  @override
  String get courseTitle => 'የስልጠና ርዕስ';

  @override
  String get courseTitleAm => 'ርዕስ (አማርኛ)';

  @override
  String get courseTitleOm => 'ርዕስ (ኦሮምኛ)';

  @override
  String get courseWithdraw => 'ማመልከቻውን ሰርዝ';

  @override
  String get courseWithdrawn => 'ማመልከቻው ተሰርዟል';

  @override
  String get coursesSubtitle => 'ከትብብርዎ ጋር ይማሩ እና ያድጉ';

  @override
  String get coursesTitle => 'ስልጠናዎች';

  @override
  String get create => 'ፍጠር';

  @override
  String get currentDuties => 'አሁን ያሉ ግዴታዎች';

  @override
  String get currentPassword => 'አሁን ያለው የይለፍ ቃል';

  @override
  String get deactivate => 'አቦዝን';

  @override
  String get deactivateStaff => 'ሰራተኛውን አቦዝን';

  @override
  String get deactivateStaffBody => 'ይህ ሁሉንም የሰራተኛ ሚናዎች ያስወግዳል። ቀጥል?';

  @override
  String get edit => 'አርም';

  @override
  String get editProfile => 'መገለጫውን አርም';

  @override
  String get endDate => 'የመጨረሻ ቀን';

  @override
  String get enrollments => 'ምዝገባዎች';

  @override
  String get enrollmentsDecided => 'ምዝገባዎች ተወስነዋል';

  @override
  String get forgotPassword => 'የይለፍ ቃል ረስተዋል?';

  @override
  String get fromPool => 'ከገንዘብ ገንዳ';

  @override
  String get kycAddDocument => 'ሰነድ ጨምር';

  @override
  String get kycApproved => 'ማንነት ተረጋግጧል';

  @override
  String get kycApprovedLabel => 'ተቀባይነት አግኝቷል';

  @override
  String get kycChooseType => 'የሰነድ አይነት ምረጥ';

  @override
  String get kycDrivingLicense => 'የመንጃ ፍቃድ';

  @override
  String get kycIdentityApproved => 'ማንነትዎ ተረጋግጧል';

  @override
  String get kycIdentityRequired => 'የአባል አገልግሎት ለመጠቀም ማንነትዎን ያረጋግጡ';

  @override
  String get kycKebeleId => 'የቀበሌ መታወቂያ';

  @override
  String get kycNoDocuments => 'ምንም ሰነድ አልቀረበም';

  @override
  String get kycOther => 'ሌላ';

  @override
  String get kycPassport => 'ፓስፖርት';

  @override
  String get kycPending => 'በግምገማ ላይ';

  @override
  String get kycPendingUpload => 'ለመቀጠል ሰነድ ይስቀሉ';

  @override
  String get kycProofOfAddress => 'የአድራሻ ማረጋገጫ';

  @override
  String get kycQueueEmpty => 'ለመገምገም ሰነድ የለም';

  @override
  String get kycRejected => 'ማንነት ማረጋገጫ ተቀባይነት አላገኘም';

  @override
  String get kycResubmit => 'እንደገና አስገባ';

  @override
  String get kycReviewed => 'ማንነት ገምግሟል';

  @override
  String get kycReviews => 'የማንነት ግምገማዎች';

  @override
  String get kycReviewsSubtitle => 'የአባላትን የመታወቂያ ሰነዶች ገምግሙ';

  @override
  String get kycSavedOffline => 'ከመስመር ውጭ ተስቷል። እንደገና ሲገናኝ ይመሳሰላል።';

  @override
  String get kycSelfie => 'ራስ ፎቶ';

  @override
  String get kycSubtitle => 'ማንነትዎን ለማረጋገጥ አንድ ሰነድ ይስቀሉ';

  @override
  String get kycSuperseded => 'ተተክቷል';

  @override
  String get kycTitle => 'የማንነት ማረጋገጫ';

  @override
  String get kycTurnaround => 'ግምገማዎች በተለይ ከሁለት የስራ ቀናት ውስጥ ይጠናቀቃሉ';

  @override
  String get kycUploaded => 'ሰነድ ተስቀልዋል';

  @override
  String get lastActive => 'ለመጨረሻ ጊዜ ንቁ የነበረ';

  @override
  String get liquidityPools => 'የፈሳሽነት ገንዳዎች';

  @override
  String get liquidityPoolsSubtitle => 'የተሰበሰበ ገንዘብ ይመድቡ እና የመጠባበቂያ ገደቦችን ያዘጋጁ';

  @override
  String get loginWithOtpSubtitle => 'በስልክዎ ወደሚላክ ባለ አንድ ጊዜ ኮድ ይግቡ';

  @override
  String get markAllRead => 'ሁሉንም አንብቤያለሁ ምልክት አድርግ';

  @override
  String get memberServices => 'የአባል አገልግሎቶች';

  @override
  String get membersReviewed => 'አባላት ገምግሟል';

  @override
  String get minReserve => 'ዝቅተኛ መጠባበቂያ';

  @override
  String get minReservePct => 'ዝቅተኛ መጠባበቂያ (%)';

  @override
  String get more => 'ተጨማሪ';

  @override
  String get myCourses => 'የእኔ ስልጠናዎች';

  @override
  String get newAnnouncement => 'አዲስ ማስታወቂያ';

  @override
  String get newCourse => 'አዲስ ስልጠና';

  @override
  String get newPassword => 'አዲስ የይለፍ ቃል';

  @override
  String get noAnnouncements => 'ማስታወቂያ የለም';

  @override
  String get noCourseOfferings => 'የስልጠና አቅርቦት የለም';

  @override
  String get noCourses => 'ስልጠና የለም';

  @override
  String get noDuties => 'ንቁ ግዴታ የለም';

  @override
  String get noEnrollments => 'ምዝገባ የለም';

  @override
  String get noNotifications => 'ማሳወቂያ የለም';

  @override
  String get noPolicies => 'የገንዳ ፖሊሲ የለም';

  @override
  String get noStaff => 'ሰራተኛ የለም';

  @override
  String get notificationsSubtitle => 'ከሳኮዎ ጋር እንደተገናኙ ይቆዩ';

  @override
  String get notificationsTitle => 'ማሳወቂያዎች';

  @override
  String get offeringSaved => 'አቅርቦቱ ተስቷል';

  @override
  String get offeringTitle => 'የአቅርቦት ርዕስ';

  @override
  String get otpLoginTitle => 'በኮድ ይግቡ';

  @override
  String get overview => 'አጠቃላይ እይታ';

  @override
  String get password => 'የይለፍ ቃል';

  @override
  String get passwordChanged => 'የይለፍ ቃል ተቀይሯል';

  @override
  String get passwordMinHint => 'ቢያንስ 8 ፊደላት';

  @override
  String get passwordMismatch => 'የይለፍ ቃላት አይዛመዱም';

  @override
  String get passwordResetSuccess => 'የይለፍ ቃል ተስተካክሏል። በአዲሱ ይግቡ።';

  @override
  String get passwordsDoNotMatch => 'የይለፍ ቃላት አይዛመዱም';

  @override
  String get pinned => 'ተሰክቷል';

  @override
  String get policies => 'ፖሊሲዎች';

  @override
  String get policyDecided => 'የፖሊሲ ውሳኔ ተዘግቧል';

  @override
  String get policyProposed => 'ፖሊሲ ቀርቧል';

  @override
  String get policyVersion => 'የፖሊሲ ስሪት';

  @override
  String get pool => 'ገንዳ';

  @override
  String get poolAllocated => 'ገንዳ ተመድቧል';

  @override
  String get poolBalances => 'የገንዳ ቀሪ ሂሳቦች';

  @override
  String get poolTransferred => 'ገንዘብ በገንዳዎች መካከል ተዛውሯል';

  @override
  String get profileUpdated => 'መገለጫው ተዘምኗል';

  @override
  String get proposePolicy => 'ፖሊሲ አቅርብ';

  @override
  String get publishAnnouncement => 'ማስታወቂያ አትም';

  @override
  String get publishCourse => 'ስልጠና አትም';

  @override
  String get rejectDocument => 'ሰነድ ውድቅ አድርግ';

  @override
  String get rejectPolicy => 'ፖሊሲ ውድቅ አድርግ';

  @override
  String get reserveBreached => 'ዝቅተኛው መጠባበቂያ ተጣስቷል';

  @override
  String get reserveHealthy => 'መጠባበቂያው ጤናማ ነው';

  @override
  String get resetPassword => 'የይለፍ ቃል ዳግም አስጀምር';

  @override
  String get resetPasswordTitle => 'አዲስ የይለፍ ቃል ምረጥ';

  @override
  String get retry => 'እንደገና ሞክር';

  @override
  String get role => 'ሚና';

  @override
  String get save => 'አስቀምጥ';

  @override
  String get sendResetOtp => 'የማስተካከያ ኮድ ላክ';

  @override
  String get shareOperations => 'የድርሻ ስራዎች';

  @override
  String get shareOperationsSubtitle => 'ጥያቄዎችን ገምግመው የድርሻ መዝገብ ያስገቡ';

  @override
  String get shareRequestsDecided => 'የድርሻ ጥያቄዎች ተወስነዋል';

  @override
  String get signIn => 'ግባ';

  @override
  String get signOutEverywhere => 'በሁሉም መሳሪያዎች ውጣ';

  @override
  String get signOutEverywhereBody => 'ይህ በሁሉም መሳሪያዎች ላይ ያሉ ክፍለ ጊዜዎችን ያበቃል።';

  @override
  String get staffCreated => 'የሰራተኛ መለያ ተፈጠረ';

  @override
  String get staffDeactivated => 'ሰራተኛው ተቦዝኗል';

  @override
  String get staffManagement => 'ሰራተኞች';

  @override
  String get staffManagementSubtitle => 'የሰራተኛ መለያዎችን ፍጠሩ እና ግዴታዎችን ይመድቡ';

  @override
  String get staffPerformance => 'አፈጻጸም';

  @override
  String get staffPerformanceSubtitle => 'በግምገማዎች፣ ይሁንታዎች እና ምዝገባዎች ያለው እንቅስቃሴ';

  @override
  String get startDate => 'የጀመረበት ቀን';

  @override
  String get statusActive => 'ንቁ';

  @override
  String get statusArchived => 'በማህደር ውስጥ';

  @override
  String get statusDraft => 'ረቂቅ';

  @override
  String get statusPendingApproval => 'ይሁንታ በመጠበቅ ላይ';

  @override
  String get statusPublished => 'የታተመ';

  @override
  String get statusSuperseded => 'ተተክቷል';

  @override
  String get titleLabel => 'ርዕስ';

  @override
  String get toPool => 'ወደ ገንዳ';

  @override
  String get transferBetweenPools => 'በገንዳዎች መካከል ያዛውሩ';

  @override
  String get unallocated => 'ልክ ያልተመደበ';

  @override
  String unreadNotifications(int count) {
    return '$count ያልተነበቡ ማሳወቂያዎች';
  }

  @override
  String get useOtpInstead => 'በባለ አንድ ጊዜ ኮድ ይግቡ';

  @override
  String get viewDocument => 'ሰነዱን ይመልከቱ';

  @override
  String get kycNationalId => 'ብሔራዊ መታወቂያ';

  @override
  String get disburse => 'ክፍያ ጠይቅ';

  @override
  String get disbursementRequested => 'የክፍያ ጥያቄው ለማጽደቅ ቀርቧል';

  @override
  String get treasurerTools => 'Treasurer tools';

  @override
  String get boardChairTools => 'Board chair tools';

  @override
  String get secretaryTools => 'Secretary tools';

  @override
  String get controlCommitteeTools => 'Control committee tools';

  @override
  String get expected => 'Expected';

  @override
  String get actual => 'Actual';

  @override
  String get annualResults => 'ዓመታዊ ውጤቶች';

  @override
  String get annualResultsSubtitle => 'የተመረመሩ ውጤቶችን ይመዝግቡ እና የድርሻ ግምቱን ያጽድቁ';

  @override
  String get recordAnnualResults => 'የተመረመሩ ውጤቶችን ይመዝግቡ';

  @override
  String get annualResultsEmpty => 'እስካሁን ዓመታዊ ውጤቶች የሉም';

  @override
  String get annualResultsEmptyBody =>
      'የጸደቁ የተመረመሩ ውጤቶች እዚህ ይታያሉ እና የአባላትን የድርሻ ዋጋ ያዘምናሉ።';

  @override
  String get fiscalYear => 'የበጀት ዓመት';

  @override
  String get fiscalYearEnd => 'የዓመት መጨረሻ';

  @override
  String get auditedNetProfit => 'የተመረመረ የተጣራ ትርፍ';

  @override
  String get totalAssets => 'ጠቅላላ ሀብቶች';

  @override
  String get totalLiabilities => 'ጠቅላላ እዳዎች';

  @override
  String get memberSavings => 'የአባላት ቁጠባ (እዳ)';

  @override
  String get totalSharesAtYearEnd => 'በዓመቱ መጨረሻ ጠቅላላ ድርሻዎች';

  @override
  String get soldSharesAtYearEnd => 'በዓመቱ መጨረሻ የተሸጡ ድርሻዎች';

  @override
  String get auditReportRef => 'የኦዲት ሪፖርት ማጣቀሻ';

  @override
  String get auditReportRefHint => 'ለምሳሌ AUD-2025-01';

  @override
  String get submitAnnualResults => 'ለማጽደቅ ያስገቡ';

  @override
  String get annualResultsSubmitted => 'ዓመታዊ ውጤቶች ለማጽደቅ ተልከዋል።';

  @override
  String get annualResultsApproved =>
      'ዓመታዊ ውጤቶች ጸድቀዋል። VPS አዎንታዊ ሲሆን የድርሻ ዋጋ ይዘምናል።';

  @override
  String get approveAnnualResults => 'ዓመታዊ ውጤቶችን ያጽድቁ';

  @override
  String get approveAnnualResultsConfirm => 'እነዚህን ዓመታዊ ውጤቶች ያጽድቁ?';

  @override
  String approveAnnualResultsBody(int year) {
    return 'የበጀት ዓመት $year። VPS አዎንታዊ ከሆነ የአሁኑ የድርሻ ዋጋ በራስ-ሰር ይዘምናል። የሽያጭ ዋጋ አይቀየርም።';
  }

  @override
  String get annualResultStatusDraft => 'ረቂቅ';

  @override
  String get annualResultStatusPending => 'ማጽደቅ በመጠበቅ ላይ';

  @override
  String get annualResultStatusApproved => 'ጸድቋል';

  @override
  String get annualResultStatusRejected => 'ተቀባይነት አላገኘም';

  @override
  String annualResultApprovedOn(String date) {
    return 'የጸደቀው $date';
  }

  @override
  String get annualResultAwaitingApproval => 'ሁለተኛ ማጽደቅ በመጠበቅ ላይ';

  @override
  String get cannotApproveOwnResult =>
      'ሌላ የቦርድ ወይም የቁጥጥር ኮሚቴ አባል ይህን ውጤት ማጽደቅ አለበት።';

  @override
  String get auditedShareValue => 'የተመረመረ የድርሻ ዋጋ';

  @override
  String get auditedVps => 'VPS (የተጣራ ሀብት በድርሻ)';

  @override
  String get auditedEps => 'EPS (ትርፍ በድርሻ)';

  @override
  String get auditedNetAssets => 'የተጣራ ሀብት';

  @override
  String auditedAsOf(String date) {
    return 'የተመረመረ፣ እስከ $date';
  }

  @override
  String get valuationNotPublished => 'የተመረመረ ግምት እስካሁን አልታተመም';

  @override
  String get valuationNotPublishedBody => 'ቦርዱ ለድርሻ ዋጋ ካርዱ ዓመታዊ ውጤቶችን አልጸደቀም።';

  @override
  String get valuationOffline => 'ከመስመር ውጭ፡ የተመረመሩ እሴቶች ጊዜያቸው ያለፈ ሊሆን ይችላል።';

  @override
  String get shareBasis => 'የድርሻ መሠረት';

  @override
  String get shareBasisAuthorized => 'የተፈቀዱ ድርሻዎች';

  @override
  String get shareBasisSold => 'የተሸጡ ድርሻዎች';

  @override
  String get invalidInteger => 'ሙሉ ቁጥር ያስገቡ።';

  @override
  String get invalidNumber => 'ትክክለኛ ቁጥር ያስገቡ።';

  @override
  String get mustBeNonNegative => 'ዜሮ ወይም ከዚያ በላይ መሆን አለበት።';

  @override
  String get savingsExceedLiabilities => 'የአባላት ቁጠባ ከጠቅላላ እዳዎች ሊበልጥ አይችልም።';

  @override
  String get fiscalYearEndNote => 'የዓመት መጨረሻ ስያሜው ከቢሮ ቅንብር ይመጣል (አሁን Sene 30)።';

  @override
  String get adminSettings => 'የአስተዳዳሪ ቅንብሮች';

  @override
  String get adminSettingsSubtitle => 'የማጽደቅ ገደብ እና የሚፈለጉ የKYC ዓይነቶችን ያስተዳድሩ';

  @override
  String get auditLogSubtitle => 'የማይለወጠውን የድርጊት መዝገብ ይገምግሙ';

  @override
  String get adminSettingApprovalThreshold => 'የጥሬ ገንዘብ ማጽደቅ ገደብ (ብር)';

  @override
  String get adminSettingIdRetention => 'የተቀባይነት ያላገኘ መታወቂያ ማቆያ (ቀናት)';

  @override
  String get adminSettingKycTypes => 'የሚፈለጉ የKYC መታወቂያ ዓይነቶች';

  @override
  String get adminSettingSaved => 'ቅንብሩ ተቀምጧል።';

  @override
  String get adminSettingInvalid => 'ትክክለኛ የቅንብር እሴት ያስገቡ።';

  @override
  String get adminSettingAtLeastOneKyc => 'ቢያንስ አንድ የመታወቂያ ዓይነት ይምረጡ።';

  @override
  String get adminSettingRetentionRange => 'ከ1 እስከ 3650 ቀናት ያስገቡ።';

  @override
  String get needsChangesTitle => 'ሰነዶችዎን ያስተካክሉ';

  @override
  String get needsChangesBody =>
      'ምዝገባዎ ማስተካከያ ይፈልጋል። እባክዎ የሰራተኞችን አስተያየት ይመልከቱ እና የተጠየቁትን ሰነዶች እንደገና ያስገቡ።';

  @override
  String get fixDocumentsAction => 'ይመልከቱ እና እንደገና ያስገቡ';

  @override
  String get statusNeedsChanges => 'ማስተካከያ ያስፈልጋል';
}
