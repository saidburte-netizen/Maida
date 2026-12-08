// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Oromo (`om`).
class AppLocalizationsOm extends AppLocalizations {
  AppLocalizationsOm([String locale = 'om']) : super(locale);

  @override
  String get appTitle => 'Maida SACCO';

  @override
  String get slogan => 'Waliin qusannaa. Waliin guddannaa.';

  @override
  String get continueLabel => 'Itti fufi';

  @override
  String get getStarted => 'Jalqabi';

  @override
  String get skip => 'Darbi';

  @override
  String get back => 'Deebi\'i';

  @override
  String get next => 'Itti fufi';

  @override
  String get done => 'Xumurame';

  @override
  String get languageTitle => 'Afaan kee filadhu';

  @override
  String get languageSubtitle =>
      'Kana booda Qindaa\'ina keessatti jijjiiruu dandeessa.';

  @override
  String get english => 'English';

  @override
  String get amharic => 'አማርኛ';

  @override
  String get oromo => 'Afaan Oromoo';

  @override
  String get onboardingTitle1 => 'SACCO waldaa keessani';

  @override
  String get onboardingBody1 =>
      'Miseensonni maallaqa walitti qabanii waliif dhala malee deeggaru, galmee ifaafi qabeenya waliin qabu.';

  @override
  String get onboardingTitle2 => 'Qoodni gatii waliin ijaara';

  @override
  String get onboardingBody2 =>
      'Qoodni tokko qooda kee bakka bu\'a. Gatii qooda ammaa maallaqa walitti qabameefi qabeenya biraa irraa shallagama.';

  @override
  String get onboardingTitle3 => 'Dhala malee karoorfame';

  @override
  String get onboardingBody3 =>
      'Maida SACCO miseensota dhala malee deeggarti. Waliin qusannaa. Waliin guddannaa.';

  @override
  String get register => 'Galmaa\'i';

  @override
  String get login => 'Seeni';

  @override
  String get welcomeBack => 'Baga nagaan deebite';

  @override
  String get createAccount => 'Herrega uumi';

  @override
  String get alreadyMember => 'Miseensa dha?';

  @override
  String get noAccount => 'Maida SACCO irratti haaraa dha?';

  @override
  String get email => 'Imeelii';

  @override
  String get phoneNumber => 'Lakkoofsa bilbilaa';

  @override
  String get phoneHint => '+251 9XXXXXXXX yookaan +251 7XXXXXXXX';

  @override
  String get sendOtp => 'Koodii ergi';

  @override
  String get phoneRequired => 'Lakkoofsa bilbilaa kee galchi.';

  @override
  String get otpTitle => 'Koodii mirkaneessaa galchi';

  @override
  String get enterOtp => 'Koodii dijitii 6 galchi';

  @override
  String otpSentTo(String phone) {
    return 'Koodii dijitii 6 gara $phone ergameera.';
  }

  @override
  String get verify => 'Mirkaneessi';

  @override
  String resendIn(int seconds) {
    return 'Sekondii $seconds booda irra deebi\'ii ergi';
  }

  @override
  String get resend => 'Koodii irra deebi\'ii ergi';

  @override
  String attemptsRemaining(int count) {
    return 'Yaaliwwan hafan: $count';
  }

  @override
  String get attemptsExceeded => 'Yaaliwwan baay\'ee. Koodii haaraa gaafadhu.';

  @override
  String get invalidOtp =>
      'Koodiin sirrii miti yookaan yeroon isaa darbeera. Irra deebi\'ii yaali.';

  @override
  String get otpExpired =>
      'Koodiin kun yeroon isaa darbeera. Koodii haaraa gaafadhu.';

  @override
  String get profileTitle => 'Ibsa mataa kee guuti';

  @override
  String get fullName => 'Maqaa guutuu';

  @override
  String get emailOptional => 'Imeelii (filannoo)';

  @override
  String get town => 'Ganda / Magaalaa';

  @override
  String get occupation => 'Hojii';

  @override
  String get referrerMemberNo => 'Lakkoofsa miseensa si afeere (filannoo)';

  @override
  String get memberNoLabel => 'Lakkoofsa miseensaa';

  @override
  String get emailLabel => 'Imeelii';

  @override
  String get townLabel => 'Magaalaa';

  @override
  String get occupationLabel => 'Hojii';

  @override
  String get requiredField => 'Dirreen kun barbaachisa.';

  @override
  String get invalidPhone => '+251 9XXXXXXXX yookaan +251 7XXXXXXXX fayyadami.';

  @override
  String get invalidEmail => 'Imeelii sirrii galchi.';

  @override
  String get invalidMemberNo => 'Boca MD-000001 fayyadami.';

  @override
  String get positiveNumber => 'Lakkoofsa guutuu positiivii galchi.';

  @override
  String get invalidAmount => 'Hamma sirrii galchi.';

  @override
  String get idPhotoTitle => 'Ragaa eenyummaa';

  @override
  String get chooseCamera => 'Suuraa fudhadhu';

  @override
  String get chooseGallery => 'Galerii irraa filadhu';

