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
  String get phoneNumber => 'Lakkoofsa bilbilaa';

  @override
  String get phoneHint => '+251 9XXXXXXXX yookaan +251 7XXXXXXXX';

  @override
  String get captchaPrompt => 'Ani roobootii miti';

  @override
  String get captchaSubtitle => 'Mirkaneessa nageenyaa';

  @override
  String get continueWithGoogle => 'Google waliin itti fufi';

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
  String get registrationStepPersonal => 'Odeeffannoo dhuunfaa';

  @override
  String get registrationStepAddress => 'Teessoo fi hojii';

  @override
  String get registrationStepIdentity => 'Ragaalee eenyummaa';

  @override
  String get registrationStepReview => 'Odeeffannoo gamaaggami';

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
  String get dateOfBirth => 'Guyyaa dhalootaa';

  @override
  String get dateOfBirthRequired => 'Guyyaa dhalootaa galchi.';

  @override
  String get gender => 'Saala';

  @override
  String get genderFemale => 'Dubartii';

  @override
  String get genderMale => 'Dhiira';

  @override
  String get genderOther => 'Kan biraa';

  @override
  String get genderPreferNotToSay => 'Himuu hin barbaadu';

  @override
  String get region => 'Naannoo';

  @override
  String get zone => 'Godina';

  @override
  String get woreda => 'Aanaa';

  @override
  String get kebeleOptional => 'Ganda (dirqama miti)';

  @override
  String get idType => 'Gosa eenyummaa';

  @override
  String get idTypeFayida => 'Fayida / Eenyummaa biyyaalessaa';

  @override
  String get idTypeKebele => 'Eenyummaa gandaa';

  @override
  String get idTypePassport => 'Paaspoortii';

  @override
  String get idTypeDriversLicense => 'Eeyyama konkolaachisummaa';

  @override
  String get idNumber => 'Lakkoofsa eenyummaa';

  @override
  String get idFront => 'Fuula duraa eenyummaa';

  @override
  String get idBack => 'Fuula duubaa eenyummaa';

  @override
  String get idPhotosRequired =>
      'Suuraa fuula duraa fi duubaa eenyummaa galchi.';

  @override
  String get livenessUnavailableTitle =>
      'Mirkaneessi eenyummaa kallattii hin jiru';

  @override
  String get livenessUnavailableBody =>
      'Galmee erguuf mirkaneessi suuraa kallattii barbaachisa. Galmee qopheessaa fi suuraawwan eenyummaa nageenyaan kuusuu dandeessa.';

  @override
  String get saveKycDraft => 'Galmee qopheessaa kuusi';

  @override
  String get kycDraftSaved =>
      'Galmee qopheessaa fi suuraawwan eenyummaa nageenyaan kuufamaniiru.';

  @override
  String get kycStatusUnavailable =>
      'Haalli galmee KYC hanga ammaatti hin argamne.';

  @override
  String get kycDocumentUploaded => 'Duraan nageenyaan olkaa\'ameera';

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
  String staleBadge(Object time) {
    return 'Gatii $time irraa olkaa\'ame';
  }

  @override
  String offlineStale(Object time) {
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
  String get editProfile => 'Profaayilii gulaali';

  @override
  String get saveProfile => 'Profaayilii olkaa\'i';

  @override
  String get profileSaved => 'Profaayiliin haaromfameera.';

  @override
  String get changePassword => 'Jecha icciitii jijjiiri';

  @override
  String get newPassword => 'Jecha icciitii haaraa';

  @override
  String get confirmPassword => 'Jecha icciitii haaraa mirkaneessi';

  @override
  String get passwordChanged => 'Jechi icciitii jijjiirameera.';

  @override
  String get passwordMismatch => 'Jechoonni icciitii wal hin fakkaatan.';

  @override
  String get passwordTooShort =>
      'Jechi icciitii yoo xiqqaate qubee 8 qabaachuu qaba.';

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
  String get requestDataDeletion => 'Akawuntii koo haqi';

  @override
  String get dataDeletionUnavailable =>
      'Gaaffiin daataa haquu amma waliigaltee backend keessatti hin argamne. Maaloo waajjira SACCO qunnami.';

  @override
  String get dataDeletionBody =>
      'Gaaffiin daataa haquu SACCO\'n yoo seeraan hayyamame daataa dhuunfaa kee haquu gaafata.';

  @override
  String get dataDeletionRetained =>
      'Yeroo seeraan hayyamamu odeeffannoon profaayilii fi suuraan eenyummaa ni haqamu. Galmeen maallaqaa fi odiitii herregaaf ykn seeraaf barbaachisu ni tursiifamuu danda\'a.';

  @override
  String get accountDeletionConfirm => 'Gaaffii haqama akawuntii erguu?';

  @override
  String get accountDeletionSubmitted =>
      'Gaaffiin haqama akawuntii kee ergameera.';

  @override
  String get accountDeletionStatus => 'Haala haqama akawuntii';

  @override
  String get accountDeletionNoRequests =>
      'Gaaffiin haqama akawuntii siif hin jiru.';

  @override
  String get deletionStatusPending => 'Ilaalamuuf eegaa jira';

  @override
  String get deletionStatusProcessing => 'Hojjetamaa jira';

  @override
  String get deletionStatusCompleted => 'Xumurameera';

  @override
  String get deletionStatusRejected => 'Didee jira';

  @override
  String get accountDeletionQueue => 'Gaaffiiwwan haqama akawuntii';

  @override
  String get processDeletionRequest => 'Hojii jalqabi';

  @override
  String get completeDeletionRequest => 'Xumurame jedhii mallattoo godhi';

  @override
  String get accountDeletionStaffInfo =>
      'Odeeffannoon dhuunfaa barbaachisu erga haqamee booda qofa xumurame jedhii mallattoo godhi. Galmee maallaqaa fi odiitii herregaaf barbaachisu tursiisi.';

  @override
  String get confirmDeletionReview =>
      'Mirkaneessa gaaffii haqama akawuntii kanaa.';

  @override
  String get deletionUpdated => 'Gaaffiin haqama akawuntii fooyya\'eera.';

  @override
  String get privacyPolicy => 'Imaammata iccitii';

  @override
  String get accountDeletionPage => 'Odeeffannoo haqama akawuntii';

  @override
  String get policyLinkUnavailable => 'Hidhaan imaammataa hin qindaa\'in.';

  @override
  String get supportNotConfigured => 'Quunnamtiin deeggarsaa hin qindaa\'in.';

  @override
  String get linkOpenFailed => 'Hidhaa kana banuun hin danda\'amne.';

  @override
  String get aboutApp => 'Waa\'ee Maida SACCO';

  @override
  String get appInfoUnavailable => 'Odeeffannoon fooyya\'iinsa appii hin jiru.';

  @override
  String get contactSupport => 'Deeggarsa qunnami';

  @override
  String get loggedOut => 'Ba\'iteetta.';

  @override
  String get deleteCacheDone => 'Daataan olkaa\'ame haqameera.';

  @override
  String get staffDashboard => 'Hojjettoota';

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
  String get kycReviewQueueTitle => 'Tarree gamaaggama KYC';

  @override
  String get kycQueueEmpty => 'Galmeen KYC gamaaggama barbaadu hin jiru.';

  @override
  String get kycReviewTitle => 'Galmee gamaaggami';

  @override
  String kycAgeHours(Object hours) {
    return 'Sa\'aatii $hours eegaa jira';
  }

  @override
  String get kycSubmitted => 'Ergameera';

  @override
  String get kycInReview => 'Gamaaggama keessa';

  @override
  String get kycNeedsChanges => 'Jijjiirama barbaada';

  @override
  String get kycApproveDocument => 'Ragaa mirkaneessi';

  @override
  String get kycRejectDocument => 'Ragaa didi';

  @override
  String get kycApproveRegistration => 'Galmee mirkaneessi';

  @override
  String get kycRejectRegistration => 'Galmee didi';

  @override
  String get pendingStatus => 'Eegaa jira';

  @override
  String get livenessSelfie => 'Suuraa kallattii';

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
      'Maqaan fayyadamaa yookaan jechi icciitii sirrii miti.';

  @override
  String get emailNotConfirmedError =>
      'Seenuu kee dura imeelii kee mirkaneessi.';

  @override
  String get captchaError =>
      'Mirkaneessa nageenyaa xumuriitii irra deebi\'ii yaali.';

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
