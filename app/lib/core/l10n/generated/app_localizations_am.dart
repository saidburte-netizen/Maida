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
  String get phoneNumber => 'ስልክ ቁጥር';

  @override
  String get phoneHint => '+251 9XXXXXXXX ወይም +251 7XXXXXXXX';

  @override
  String get captchaPrompt => 'እኔ ሮቦት አይደለሁም';

  @override
  String get captchaSubtitle => 'የደህንነት ማረጋገጫ';

  @override
  String get continueWithGoogle => 'በGoogle ቀጥል';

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
  String get registrationStepPersonal => 'የግል መረጃ';

  @override
  String get registrationStepAddress => 'አድራሻና ሥራ';

  @override
  String get registrationStepIdentity => 'የመታወቂያ ሰነዶች';

  @override
  String get registrationStepReview => 'መረጃዎን ይከልሱ';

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
  String get dateOfBirth => 'የትውልድ ቀን';

  @override
  String get dateOfBirthRequired => 'የትውልድ ቀንዎን ያስገቡ።';

  @override
  String get gender => 'ጾታ';

  @override
  String get genderFemale => 'ሴት';

  @override
  String get genderMale => 'ወንድ';

  @override
  String get genderOther => 'ሌላ';

  @override
  String get genderPreferNotToSay => 'መናገር አልመርጥም';

  @override
  String get region => 'ክልል';

  @override
  String get zone => 'ዞን';

  @override
  String get woreda => 'ወረዳ';

  @override
  String get kebeleOptional => 'ቀበሌ (አማራጭ)';

  @override
  String get idType => 'የመታወቂያ አይነት';

  @override
  String get idTypeFayida => 'ፋይዳ / ብሔራዊ መታወቂያ';

  @override
  String get idTypeKebele => 'የቀበሌ መታወቂያ';

  @override
  String get idTypePassport => 'ፓስፖርት';

  @override
  String get idTypeDriversLicense => 'የመንጃ ፈቃድ';

  @override
  String get idNumber => 'የመታወቂያ ቁጥር';

  @override
  String get idFront => 'የመታወቂያ ፊት';

  @override
  String get idBack => 'የመታወቂያ ጀርባ';

  @override
  String get idPhotosRequired => 'የመታወቂያዎን ፊትና ጀርባ ፎቶዎች ያክሉ።';

  @override
  String get livenessUnavailableTitle => 'የቀጥታ ማንነት ማረጋገጫ አይገኝም';

  @override
  String get livenessUnavailableBody =>
      'የቀጥታ ሴልፊ ማረጋገጫ እስኪኖር ድረስ ምዝገባ መላክ አይቻልም። ረቂቅዎንና የመታወቂያ ፎቶዎችን በደህና ማስቀመጥ ይችላሉ።';

  @override
  String get saveKycDraft => 'የምዝገባ ረቂቅ አስቀምጥ';

  @override
  String get kycDraftSaved => 'የምዝገባ ረቂቅና የመታወቂያ ፎቶዎች በደህና ተቀምጠዋል።';

  @override
  String get kycStatusUnavailable => 'የKYC ማመልከቻ ሁኔታ እስካሁን አልተገኘም።';

  @override
  String get kycDocumentUploaded => 'ከዚህ በፊት በደህና ተልኳል';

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
  String staleBadge(Object time) {
    return 'ከ$time የተቀመጠ ዋጋ';
  }

  @override
  String offlineStale(Object time) {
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
  String get editProfile => 'መገለጫ አርትዕ';

  @override
  String get saveProfile => 'መገለጫ አስቀምጥ';

  @override
  String get profileSaved => 'መገለጫው ተዘምኗል።';

  @override
  String get changePassword => 'የይለፍ ቃል ቀይር';

  @override
  String get newPassword => 'አዲስ የይለፍ ቃል';

  @override
  String get confirmPassword => 'አዲሱን የይለፍ ቃል አረጋግጥ';

  @override
  String get passwordChanged => 'የይለፍ ቃሉ ተቀይሯል።';

  @override
  String get passwordMismatch => 'የይለፍ ቃሎቹ አይዛመዱም።';

  @override
  String get passwordTooShort => 'የይለፍ ቃሉ ቢያንስ 8 ቁምፊዎች መሆን አለበት።';

  @override
  String get logout => 'ውጣ';

  @override
  String get logoutConfirm => 'መውጣት?';

  @override
  String get confirmLogoutBody => 'የተቀመጠ መረጃ ከዚህ መሣሪያ ይሰረዛል።';

  @override
  String get cancel => 'ሰርዝ';

  @override
  String get requestDataDeletion => 'መለያዬን ሰርዝ';

  @override
  String get dataDeletionUnavailable =>
      'የመረጃ ስረዛ ጥያቄዎች በአሁኑ የባክኤንድ ውል አልተካተቱም። እባክዎ የሳኮ ቢሮን ያግኙ።';

  @override
  String get dataDeletionBody =>
      'የመረጃ ስረዛ ጥያቄ ሳኮው በህጋዊ መልኩ ከፈቀደ የግል መረጃዎን እንዲያስወግድ ይጠይቃል።';

  @override
  String get dataDeletionRetained =>
      'በሚፈቀድበት ጊዜ የመገለጫ መረጃዎና የመታወቂያ ፎቶዎ ይወገዳሉ። ለሂሳብ ወይም ለሕጋዊ ግዴታ የሚያስፈልጉ የገንዘብና የኦዲት መዝገቦች ሊጠበቁ ይችላሉ።';

  @override
  String get accountDeletionConfirm => 'የመለያ ስረዛ ጥያቄ ይላኩ?';

  @override
  String get accountDeletionSubmitted => 'የመለያ ስረዛ ጥያቄዎ ተልኳል።';

  @override
  String get accountDeletionStatus => 'የመለያ ስረዛ ሁኔታ';

  @override
  String get accountDeletionNoRequests => 'የመለያ ስረዛ ጥያቄ የለዎትም።';

  @override
  String get deletionStatusPending => 'ግምገማ በመጠባበቅ ላይ';

  @override
  String get deletionStatusProcessing => 'በሂደት ላይ';

  @override
  String get deletionStatusCompleted => 'ተጠናቋል';

  @override
  String get deletionStatusRejected => 'ውድቅ ተደርጓል';

  @override
  String get accountDeletionQueue => 'የመለያ ስረዛ ጥያቄዎች';

  @override
  String get processDeletionRequest => 'ማስኬድ ይጀምሩ';

  @override
  String get completeDeletionRequest => 'ተጠናቋል ብለው ምልክት ያድርጉ';

  @override
  String get accountDeletionStaffInfo =>
      'የሚፈለጉ የግል መረጃዎች ከተወገዱ በኋላ ብቻ ተጠናቋል ብለው ምልክት ያድርጉ። ለሂሳብ የሚያስፈልጉ የገንዘብና የኦዲት መዝገቦችን ይጠብቁ።';

  @override
  String get confirmDeletionReview => 'ይህን የመለያ ስረዛ ጥያቄ ግምገማ ያረጋግጡ።';

  @override
  String get deletionUpdated => 'የመለያ ስረዛ ጥያቄው ተዘምኗል።';

  @override
  String get privacyPolicy => 'የግላዊነት ፖሊሲ';

  @override
  String get accountDeletionPage => 'የመለያ ስረዛ መረጃ';

  @override
  String get policyLinkUnavailable => 'የፖሊሲ አገናኙ አልተዋቀረም።';

  @override
  String get supportNotConfigured => 'የድጋፍ አድራሻ አልተዋቀረም።';

  @override
  String get linkOpenFailed => 'ይህን አገናኝ መክፈት አልተቻለም።';

  @override
  String get aboutApp => 'ስለ ማይዳ ሳኮ';

  @override
  String get appInfoUnavailable => 'የመተግበሪያው ስሪት አይገኝም።';

  @override
  String get contactSupport => 'ድጋፍ ያግኙ';

  @override
  String get loggedOut => 'ወጥተዋል።';

  @override
  String get deleteCacheDone => 'የተቀመጠ መረጃ ተሰርዟል።';

  @override
  String get staffDashboard => 'ሰራተኞች';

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
  String get kycReviewQueueTitle => 'የKYC ግምገማ ዝርዝር';

  @override
  String get kycQueueEmpty => 'ለግምገማ የሚጠብቅ የKYC ማመልከቻ የለም።';

  @override
  String get kycReviewTitle => 'ምዝገባን ይገምግሙ';

  @override
  String kycAgeHours(Object hours) {
    return '$hours ሰዓታት እየጠበቀ ነው';
  }

  @override
  String get kycSubmitted => 'ተልኳል';

  @override
  String get kycInReview => 'በግምገማ ላይ';

  @override
  String get kycNeedsChanges => 'ለውጦች ተጠይቀዋል';

  @override
  String get kycApproveDocument => 'ሰነዱን አጽድቅ';

  @override
  String get kycRejectDocument => 'ሰነዱን ውድቅ አድርግ';

  @override
  String get kycApproveRegistration => 'ምዝገባን አጽድቅ';

  @override
  String get kycRejectRegistration => 'ምዝገባን ውድቅ አድርግ';

  @override
  String get pendingStatus => 'በመጠባበቅ ላይ';

  @override
  String get livenessSelfie => 'የቀጥታ ሴልፊ';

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
  String get invalidCredentialsError => 'የተጠቃሚ ስም ወይም የይለፍ ቃል ትክክል አይደለም።';

  @override
  String get emailNotConfirmedError => 'ከመግባትዎ በፊት ኢሜይልዎን ያረጋግጡ።';

  @override
  String get captchaError => 'የደህንነት ማረጋገጫውን ያጠናቅቁና እንደገና ይሞክሩ።';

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
}