  @override
  String get uploadId => 'Suuraa eenyummaa ol kaa\'i';

  @override
  String get idPhotoRequired => 'Suuraa ragaa eenyummaa ol kaa\'i.';

  @override
  String get photoTooLarge =>
      'Suuraan filatame ammas guddaa dha. Suuraa xiqqaa filadhu.';

  @override
  String get photoCompressionFailed =>
      'Suuraa qopheessuu hin dandeenye. Suuraa biraa yaali.';

  @override
  String get consent =>
      'Odeeffannoon sirrii ta\'uu mirkaneessa; haala SACCO fudhadheera.';

  @override
  String get consentRequired => 'Ibsa walii-galtee mirkaneessuu qabda.';

  @override
  String get submit => 'Galchi';

  @override
  String get underReviewTitle => 'Gamaaggama jala';

  @override
  String get underReviewBody =>
      'Galmeen kee xumurameera. Gareen keenya ragaa eenyummaa kee ilaalaa jira. Mirkaneessa booda faayidaa miseensummaa fayyaduu dandeessa.';

  @override
  String get refreshStatus => 'Haala haaromsi';

  @override
  String get accountRejected =>
      'Galmeen kee hin fudhatamne. Maaloo waajjira SACCO qunnami.';

  @override
  String get accountSuspended =>
      'Herregni kee dhaabbateera. Maaloo waajjira SACCO qunnami.';

  @override
  String get statusUnknown => 'Haala herregaa hin argamne.';

  @override
  String get currentShareValue => 'Gatii qooda ammaa';

  @override
  String get soldShares => 'Qoodni gurgurame';

  @override
  String get remainingShares => 'Qoodni hafe';

  @override
  String get pooledCash => 'Maallaqa walitti qabame';

  @override
  String get offerPrice => 'Gatii dhiyeessaa';

  @override
  String asOf(String time) {
    return 'Yeroo $time (sa\'aatii Finfinnee)';
  }

  @override
  String get updatedJustNow => 'Amma haaromfame';

  @override
  String staleBadge(String time) {
    return 'Gatii $time irraa olkaa\'ame';
  }

  @override
  String offlineStale(String time) {
    return 'Toora ala: gatii $time irraa olkaa\'ame agarsiisaa jira';
  }

  @override
  String get refresh => 'Haaromsi';

  @override
  String get shareHistory => 'Seenaa gatii qoodaa';

  @override
  String get shareValueHelp =>
      'Gatiin ammaa maallaqa walitti qabame fi qabeenya biraa qulqulluu qoodni gurgurameef qooduudhaan shallagama. Yeroo qoodni hin gurguramne gatii dhiyeessaa wajjin walqixa.';

  @override
  String get myShares => 'Qooda koo';

  @override
  String get mySharesCard => 'Qooda kee';

  @override
  String get sharesHeld => 'Qooda qabame';

  @override
  String get currentValue => 'Gatii ammaa';

  @override
  String get noHoldings => 'Ammaaf qoodni hin galmeeffamne.';

  @override
  String get requestBuyShares => 'Qooda bituuf gaafadhu';

  @override
  String get sharesToBuy => 'Qooda bituu';

  @override
  String get total => 'Waliigala';

  @override
  String remainingAvailable(int count) {
    return 'Qoodni $count jiru';
  }

  @override
  String get submitRequest => 'Gaaffii galchi';

  @override
  String get myRequests => 'Gaaffii koo';

  @override
  String get noRequests => 'Ammaaf gaaffiin hin jiru.';

  @override
  String get transactions => 'Sochiiwwan';

  @override
  String get noTransactions => 'Ammaaf sochiin hin jiru.';

  @override
  String get loadMore => 'Dabalata fe\'i';

  @override
  String get requestSubmitted => 'Gaaffiin bituu ergameera.';

  @override
  String get purchaseConfirmed => 'Bituun mirkanaa\'eera.';

  @override
  String get requestStatusPending => 'Eegaa jira';

  @override
  String get requestStatusConfirmed => 'Mirkanaa\'e';

  @override
  String get requestStatusRejected => 'Hin fudhatamne';

  @override
  String get requestStatusCancelled => 'Haqame';

  @override
  String get requestStatusExpired => 'Yeroon darbe';

  @override
  String get settings => 'Qindaa\'ina';

  @override
  String get language => 'Afaan';

  @override
  String get profile => 'Ibsa mataa';

  @override
  String get logout => 'Ba\'i';

  @override
  String get logoutConfirm => 'Ba\'uu?';

  @override
  String get confirmLogoutBody =>
      'Daataa olkaa\'ame meeshaa kana irraa haqama.';

  @override
  String get cancel => 'Haqi';

  @override
  String get requestDataDeletion => 'Daataa haquu gaafadhu';

  @override
  String get dataDeletionUnavailable =>
      'Gaaffiin daataa haquu amma waliigaltee backend keessatti hin argamne. Maaloo waajjira SACCO qunnami.';

  @override
  String get dataDeletionBody =>
      'Gaaffiin daataa haquu SACCO\'n yoo seeraan hayyamame daataa dhuunfaa kee haquu gaafata.';

