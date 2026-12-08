import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_am.dart';
import 'app_localizations_en.dart';
import 'app_localizations_om.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('am'),
    Locale('en'),
    Locale('om'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Maida SACCO'**
  String get appTitle;

  /// No description provided for @slogan.
  ///
  /// In en, this message translates to:
  /// **'Save together. Grow together.'**
  String get slogan;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get languageTitle;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can change this later in Settings.'**
  String get languageSubtitle;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @amharic.
  ///
  /// In en, this message translates to:
  /// **'አማርኛ'**
  String get amharic;

  /// No description provided for @oromo.
  ///
  /// In en, this message translates to:
  /// **'Afaan Oromoo'**
  String get oromo;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'A SACCO is your cooperative'**
  String get onboardingTitle1;

  /// No description provided for @onboardingBody1.
  ///
  /// In en, this message translates to:
  /// **'Members pool savings and finance each other interest-free, with transparent books and shared ownership.'**
  String get onboardingBody1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Shares build shared value'**
  String get onboardingTitle2;

  /// No description provided for @onboardingBody2.
  ///
  /// In en, this message translates to:
  /// **'Each share represents your stake. The current share value is calculated from pooled cash and other net assets.'**
  String get onboardingBody2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'Interest-free by design'**
  String get onboardingTitle3;

  /// No description provided for @onboardingBody3.
  ///
  /// In en, this message translates to:
  /// **'Maida SACCO finances members without interest. Save together, grow together.'**
  String get onboardingBody3;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get login;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get createAccount;

  /// No description provided for @alreadyMember.
  ///
  /// In en, this message translates to:
  /// **'Already a member?'**
  String get alreadyMember;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'New to Maida SACCO?'**
  String get noAccount;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'+251 9XXXXXXXX or +251 7XXXXXXXX'**
  String get phoneHint;

  /// No description provided for @captchaPrompt.
  ///
  /// In en, this message translates to:
  /// **'I\'m not a robot'**
  String get captchaPrompt;

  /// No description provided for @captchaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Security verification'**
  String get captchaSubtitle;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @sendOtp.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendOtp;

  /// No description provided for @phoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number.'**
  String get phoneRequired;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter verification code'**
  String get otpTitle;

  /// No description provided for @enterOtp.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get enterOtp;

  /// No description provided for @otpSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {phone}.'**
  String otpSentTo(String phone);

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String resendIn(int seconds);

  /// No description provided for @resend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resend;

  /// No description provided for @attemptsRemaining.
  ///
  /// In en, this message translates to:
  /// **'Attempts remaining: {count}'**
  String attemptsRemaining(int count);

  /// No description provided for @attemptsExceeded.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Request a new code.'**
  String get attemptsExceeded;

  /// No description provided for @invalidOtp.
  ///
  /// In en, this message translates to:
  /// **'The code is incorrect or has expired. Please try again.'**
  String get invalidOtp;

  /// No description provided for @otpExpired.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Request a new code.'**
  String get otpExpired;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete your profile'**
  String get profileTitle;

  /// No description provided for @registrationStepPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal details'**
  String get registrationStepPersonal;

  /// No description provided for @registrationStepAddress.
  ///
  /// In en, this message translates to:
  /// **'Address and work'**
  String get registrationStepAddress;

  /// No description provided for @registrationStepIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity documents'**
  String get registrationStepIdentity;

  /// No description provided for @registrationStepReview.
  ///
  /// In en, this message translates to:
  /// **'Review details'**
  String get registrationStepReview;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @emailOptional.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get emailOptional;

  /// No description provided for @town.
  ///
  /// In en, this message translates to:
  /// **'Kebele / Town'**
  String get town;

  /// No description provided for @occupation.
  ///
  /// In en, this message translates to:
  /// **'Occupation'**
  String get occupation;

  /// No description provided for @referrerMemberNo.
  ///
  /// In en, this message translates to:
  /// **'Referrer member number (optional)'**
  String get referrerMemberNo;

  /// No description provided for @memberNoLabel.
  ///
  /// In en, this message translates to:
  /// **'Member number'**
  String get memberNoLabel;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @townLabel.
  ///
  /// In en, this message translates to:
  /// **'Town'**
  String get townLabel;

  /// No description provided for @occupationLabel.
  ///
  /// In en, this message translates to:
  /// **'Occupation'**
  String get occupationLabel;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get requiredField;

  /// No description provided for @invalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Use +251 9XXXXXXXX or +251 7XXXXXXXX.'**
  String get invalidPhone;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @invalidMemberNo.
  ///
  /// In en, this message translates to:
  /// **'Use format MD-000001.'**
  String get invalidMemberNo;

  /// No description provided for @positiveNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive whole number.'**
  String get positiveNumber;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount.'**
  String get invalidAmount;

  /// No description provided for @idPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Identity document'**
  String get idPhotoTitle;

  /// No description provided for @dateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get dateOfBirth;

  /// No description provided for @dateOfBirthRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your date of birth.'**
  String get dateOfBirthRequired;

  /// No description provided for @gender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get gender;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// No description provided for @genderOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get genderOther;

  /// No description provided for @genderPreferNotToSay.
  ///
  /// In en, this message translates to:
  /// **'Prefer not to say'**
  String get genderPreferNotToSay;

  /// No description provided for @region.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get region;

  /// No description provided for @zone.
  ///
  /// In en, this message translates to:
  /// **'Zone'**
  String get zone;

  /// No description provided for @woreda.
  ///
  /// In en, this message translates to:
  /// **'Woreda'**
  String get woreda;

  /// No description provided for @kebeleOptional.
  ///
  /// In en, this message translates to:
  /// **'Kebele (optional)'**
  String get kebeleOptional;

  /// No description provided for @idType.
  ///
  /// In en, this message translates to:
  /// **'ID type'**
  String get idType;

  /// No description provided for @idTypeFayida.
  ///
  /// In en, this message translates to:
  /// **'Fayida / National ID'**
  String get idTypeFayida;

  /// No description provided for @idTypeKebele.
  ///
  /// In en, this message translates to:
  /// **'Kebele ID'**
  String get idTypeKebele;

  /// No description provided for @idTypePassport.
  ///
  /// In en, this message translates to:
  /// **'Passport'**
  String get idTypePassport;

  /// No description provided for @idTypeDriversLicense.
  ///
  /// In en, this message translates to:
  /// **'Driving licence'**
  String get idTypeDriversLicense;

  /// No description provided for @idNumber.
  ///
  /// In en, this message translates to:
  /// **'ID number'**
  String get idNumber;

  /// No description provided for @idFront.
  ///
  /// In en, this message translates to:
  /// **'ID front'**
  String get idFront;

  /// No description provided for @idBack.
  ///
  /// In en, this message translates to:
  /// **'ID back'**
  String get idBack;

  /// No description provided for @idPhotosRequired.
  ///
  /// In en, this message translates to:
  /// **'Add photos of both the front and back of your ID.'**
  String get idPhotosRequired;

  /// No description provided for @livenessUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Live identity check unavailable'**
  String get livenessUnavailableTitle;

  /// No description provided for @livenessUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Registration cannot be submitted until live selfie verification is available. Your draft and ID photos can be saved securely.'**
  String get livenessUnavailableBody;

  /// No description provided for @saveKycDraft.
  ///
  /// In en, this message translates to:
  /// **'Save registration draft'**
  String get saveKycDraft;

  /// No description provided for @kycDraftSaved.
  ///
  /// In en, this message translates to:
  /// **'Registration draft and ID photos saved securely.'**
  String get kycDraftSaved;

  /// No description provided for @kycStatusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No KYC submission status is available yet.'**
  String get kycStatusUnavailable;

  /// No description provided for @kycDocumentUploaded.
  ///
  /// In en, this message translates to:
  /// **'Previously uploaded securely'**
  String get kycDocumentUploaded;

  /// No description provided for @chooseCamera.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get chooseCamera;

  /// No description provided for @chooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseGallery;

  /// No description provided for @uploadId.
  ///
  /// In en, this message translates to:
  /// **'Upload ID photo'**
  String get uploadId;

  /// No description provided for @idPhotoRequired.
  ///
  /// In en, this message translates to:
  /// **'Upload an identity document photo.'**
  String get idPhotoRequired;

  /// No description provided for @photoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The selected photo is still too large. Choose a smaller image.'**
  String get photoTooLarge;

  /// No description provided for @photoCompressionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the photo. Try another image.'**
  String get photoCompressionFailed;

  /// No description provided for @consent.
  ///
  /// In en, this message translates to:
  /// **'I confirm the information is accurate and I agree to the SACCO terms.'**
  String get consent;

  /// No description provided for @consentRequired.
  ///
  /// In en, this message translates to:
  /// **'You must confirm the consent statement.'**
  String get consentRequired;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @underReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get underReviewTitle;

  /// No description provided for @underReviewBody.
  ///
  /// In en, this message translates to:
  /// **'Your registration is complete. Our team is reviewing your identity document. You will be able to use member features after verification.'**
  String get underReviewBody;

  /// No description provided for @refreshStatus.
  ///
  /// In en, this message translates to:
  /// **'Refresh status'**
  String get refreshStatus;

  /// No description provided for @accountRejected.
  ///
  /// In en, this message translates to:
  /// **'Your registration was rejected. Please contact the SACCO office.'**
  String get accountRejected;

  /// No description provided for @accountSuspended.
  ///
  /// In en, this message translates to:
  /// **'Your account is suspended. Please contact the SACCO office.'**
  String get accountSuspended;

  /// No description provided for @statusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Account status unavailable.'**
  String get statusUnknown;

  /// No description provided for @currentShareValue.
  ///
  /// In en, this message translates to:
  /// **'Current share value'**
  String get currentShareValue;

  /// No description provided for @soldShares.
  ///
  /// In en, this message translates to:
  /// **'Sold shares'**
  String get soldShares;

  /// No description provided for @remainingShares.
  ///
  /// In en, this message translates to:
  /// **'Remaining shares'**
  String get remainingShares;

  /// No description provided for @pooledCash.
  ///
  /// In en, this message translates to:
  /// **'Pooled cash'**
  String get pooledCash;

  /// No description provided for @offerPrice.
  ///
  /// In en, this message translates to:
  /// **'Offer price'**
  String get offerPrice;

  /// No description provided for @asOf.
  ///
  /// In en, this message translates to:
  /// **'As of {time} (Addis time)'**
  String asOf(String time);

  /// No description provided for @updatedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Updated just now'**
  String get updatedJustNow;

  /// No description provided for @staleBadge.
  ///
  /// In en, this message translates to:
  /// **'Saved value from {time}'**
  String staleBadge(Object time);

  /// No description provided for @offlineStale.
  ///
  /// In en, this message translates to:
  /// **'Offline: showing saved value from {time}'**
  String offlineStale(Object time);

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @shareHistory.
  ///
  /// In en, this message translates to:
  /// **'Share value history'**
  String get shareHistory;

  /// No description provided for @shareValueHelp.
  ///
  /// In en, this message translates to:
  /// **'Current value is pooled cash plus net other assets, divided by sold shares. It equals the offer price when no shares are sold.'**
  String get shareValueHelp;

  /// No description provided for @myShares.
  ///
  /// In en, this message translates to:
  /// **'My shares'**
  String get myShares;

  /// No description provided for @mySharesCard.
  ///
  /// In en, this message translates to:
  /// **'Your shares'**
  String get mySharesCard;

  /// No description provided for @sharesHeld.
  ///
  /// In en, this message translates to:
  /// **'Shares held'**
  String get sharesHeld;

  /// No description provided for @currentValue.
  ///
  /// In en, this message translates to:
  /// **'Current value'**
  String get currentValue;

  /// No description provided for @noHoldings.
  ///
  /// In en, this message translates to:
  /// **'No shares recorded yet.'**
  String get noHoldings;

  /// No description provided for @requestBuyShares.
  ///
  /// In en, this message translates to:
  /// **'Request to buy shares'**
  String get requestBuyShares;

  /// No description provided for @sharesToBuy.
  ///
  /// In en, this message translates to:
  /// **'Shares to buy'**
  String get sharesToBuy;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @remainingAvailable.
  ///
  /// In en, this message translates to:
  /// **'{count} shares available'**
  String remainingAvailable(int count);

  /// No description provided for @submitRequest.
  ///
  /// In en, this message translates to:
  /// **'Submit request'**
  String get submitRequest;

  /// No description provided for @myRequests.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get myRequests;

  /// No description provided for @noRequests.
  ///
  /// In en, this message translates to:
  /// **'No requests yet.'**
  String get noRequests;

  /// No description provided for @transactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactions;

  /// No description provided for @noTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet.'**
  String get noTransactions;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @requestSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Purchase request submitted.'**
  String get requestSubmitted;

  /// No description provided for @purchaseConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Purchase confirmed.'**
  String get purchaseConfirmed;

  /// No description provided for @requestStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get requestStatusPending;

  /// No description provided for @requestStatusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get requestStatusConfirmed;

  /// No description provided for @requestStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get requestStatusRejected;

  /// No description provided for @requestStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get requestStatusCancelled;

  /// No description provided for @requestStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get requestStatusExpired;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @saveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get saveProfile;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile updated.'**
  String get profileSaved;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmPassword;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed.'**
  String get passwordChanged;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get passwordMismatch;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters.'**
  String get passwordTooShort;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logoutConfirm;

  /// No description provided for @confirmLogoutBody.
  ///
  /// In en, this message translates to:
  /// **'Your cached data will be cleared from this device.'**
  String get confirmLogoutBody;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @requestDataDeletion.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get requestDataDeletion;

  /// No description provided for @dataDeletionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Data deletion requests are not yet available in the backend contract. Please contact the SACCO office.'**
  String get dataDeletionUnavailable;

  /// No description provided for @dataDeletionBody.
  ///
  /// In en, this message translates to:
  /// **'A data deletion request asks the SACCO to remove your personal data where legally permitted.'**
  String get dataDeletionBody;

  /// No description provided for @dataDeletionRetained.
  ///
  /// In en, this message translates to:
  /// **'Your profile details and ID photo will be removed where permitted. Financial and audit records may be retained when required for accounting or legal purposes.'**
  String get dataDeletionRetained;

  /// No description provided for @accountDeletionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Submit account deletion request?'**
  String get accountDeletionConfirm;

  /// No description provided for @accountDeletionSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Your account deletion request was submitted.'**
  String get accountDeletionSubmitted;

  /// No description provided for @accountDeletionStatus.
  ///
  /// In en, this message translates to:
  /// **'Account deletion status'**
  String get accountDeletionStatus;

  /// No description provided for @accountDeletionNoRequests.
  ///
  /// In en, this message translates to:
  /// **'You have no account deletion requests.'**
  String get accountDeletionNoRequests;

  /// No description provided for @deletionStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get deletionStatusPending;

  /// No description provided for @deletionStatusProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get deletionStatusProcessing;

  /// No description provided for @deletionStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get deletionStatusCompleted;

  /// No description provided for @deletionStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get deletionStatusRejected;

  /// No description provided for @accountDeletionQueue.
  ///
  /// In en, this message translates to:
  /// **'Account deletion requests'**
  String get accountDeletionQueue;

  /// No description provided for @processDeletionRequest.
  ///
  /// In en, this message translates to:
  /// **'Start processing'**
  String get processDeletionRequest;

  /// No description provided for @completeDeletionRequest.
  ///
  /// In en, this message translates to:
  /// **'Mark completed'**
  String get completeDeletionRequest;

  /// No description provided for @accountDeletionStaffInfo.
  ///
  /// In en, this message translates to:
  /// **'Mark completed only after the required personal data has been removed. Keep financial and audit records required for accounting.'**
  String get accountDeletionStaffInfo;

  /// No description provided for @confirmDeletionReview.
  ///
  /// In en, this message translates to:
  /// **'Confirm this account deletion request review.'**
  String get confirmDeletionReview;

  /// No description provided for @deletionUpdated.
  ///
  /// In en, this message translates to:
  /// **'Account deletion request updated.'**
  String get deletionUpdated;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @accountDeletionPage.
  ///
  /// In en, this message translates to:
  /// **'Account deletion information'**
  String get accountDeletionPage;

  /// No description provided for @policyLinkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This policy link is not configured.'**
  String get policyLinkUnavailable;

  /// No description provided for @supportNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Support contact is not configured.'**
  String get supportNotConfigured;

  /// No description provided for @linkOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open this link.'**
  String get linkOpenFailed;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About Maida SACCO'**
  String get aboutApp;

  /// No description provided for @appInfoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'App version is unavailable.'**
  String get appInfoUnavailable;

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get contactSupport;

  /// No description provided for @loggedOut.
  ///
  /// In en, this message translates to:
  /// **'Logged out.'**
  String get loggedOut;

  /// No description provided for @deleteCacheDone.
  ///
  /// In en, this message translates to:
  /// **'Cached data cleared.'**
  String get deleteCacheDone;

  /// No description provided for @staffDashboard.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staffDashboard;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @balanceCheck.
  ///
  /// In en, this message translates to:
  /// **'Balance check'**
  String get balanceCheck;

  /// No description provided for @allChecksPass.
  ///
  /// In en, this message translates to:
  /// **'All balance checks passed.'**
  String get allChecksPass;

  /// No description provided for @failedChecks.
  ///
  /// In en, this message translates to:
  /// **'Failed checks'**
  String get failedChecks;

  /// No description provided for @pendingRequests.
  ///
  /// In en, this message translates to:
  /// **'Pending purchase requests'**
  String get pendingRequests;

  /// No description provided for @confirmPurchase.
  ///
  /// In en, this message translates to:
  /// **'Confirm purchase'**
  String get confirmPurchase;

  /// No description provided for @cashReceived.
  ///
  /// In en, this message translates to:
  /// **'Cash received'**
  String get cashReceived;

  /// No description provided for @paymentReference.
  ///
  /// In en, this message translates to:
  /// **'Payment reference'**
  String get paymentReference;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @postCashEntry.
  ///
  /// In en, this message translates to:
  /// **'Post cash entry'**
  String get postCashEntry;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @memo.
  ///
  /// In en, this message translates to:
  /// **'Memo'**
  String get memo;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @direction.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get direction;

  /// No description provided for @redeemShares.
  ///
  /// In en, this message translates to:
  /// **'Redeem shares'**
  String get redeemShares;

  /// No description provided for @memberId.
  ///
  /// In en, this message translates to:
  /// **'Member ID'**
  String get memberId;

  /// No description provided for @approvals.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get approvals;

  /// No description provided for @setOfferPrice.
  ///
  /// In en, this message translates to:
  /// **'Set offer price'**
  String get setOfferPrice;

  /// No description provided for @newPrice.
  ///
  /// In en, this message translates to:
  /// **'New offer price'**
  String get newPrice;

  /// No description provided for @increaseAuthorizedShares.
  ///
  /// In en, this message translates to:
  /// **'Increase authorized shares'**
  String get increaseAuthorizedShares;

  /// No description provided for @additionalShares.
  ///
  /// In en, this message translates to:
  /// **'Additional shares'**
  String get additionalShares;

  /// No description provided for @memberQueue.
  ///
  /// In en, this message translates to:
  /// **'Member review queue'**
  String get memberQueue;

  /// No description provided for @kycReviewQueueTitle.
  ///
  /// In en, this message translates to:
  /// **'KYC review queue'**
  String get kycReviewQueueTitle;

  /// No description provided for @kycQueueEmpty.
  ///
  /// In en, this message translates to:
  /// **'No KYC submissions need review.'**
  String get kycQueueEmpty;

  /// No description provided for @kycReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review registration'**
  String get kycReviewTitle;

  /// No description provided for @kycAgeHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} hours waiting'**
  String kycAgeHours(Object hours);

  /// No description provided for @kycSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get kycSubmitted;

  /// No description provided for @kycInReview.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get kycInReview;

  /// No description provided for @kycNeedsChanges.
  ///
  /// In en, this message translates to:
  /// **'Changes requested'**
  String get kycNeedsChanges;

  /// No description provided for @kycApproveDocument.
  ///
  /// In en, this message translates to:
  /// **'Approve document'**
  String get kycApproveDocument;

  /// No description provided for @kycRejectDocument.
  ///
  /// In en, this message translates to:
  /// **'Reject document'**
  String get kycRejectDocument;

  /// No description provided for @kycApproveRegistration.
  ///
  /// In en, this message translates to:
  /// **'Approve registration'**
  String get kycApproveRegistration;

  /// No description provided for @kycRejectRegistration.
  ///
  /// In en, this message translates to:
  /// **'Reject registration'**
  String get kycRejectRegistration;

  /// No description provided for @pendingStatus.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pendingStatus;

  /// No description provided for @livenessSelfie.
  ///
  /// In en, this message translates to:
  /// **'Liveness selfie'**
  String get livenessSelfie;

  /// No description provided for @verifyMember.
  ///
  /// In en, this message translates to:
  /// **'Verify member'**
  String get verifyMember;

  /// No description provided for @rejectMember.
  ///
  /// In en, this message translates to:
  /// **'Reject member'**
  String get rejectMember;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @auditLog.
  ///
  /// In en, this message translates to:
  /// **'Audit log'**
  String get auditLog;

  /// No description provided for @noAuditEntries.
  ///
  /// In en, this message translates to:
  /// **'No audit entries yet.'**
  String get noAuditEntries;

  /// No description provided for @readOnlyNotice.
  ///
  /// In en, this message translates to:
  /// **'Read-only: control committee members cannot make changes.'**
  String get readOnlyNotice;

  /// No description provided for @viewPhoto.
  ///
  /// In en, this message translates to:
  /// **'View ID photo'**
  String get viewPhoto;

  /// No description provided for @photoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'ID photo unavailable.'**
  String get photoUnavailable;

  /// No description provided for @signedUrlFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the ID photo.'**
  String get signedUrlFailed;

  /// No description provided for @purchaseRejected.
  ///
  /// In en, this message translates to:
  /// **'Purchase request rejected.'**
  String get purchaseRejected;

  /// No description provided for @memberVerified.
  ///
  /// In en, this message translates to:
  /// **'Member verified.'**
  String get memberVerified;

  /// No description provided for @memberRejected.
  ///
  /// In en, this message translates to:
  /// **'Member rejected.'**
  String get memberRejected;

  /// No description provided for @priceUpdated.
  ///
  /// In en, this message translates to:
  /// **'Offer price updated.'**
  String get priceUpdated;

  /// No description provided for @authorizedSharesUpdated.
  ///
  /// In en, this message translates to:
  /// **'Authorized shares updated.'**
  String get authorizedSharesUpdated;

  /// No description provided for @cashPosted.
  ///
  /// In en, this message translates to:
  /// **'Cash entry posted.'**
  String get cashPosted;

  /// No description provided for @sharesRedeemed.
  ///
  /// In en, this message translates to:
  /// **'Shares redeemed.'**
  String get sharesRedeemed;

  /// No description provided for @approvalRecorded.
  ///
  /// In en, this message translates to:
  /// **'Approval recorded.'**
  String get approvalRecorded;

  /// No description provided for @requestId.
  ///
  /// In en, this message translates to:
  /// **'Request ID'**
  String get requestId;

  /// No description provided for @paymentRef.
  ///
  /// In en, this message translates to:
  /// **'Payment reference'**
  String get paymentRef;

  /// No description provided for @cashReceivedHint.
  ///
  /// In en, this message translates to:
  /// **'Amount received in ETB'**
  String get cashReceivedHint;

  /// No description provided for @offerPriceHint.
  ///
  /// In en, this message translates to:
  /// **'New price per share in ETB'**
  String get offerPriceHint;

  /// No description provided for @sharesHint.
  ///
  /// In en, this message translates to:
  /// **'Number of shares'**
  String get sharesHint;

  /// No description provided for @memberIdHint.
  ///
  /// In en, this message translates to:
  /// **'Member UUID'**
  String get memberIdHint;

  /// No description provided for @reasonHint.
  ///
  /// In en, this message translates to:
  /// **'Explain the reason'**
  String get reasonHint;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Optional note'**
  String get noteHint;

  /// No description provided for @staffOnly.
  ///
  /// In en, this message translates to:
  /// **'Staff only'**
  String get staffOnly;

  /// No description provided for @accessDenied.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to this area.'**
  String get accessDenied;

  /// No description provided for @roleMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get roleMember;

  /// No description provided for @roleSecretary.
  ///
  /// In en, this message translates to:
  /// **'Secretary'**
  String get roleSecretary;

  /// No description provided for @roleTreasurer.
  ///
  /// In en, this message translates to:
  /// **'Treasurer'**
  String get roleTreasurer;

  /// No description provided for @roleBoardChair.
  ///
  /// In en, this message translates to:
  /// **'Board chair'**
  String get roleBoardChair;

  /// No description provided for @roleControlCommittee.
  ///
  /// In en, this message translates to:
  /// **'Control committee'**
  String get roleControlCommittee;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @shareValueHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'How is it calculated?'**
  String get shareValueHelpTitle;

  /// No description provided for @remainingFormula.
  ///
  /// In en, this message translates to:
  /// **'Remaining shares = authorized shares - sold shares'**
  String get remainingFormula;

  /// No description provided for @currentValueFormula.
  ///
  /// In en, this message translates to:
  /// **'Current share value = (pooled cash + net other assets) / sold shares'**
  String get currentValueFormula;

  /// No description provided for @confirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm this action'**
  String get confirmTitle;

  /// No description provided for @exactNumbers.
  ///
  /// In en, this message translates to:
  /// **'Please check the exact numbers before submitting.'**
  String get exactNumbers;

  /// No description provided for @cannotWriteOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Write actions are disabled.'**
  String get cannotWriteOffline;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Write actions are disabled.'**
  String get offlineBanner;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get genericError;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show yet.'**
  String get noData;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this page.'**
  String get loadFailed;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get networkError;

  /// No description provided for @timeoutError.
  ///
  /// In en, this message translates to:
  /// **'The request took too long. Please try again.'**
  String get timeoutError;

  /// No description provided for @unauthorizedError.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please log in again.'**
  String get unauthorizedError;

  /// No description provided for @invalidCredentialsError.
  ///
  /// In en, this message translates to:
  /// **'The username or password is incorrect.'**
  String get invalidCredentialsError;

  /// No description provided for @emailNotConfirmedError.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email address before signing in.'**
  String get emailNotConfirmedError;

  /// No description provided for @captchaError.
  ///
  /// In en, this message translates to:
  /// **'Complete the security check and try again.'**
  String get captchaError;

  /// No description provided for @forbiddenError.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to perform this action.'**
  String get forbiddenError;

  /// No description provided for @validationError.
  ///
  /// In en, this message translates to:
  /// **'Please check the information you entered.'**
  String get validationError;

  /// No description provided for @rateLimitedError.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait and try again.'**
  String get rateLimitedError;

  /// No description provided for @conflictError.
  ///
  /// In en, this message translates to:
  /// **'This action conflicts with a recent update. Refresh and try again.'**
  String get conflictError;

  /// No description provided for @insufficientSharesError.
  ///
  /// In en, this message translates to:
  /// **'Not enough shares are available for this request.'**
  String get insufficientSharesError;

  /// No description provided for @insufficientCashError.
  ///
  /// In en, this message translates to:
  /// **'Insufficient cash for this operation.'**
  String get insufficientCashError;

  /// No description provided for @approvalRequiredError.
  ///
  /// In en, this message translates to:
  /// **'This action requires approval before it can be applied.'**
  String get approvalRequiredError;

  /// No description provided for @notVerifiedError.
  ///
  /// In en, this message translates to:
  /// **'Your account must be verified before performing this action.'**
  String get notVerifiedError;

  /// No description provided for @serverError.
  ///
  /// In en, this message translates to:
  /// **'A server error occurred. Please try again later.'**
  String get serverError;

  /// No description provided for @unknownError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get unknownError;

  /// No description provided for @otpRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many code requests. Please wait before trying again.'**
  String get otpRateLimited;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String stepOf(int current, int total);

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersion(String version);

  /// No description provided for @memberSince.
  ///
  /// In en, this message translates to:
  /// **'Member since {date}'**
  String memberSince(String date);

  /// No description provided for @shareValueUpdated.
  ///
  /// In en, this message translates to:
  /// **'Share value updated.'**
  String get shareValueUpdated;

  /// No description provided for @requestFailed.
  ///
  /// In en, this message translates to:
  /// **'The request could not be completed.'**
  String get requestFailed;

  /// No description provided for @photoSelected.
  ///
  /// In en, this message translates to:
  /// **'ID photo selected.'**
  String get photoSelected;

  /// No description provided for @purchaseRequestedBy.
  ///
  /// In en, this message translates to:
  /// **'Requested {shares} shares for ETB {amount}'**
  String purchaseRequestedBy(int shares, String amount);

  /// No description provided for @approvalPending.
  ///
  /// In en, this message translates to:
  /// **'Pending approval'**
  String get approvalPending;

  /// No description provided for @approvedStatus.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get approvedStatus;

  /// No description provided for @rejectedStatus.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get rejectedStatus;

  /// No description provided for @statusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusLabel;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @sharesLabel.
  ///
  /// In en, this message translates to:
  /// **'Shares'**
  String get sharesLabel;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountLabel;

  /// No description provided for @cashDirectionIn.
  ///
  /// In en, this message translates to:
  /// **'Cash in'**
  String get cashDirectionIn;

  /// No description provided for @cashDirectionOut.
  ///
  /// In en, this message translates to:
  /// **'Cash out'**
  String get cashDirectionOut;

  /// No description provided for @categorySharePurchase.
  ///
  /// In en, this message translates to:
  /// **'Share purchase'**
  String get categorySharePurchase;

  /// No description provided for @categoryShareRedemption.
  ///
  /// In en, this message translates to:
  /// **'Share redemption'**
  String get categoryShareRedemption;

  /// No description provided for @categoryDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get categoryDeposit;

  /// No description provided for @categoryWithdrawal.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal'**
  String get categoryWithdrawal;

  /// No description provided for @categoryExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get categoryExpense;

  /// No description provided for @categoryIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get categoryIncome;

  /// No description provided for @categoryAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get categoryAdjustment;

  /// No description provided for @memberNumberOptional.
  ///
  /// In en, this message translates to:
  /// **'e.g. MD-000001'**
  String get memberNumberOptional;

  /// No description provided for @phoneExample.
  ///
  /// In en, this message translates to:
  /// **'+251 912 345 678'**
  String get phoneExample;

  /// No description provided for @shareCount.
  ///
  /// In en, this message translates to:
  /// **'{count} shares'**
  String shareCount(int count);

  /// No description provided for @etbAmount.
  ///
  /// In en, this message translates to:
  /// **'ETB {amount}'**
  String etbAmount(String amount);

  /// No description provided for @percentValue.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String percentValue(String value);

  /// No description provided for @treasurerTools.
  ///
  /// In en, this message translates to:
  /// **'Treasurer tools'**
  String get treasurerTools;

  /// No description provided for @boardChairTools.
  ///
  /// In en, this message translates to:
  /// **'Board chair tools'**
  String get boardChairTools;

  /// No description provided for @secretaryTools.
  ///
  /// In en, this message translates to:
  /// **'Secretary tools'**
  String get secretaryTools;

  /// No description provided for @controlCommitteeTools.
  ///
  /// In en, this message translates to:
  /// **'Control committee tools'**
  String get controlCommitteeTools;

  /// No description provided for @expected.
  ///
  /// In en, this message translates to:
  /// **'Expected'**
  String get expected;

  /// No description provided for @actual.
  ///
  /// In en, this message translates to:
  /// **'Actual'**
  String get actual;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['am', 'en', 'om'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'am':
      return AppLocalizationsAm();
    case 'en':
      return AppLocalizationsEn();
    case 'om':
      return AppLocalizationsOm();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