  @override
  String get contactSupport => 'Deeggarsa qunnami';

  @override
  String get loggedOut => 'Ba\'iteetta.';

  @override
  String get deleteCacheDone => 'Daataan olkaa\'ame haqameera.';

  @override
  String get staffDashboard => 'Daashboordii hojjettootaa';

  @override
  String get dashboard => 'Daashboordii';

  @override
  String get balanceCheck => 'Sakatta\'a madaallii';

  @override
  String get allChecksPass => 'Sakatta\'awwan madaallii hundi darbeera.';

  @override
  String get failedChecks => 'Sakatta\'awwan kufe';

  @override
  String get pendingRequests => 'Gaaffii bituu eegaa jiran';

  @override
  String get confirmPurchase => 'Bituu mirkaneessi';

  @override
  String get cashReceived => 'Maallaqa fudhatame';

  @override
  String get paymentReference => 'Wabii kaffaltii';

  @override
  String get confirm => 'Mirkaneessi';

  @override
  String get reject => 'Kufeessi';

  @override
  String get reason => 'Sababa';

  @override
  String get postCashEntry => 'Galmee maallaqaa galchi';

  @override
  String get amount => 'Hamma';

  @override
  String get memo => 'Yaadannoo';

  @override
  String get category => 'Ramaddii';

  @override
  String get direction => 'Qajeelfama';

  @override
  String get redeemShares => 'Qooda baasii';

  @override
  String get memberId => 'Eenyummaa miseensa';

  @override
  String get approvals => 'Mirkaneessawwan';

  @override
  String get setOfferPrice => 'Gatii dhiyeessaa murteessi';

  @override
  String get newPrice => 'Gatii dhiyeessaa haaraa';

  @override
  String get increaseAuthorizedShares => 'Qooda hayyamame dabali';

  @override
  String get additionalShares => 'Qooda dabalataa';

  @override
  String get memberQueue => 'Tarree gamaaggama miseensaa';

  @override
  String get verifyMember => 'Miseensa mirkaneessi';

  @override
  String get rejectMember => 'Miseensa kufeessi';

  @override
  String get note => 'Yaadannoo';

  @override
  String get auditLog => 'Galmee oditii';

  @override
  String get noAuditEntries => 'Ammaaf galmeen oditii hin jiru.';

  @override
  String get readOnlyNotice =>
      'Dubbisuu qofa: miseensonni komii to\'annoo jijjiirama gochuu hin danda\'an.';

  @override
  String get viewPhoto => 'Suuraa eenyummaa ilaali';

  @override
  String get photoUnavailable => 'Suuraan eenyummaa hin argamne.';

  @override
  String get signedUrlFailed => 'Suuraa eenyummaa banuu hin dandeenye.';

  @override
  String get purchaseRejected => 'Gaaffiin bituu hin fudhatamne.';

  @override
  String get memberVerified => 'Miseensi mirkanaa\'eera.';

  @override
  String get memberRejected => 'Miseensi hin fudhatamne.';

  @override
  String get priceUpdated => 'Gatiin dhiyeessaa haaromfameera.';

  @override
  String get authorizedSharesUpdated => 'Qoodni hayyamame haaromfameera.';

  @override
  String get cashPosted => 'Galmeen maallaqaa galmeeffameera.';

  @override
  String get sharesRedeemed => 'Qoodni baafameera.';

  @override
  String get approvalRecorded => 'Mirkaneessi galmeeffameera.';

  @override
  String get requestId => 'Eenyummaa gaaffii';

  @override
  String get paymentRef => 'Wabii kaffaltii';

  @override
  String get cashReceivedHint => 'Hamma ETB fudhatame';

  @override
  String get offerPriceHint => 'Gatii haaraa qooda tokkoof';

  @override
  String get sharesHint => 'Baay\'ina qoodaa';

  @override
  String get memberIdHint => 'UUID miseensaa';

  @override
  String get reasonHint => 'Sababa ibsi';

  @override
  String get noteHint => 'Yaadannoo filannoo';

  @override
  String get staffOnly => 'Hojjettoota qofa';

  @override
  String get accessDenied => 'Bakka kana argachuuf hayyamni hin qabu.';

  @override
  String get roleMember => 'Miseensa';

  @override
  String get roleSecretary => 'Barreessaa';

  @override
  String get roleTreasurer => 'Qabeenyaa';

  @override
  String get roleBoardChair => 'Biiroo';

  @override
  String get roleControlCommittee => 'Komii To\'annoo';

  @override
  String get roleAdmin => 'Bulchaa';

  @override
  String get shareValueHelpTitle => 'Akkamitti shallagama?';

  @override
  String get remainingFormula =>
      'Qoodni hafe = qooda hayyamame - qooda gurgurame';

  @override
  String get currentValueFormula =>
      'Gatii qooda ammaa = (maallaqa walitti qabame + qabeenya biraa qulqulluu) / qooda gurgurame';

  @override
  String get confirmTitle => 'Gocha kana mirkaneessi';

  @override
  String get exactNumbers => 'Galchuu kee dura lakkoofsota sirrii mirkaneessi.';

  @override
  String get cannotWriteOffline =>
      'Toora ala jirta. Gochoonni barreessuu cufamaniiru.';

  @override
  String get offlineBanner =>
      'Toora ala jirta. Gochoonni barreessuu cufamaniiru.';

  @override
  String get genericError => 'Rakkoon uumameera. Irra deebi\'ii yaali.';

  @override
  String get tryAgain => 'Irra deebi\'ii yaali';

  @override
  String get loading => 'Fe\'aa jira...';

  @override
  String get noData => 'Ammaaf waan agarsiisamu hin jiru.';

  @override
  String get loadFailed => 'Fuula kana fe\'uu hin dandeenye.';

  @override
  String get networkError =>
      'Walqunnamtii interneetii hin jiru. Network kee mirkaneessi.';

  @override
  String get timeoutError =>
      'Gaaffiin yeroo baay\'ee fudhate. Irra deebi\'ii yaali.';

  @override
  String get unauthorizedError =>
      'Yeroon seshiniin darbeera. Irra deebi\'ii seeni.';

  @override
  String get invalidCredentialsError =>
      'Imeelii ykn jecha icciitii sirrii miti.';

  @override
  String get emailNotConfirmedError =>
      'Maaloo osoo hin seenin dura imeelii kee mirkaneessi.';

  @override
  String get captchaError =>
      'Mirkaneessuun captcha hin milkoofne. Mee irra deebi\'ii yaali.';

  @override
  String get forbiddenError => 'Gocha kana raawwachuuf hayyamni hin qabu.';

  @override
  String get validationError => 'Odeeffannoo galchite mirkaneessi.';

  @override
  String get rateLimitedError =>
      'Yaaliwwan baay\'ee. Mee eegii irra deebi\'ii yaali.';

  @override
  String get conflictError =>
      'Gochi kun jijjiirama dhiyoo wajjin walitti bu\'a. Haaromsiitii yaali.';

  @override
  String get insufficientSharesError =>
      'Gaaffii kanaaf qoodni gahaan hin jiru.';

  @override
  String get insufficientCashError => 'Gocha kanaaf maallaqni gahaan hin jiru.';

  @override
  String get approvalRequiredError =>
      'Gochi kun hojiirra ooluu dura mirkaneessa barbaada.';

  @override
  String get notVerifiedError =>
      'Gocha kana raawwachuu dura herregni kee mirkanaa\'uu qaba.';

  @override
  String get serverError => 'Dogoggorri serverii uumame. Booda yaali.';

  @override
  String get unknownError => 'Rakkoon uumameera. Irra deebi\'ii yaali.';

  @override
  String get otpRateLimited => 'Gaaffii koodii baay\'ee. Dura eegii yaali.';

  @override
  String stepOf(int current, int total) {
    return 'Tarkaanfii $current / $total';
  }

  @override
  String appVersion(String version) {
    return 'Fooyya\'iinsa $version';
  }

  @override
  String memberSince(String date) {
    return 'Miseensa $date irraa';
  }

  @override
  String get shareValueUpdated => 'Gatiin qoodaa haaromfameera.';

  @override
  String get requestFailed => 'Gaaffiin hin xumuramne.';

  @override
  String get photoSelected => 'Suuraan eenyummaa filatameera.';

  @override
  String purchaseRequestedBy(int shares, String amount) {
    return 'Qoodni $shares ETB $amount gaafatame';
  }

  @override
  String get approvalPending => 'Mirkaneessa eegaa jira';

  @override
  String get approvedStatus => 'Mirkanaa\'e';

  @override
  String get rejectedStatus => 'Kufe';

  @override
  String get statusLabel => 'Haala';

  @override
  String get dateLabel => 'Guyyaa';

  @override
  String get sharesLabel => 'Qooda';

  @override
  String get amountLabel => 'Hamma';

  @override
  String get cashDirectionIn => 'Maallaqa seenaa';

  @override
  String get cashDirectionOut => 'Maallaqa ba\'aa';

  @override
  String get categorySharePurchase => 'Bituu qoodaa';

  @override
  String get categoryShareRedemption => 'Baasii qoodaa';

  @override
  String get categoryDeposit => 'Kuufannaa';

  @override
  String get categoryWithdrawal => 'Baasuu';

  @override
  String get categoryExpense => 'Baasii';

  @override
  String get categoryIncome => 'Galii';

  @override
  String get categoryAdjustment => 'Sirreeffama';

  @override
  String get memberNumberOptional => 'fkn. MD-000001';

  @override
  String get phoneExample => '+251 912 345 678';

  @override
  String shareCount(int count) {
    return 'Qooda $count';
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
  String get addOffering => 'Dabalata dhiyeessii';

  @override
  String get addStaff => 'Hojiilee dabalata';

  @override
  String get adminModules => 'Bulchiinsa';

  @override
  String get allCaughtUp => 'Hunda isii bileelleetta';

  @override
  String get allStatuses => 'Haalonni hunda';

  @override
  String get allocateToPool => 'Gara poolii qusaa darbii\'i';

  @override
  String get allocated => 'Qusamee jira';

  @override
  String allowedRange(String min, String max) {
    return 'Daangaa dabalataa: $min% - $max%';
  }

  @override
  String get announcementManagement => 'Labsiiwwan';

  @override
  String get announcementManagementSubtitle =>
      'Beeksisaa memberootaa qopheessaa fi maxxansa';

  @override
  String get announcementSaved => 'Labsii kaa\'amee jira';

  @override
  String get announcementsSubtitle => 'Oduu SACCO keetii';

  @override
  String get announcementsTitle => 'Labsiiwwan';

  @override
  String get approvalsDecided => 'Murtiin hayyamaayuumaa kenneera';

  @override
  String get approve => 'Hayyama';

  @override
  String get approvePolicy => 'Imaammata hayyama';

  @override
  String get archiveAnnouncement => 'Arkii viikii';

  @override
  String get archiveCourse => 'Leenjii arkii viikii';

  @override
  String get assignDuty => 'Dirii qusaa';

  @override
  String get audience => 'Dhagayaa';

  @override
  String get audienceAll => 'Hunda';

  @override
  String get audienceMembers => 'Memberoota';

  @override
  String get audienceStaff => 'Hojiilee';

  @override
  String get auditActions => 'Teeqamee hojii';

  @override
  String get backToSignIn => 'Gara galii deebi\'i';

  @override
  String get bodyLabel => 'Ergaa';

  @override
  String get capacity => 'Dandeettiin darbii';

  @override
  String get certificateIssued => 'Ragaa dubbisa ba\'a\'ee jira';

  @override
  String get changePassword => 'Jecha darbii jijjiiri';

  @override
  String get completeCourse => 'Leenjii xumurame';

  @override
  String get confirmPassword => 'Jecha darbii mirkaneessi';

  @override
  String get courseApplied => 'Leenjiif gaafattame';

  @override
  String get courseApply => 'Gaafadhu';

  @override
  String get courseCatalog => 'Tarbaa leenjii';

  @override
  String get courseCategoryCooperative => 'Walitti qabaa\'insa';

  @override
  String get courseCategoryEntrepreneurship => 'Dandeettiin hojii uumuu';

  @override
  String get courseCategoryFinancial => 'Beektuu maallaqa';

  @override
  String get courseCategoryGeneral => 'Waliigalaa';

  @override
  String courseCertificate(String code) {
    return 'Ragaa dubbisa $code';
  }

  @override
  String get courseCode => 'Koodii leenjii';

  @override
  String get courseDescription => 'Ibsa';

  @override
  String get courseFull => 'Leenjiin guutamee jira';

  @override
  String get courseManagement => 'Leenjiiwwan';

  @override
  String get courseManagementSubtitle => 'Leenjii fi darbii fi galii to\'achuu';

  @override
  String get courseSaved => 'Leenjii kaa\'amee jira';

  @override
  String courseSeats(int taken, int capacity) {
    return 'Kursiilee $taken/$capacity';
  }

  @override
  String get courseStatusApplied => 'Gaafattame';

  @override
  String get courseStatusApproved => 'Hayyama argatte';

  @override
  String get courseStatusCompleted => 'Xumurame';

  @override
  String get courseStatusRejected => 'Dhiibame';

  @override
  String get courseStatusWithdrawn => 'Duubatti deebi\'ame';

  @override
  String get courseSummary => 'Kurmaa\'insa';

  @override
  String get courseTitle => 'Madda leenjii';

  @override
  String get courseTitleAm => 'Madda (Afaan Amharaa)';

  @override
  String get courseTitleOm => 'Madda (Afaan Oromoo)';

  @override
  String get courseWithdraw => 'Gaafannaa duubatti deebisi\'';

  @override
  String get courseWithdrawn => 'Gaafannaa duubatti deebi\'e';

  @override
  String get coursesSubtitle => 'Waliin SACCO keetii baraa fi gudduuraa';

  @override
  String get coursesTitle => 'Leenjiiwwan';

  @override
  String get create => 'Uumi';

  @override
  String get currentDuties => 'Diriiwwan ammaa';

  @override
  String get currentPassword => 'Jecha darbii ammaa';

  @override
  String get deactivate => 'Dhaabuu';

  @override
  String get deactivateStaff => 'Hojiilee dhaabuu';

  @override
  String get deactivateStaffBody =>
      'Kun dirii hojiilee hunda ka\'aa. Itti fufa?';

  @override
  String get edit => 'Jijjiiri';

  @override
  String get editProfile => 'Mirkana jijjiiri';

  @override
  String get endDate => 'Guyyaa dhuma';

  @override
  String get enrollments => 'Galiiwwan';

  @override
  String get enrollmentsDecided => 'Murtiin galii kenneera';

  @override
  String get forgotPassword => 'Jecha darbii dagattani?';

  @override
  String get fromPool => 'Poolii keessaa';

  @override
  String get kycAddDocument => 'Dokumeentii dabalata';

  @override
  String get kycApproved => 'Mirkaneessaa KYC hayyama argatte';

  @override
  String get kycApprovedLabel => 'Hayyama argatte';

  @override
  String get kycChooseType => 'Gosa dokumeentii fili';

  @override
  String get kycDrivingLicense => 'Hayyama konkolaataa';

  @override
  String get kycIdentityApproved => 'Mirkaneessaan mirkanaa\'e';

  @override
  String get kycIdentityRequired =>
      'Tajaajila memberootaaf mirkaneessaa ta\'uu qabda';

  @override
  String get kycKebeleId => 'ID keebelii';

  @override
  String get kycNoDocuments => 'Dokumeentiin hin dhiyaattellee';

  @override
  String get kycOther => 'Biyyuu';

  @override
  String get kycPassport => 'Paaspoortii';

  @override
  String get kycPending => 'Eeggattuu mirkaneessaa';

  @override
  String get kycPendingUpload => 'Itti fufeef dokumeentii saaguu qabda';

  @override
  String get kycProofOfAddress => 'Ragaa teessoo';

  @override
  String get kycQueueEmpty => 'Dokumeentiin mirkaneeffamaa hin jiru';

  @override
  String get kycRejected => 'Mirkaneessaa KYC dhiibame';

  @override
  String get kycResubmit => 'Amma duraan deebisi\'';

  @override
  String get kycReviewed => 'Mirkaneessaan ilaalamuu';

  @override
  String get kycReviews => 'Mirkaneessa KYC';

  @override
  String get kycReviewsSubtitle => 'Dokumeentii memberootaa mirkaneessaa';

  @override
  String get kycSavedOffline =>
      'Offline ta\'ee kaa\'ame. Yeroo internet deebi\'etti sink godhaa';

  @override
  String get kycSelfie => 'Ofii koo suuraa';

  @override
  String get kycSubtitle => 'Mirkaneessaaf dokumeentii tokko saaguu qabda';

  @override
  String get kycSuperseded => 'Bakka bu\'uu';

  @override
  String get kycTitle => 'Mirkaneessa mirkanaa\'uu';

  @override
  String get kycTurnaround =>
      'Mirkaneessaan yeroo baay\'ee guyyaa hojii lamaa keessatti xumurama';

  @override
  String get kycUploaded => 'Dokumeentiin saagamee jira';

  @override
  String get lastActive => 'Yeroo dhuma hojii irra ture';

  @override
  String get liquidityPools => 'Poolii darbii maallaqaa';

  @override
  String get liquidityPoolsSubtitle =>
      'Maallaqa walitti qabame qusaa fi daangaa eessaa';

  @override
  String get loginWithOtpSubtitle =>
      'Koodii tokko yy\'ee fi phone keetti ergaa\'e galuuf itti fayyadami';

  @override
  String get markAllRead => 'Hunda dubbisaa\'e jedhee mallattoo';

  @override
  String get memberServices => 'Tajaajila memberootaa';

  @override
  String get membersReviewed => 'Memberoota mirkaneessaa\'e';

  @override
  String get minReserve => 'Eessaan hammaata';

  @override
  String get minReservePct => 'Eessaa hammaata (%)';

  @override
  String get more => 'Dabalata';

  @override
  String get myCourses => 'Leenjiiwwan koo';

  @override
  String get newAnnouncement => 'Labsii haara';

  @override
  String get newCourse => 'Leenjii haara';

  @override
  String get newPassword => 'Jecha darbii haara';

  @override
  String get noAnnouncements => 'Labsii hin jiru';

  @override
  String get noCourseOfferings => 'Dhiyeessiin leenjii hin jiru';

  @override
  String get noCourses => 'Leenjiin hin jiru';

  @override
  String get noDuties => 'Dirii shampoo hin jiru';

  @override
  String get noEnrollments => 'Galii hin jiru';

  @override
  String get noNotifications => 'Beeksisin hin jiru';

  @override
  String get noPolicies => 'Imaamata poolii hin jiru';

  @override
  String get noStaff => 'Hojiileen hin jiru';

  @override
  String get notificationsSubtitle => 'Waliin SACCO keetti tetap gaugeessaa';

  @override
  String get notificationsTitle => 'Beeksisawwan';

  @override
  String get offeringSaved => 'Dhiyeessiin kaa\'amee jira';

  @override
  String get offeringTitle => 'Madda dhiyeessii';

  @override
  String get otpLoginTitle => 'Koodiin galuu';

  @override
  String get overview => 'Ilaalcha waliigalaa';

  @override
  String get password => 'Jecha darbii';

  @override
  String get passwordChanged => 'Jecha darbii jijjiiramee jira';

  @override
  String get passwordMinHint => 'Hamma 8 kanaa gaditti';

  @override
  String get passwordMismatch => 'Jechoota darbii wal hin qaqqabu';

  @override
  String get passwordResetSuccess =>
      'Jecha darbii haaromfame. Isaa haaraatin galii';

  @override
  String get passwordsDoNotMatch => 'Jechoota darbii wal hin qaqqabu';

  @override
  String get pinned => 'Qabamee jira';

  @override
  String get policies => 'Imaammatawwan';

  @override
  String get policyDecided => 'Murtiin imaammata ee\'e';

  @override
  String get policyProposed => 'Imaamata dhiyeessamee jira';

  @override
  String get policyVersion => 'Version imaammata';

  @override
  String get pool => 'Poolii';

  @override
  String get poolAllocated => 'Poolii qusamee jira';

  @override
  String get poolBalances => 'Hanga poolii';

  @override
  String get poolTransferred => 'Maallaqaa pooliin gidduutti dabar\'e';

  @override
  String get profileUpdated => 'Mirkanaa haaromfamee jira';

  @override
  String get proposePolicy => 'Imaamata dhiyeessi';

  @override
  String get publishAnnouncement => 'Labsii maxxansa';

  @override
  String get publishCourse => 'Leenjii maxxansa';

  @override
  String get rejectDocument => 'Dokumeentii dhiisi';

  @override
  String get rejectPolicy => 'Imaamata dhiisi';

  @override
  String get reserveBreached => 'Eessaan hammaata cabsamee jira';

  @override
  String get reserveHealthy => 'Eessaan fayyaa qaba';

  @override
  String get resetPassword => 'Jecha darbii haara\'uu';

  @override
  String get resetPasswordTitle => 'Jecha darbii haara fili';

  @override
  String get retry => 'Amma duraan yaali';

  @override
  String get role => 'Dirii';

  @override
  String get save => 'Kaa\'i';

  @override
  String get sendResetOtp => 'Koodii haaromsaa ergee';

  @override
  String get shareOperations => 'Hojii qusaa';

  @override
  String get shareOperationsSubtitle =>
      'Gaafannaa ilaalaa fi galii qusaa galchi';

  @override
  String get shareRequestsDecided => 'Murtiin gaafannaa qusaa kenneera';

  @override
  String get signIn => 'Galii';

  @override
  String get signOutEverywhere => 'Hundatti keessaa ba\'i';

  @override
  String get signOutEverywhereBody =>
      'Kun sessionoota hunda kamiyyuu keessatti xumura';

  @override
  String get staffCreated => 'Akaawunti hojiilee uumamee jira';

  @override
  String get staffDeactivated => 'Hojiileen dhaabamee jira';

  @override
  String get staffManagement => 'Hojiilee';

  @override
  String get staffManagementSubtitle =>
      'Akaawunti hojiilee uumi fi dirii qusaa';

  @override
  String get staffPerformance => 'Dandeettii hojii';

  @override
  String get staffPerformanceSubtitle => 'Hojii mirkaneessaa, hayyama fi galii';

  @override
  String get startDate => 'Guyyaa jalqabaa';

  @override
  String get statusActive => 'Shampoo';

  @override
  String get statusArchived => 'Arkii keessa';

  @override
  String get statusDraft => 'Kab';

  @override
  String get statusPendingApproval => 'Hayyama eeggattuu';

  @override
  String get statusPublished => 'Maxxanfame';

  @override
  String get statusSuperseded => 'Bakka bu\'uu';

  @override
  String get titleLabel => 'Madda';

  @override
  String get toPool => 'Gara poolii';

  @override
  String get transferBetweenPools => 'Pooliin gidduutti dabarsi';

  @override
  String get unallocated => 'Quusaa hin gooneellee';

  @override
  String unreadNotifications(int count) {
    return 'Beeksisin $count hin dubbisamne';
  }

  @override
  String get useOtpInstead => 'Koodii tokko yy\'een galuu';

  @override
  String get viewDocument => 'Dokumeentii ilaali';

  @override
  String get kycNationalId => 'ID biyyoolessaa';

  @override
  String get disburse => 'Baasi gaafadhu';

  @override
  String get disbursementRequested => 'Gaaffiin baasi hayyamaaf dhiyaateera';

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
  String get annualResults => 'Bu\'aa waggaa';

  @override
  String get annualResultsSubtitle =>
      'Bu\'aa sakatta\'ame galmeessiitii gatii qoodaa mirkaneessi';

  @override
  String get recordAnnualResults => 'Bu\'aa sakatta\'ame galmeessi';

  @override
  String get annualResultsEmpty => 'Ammaaf bu\'aan waggaa hin jiru';

  @override
  String get annualResultsEmptyBody =>
      'Bu\'aan sakatta\'amee mirkanaa\'e asitti mul\'atee gatii qoodaa miseensotaa haaromsa.';

  @override
  String get fiscalYear => 'Waggaa herregaa';

  @override
  String get fiscalYearEnd => 'Xumura waggaa';

  @override
  String get auditedNetProfit => 'Bu\'aa qulqulluu sakatta\'ame';

  @override
  String get totalAssets => 'Qabeenya waliigalaa';

  @override
  String get totalLiabilities => 'Liabilitee waliigalaa';

  @override
  String get memberSavings => 'Qusannaa miseensotaa (liabilitee)';

  @override
  String get totalSharesAtYearEnd => 'Qooda waliigalaa xumura waggaa';

  @override
  String get soldSharesAtYearEnd => 'Qooda gurgurame xumura waggaa';

  @override
  String get auditReportRef => 'Wabii gabaasa sakatta\'a';

  @override
  String get auditReportRefHint => 'fkn AUD-2025-01';

  @override
  String get submitAnnualResults => 'Mirkaneessaaf galchi';

  @override
  String get annualResultsSubmitted =>
      'Bu\'aan waggaa mirkaneessaaf ergameera.';

  @override
  String get annualResultsApproved =>
      'Bu\'aan waggaa mirkanaa\'ee jira. VPS positiivii yoo ta\'e gatii qoodaa haaromfama.';

  @override
  String get approveAnnualResults => 'Bu\'aa waggaa mirkaneessi';

  @override
  String get approveAnnualResultsConfirm => 'Bu\'aa waggaa kana mirkaneessaa?';

  @override
  String approveAnnualResultsBody(int year) {
    return 'Waggaa herregaa $year. VPS positiivii yoo ta\'e gatii qoodaa ammaa ofumaan haaromfama. Gatii dhiyeessaa hin jijjiiramu.';
  }

  @override
  String get annualResultStatusDraft => 'Qorannoo';

  @override
  String get annualResultStatusPending => 'Mirkaneessa eeggachaa';

  @override
  String get annualResultStatusApproved => 'Mirkanaa\'eera';

  @override
  String get annualResultStatusRejected => 'Hin fudhatamne';

  @override
  String annualResultApprovedOn(String date) {
    return 'Mirkanaa\'e $date';
  }

  @override
  String get annualResultAwaitingApproval => 'Mirkaneessa lammaffaa eeggachaa';

  @override
  String get cannotApproveOwnResult =>
      'Miseensa boordii ykn komiitii to\'annoo biraa bu\'aa kana mirkaneessuu qaba.';

  @override
  String get auditedShareValue => 'Gatii qoodaa sakatta\'ame';

  @override
  String get auditedVps => 'VPS (qabeenya qulqulluu qooda tokkoof)';

  @override
  String get auditedEps => 'EPS (bu\'aa qooda tokkoof)';

  @override
  String get auditedNetAssets => 'Qabeenya qulqulluu';

  @override
  String auditedAsOf(String date) {
    return 'Sakatta\'ame, hanga $date';
  }

  @override
  String get valuationNotPublished =>
      'Gatii sakatta\'ame ammaaf hin maxxanfamne';

  @override
  String get valuationNotPublishedBody =>
      'Boordiin bu\'aa waggaa kaardii gatii qoodaaf hin mirkaneessine.';

  @override
  String get valuationOffline =>
      'Offline: gatiiwwan sakatta\'aman yeroon isaanii darbe ta\'uu danda\'a.';

  @override
  String get shareBasis => 'Bu\'uura qoodaa';

  @override
  String get shareBasisAuthorized => 'Qooda hayyamame';

  @override
  String get shareBasisSold => 'Qooda gurgurame';

  @override
  String get invalidInteger => 'Lakkoofsa guutuu galchi.';

  @override
  String get invalidNumber => 'Lakkoofsa sirrii galchi.';

  @override
  String get mustBeNonNegative => 'Zero ykn isaa ol ta\'uu qaba.';

  @override
  String get savingsExceedLiabilities =>
      'Qusannaan miseensotaa liabilitee waliigalaa caalaa hin ta\'u.';

  @override
  String get fiscalYearEndNote =>
      'Mallattoon xumura waggaa qindaa\'ina waajjiraa irraa dhufa (amma Sene 30).';

  @override
  String get adminSettings => 'Qindaa\'ina bulchaa';

  @override
  String get adminSettingsSubtitle =>
      'Daangaa mirkaneessaa fi gosa KYC barbaachisaa bulchi';

  @override
  String get auditLogSubtitle => 'Galmee gochaa hin jijjiiramne gamaaggami';

  @override
  String get adminSettingApprovalThreshold =>
      'Daangaa mirkaneessa maallaqaa (ETB)';

  @override
  String get adminSettingIdRetention => 'Tursiisa ID hin fudhatamne (guuyoota)';

  @override
  String get adminSettingKycTypes => 'Gosa eenyummaa KYC barbaachisaa';

  @override
  String get adminSettingSaved => 'Qindaa\'inni olkaa\'ameera.';

  @override
  String get adminSettingInvalid => 'Gatii qindaa\'ina sirrii galchi.';

  @override
  String get adminSettingAtLeastOneKyc =>
      'Gosa eenyummaa tokko yoo xiqqaate filadhu.';

  @override
  String get adminSettingRetentionRange => 'Guyyaa 1 hanga 3650 galchi.';

  @override
  String get needsChangesTitle => 'Sanadoota kee sirreessi';

  @override
  String get needsChangesBody =>
      'Galmeen kee sirreeffama barbaada. Maaloo yaada hojjettootaa ilaaliitii sanadoota gaafataman irra deebi\'ii galchi.';

  @override
  String get fixDocumentsAction => 'Ilaaliitii irra deebi\'i galchi';

  @override
  String get statusNeedsChanges => 'Sirreeffama barbaada';
}
