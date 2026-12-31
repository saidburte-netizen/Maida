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
  String staleBadge(String time);

  /// No description provided for @offlineStale.
  ///
  /// In en, this message translates to:
  /// **'Offline: showing saved value from {time}'**
  String offlineStale(String time);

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

  /// No description provided for @addOffering.
  ///
  /// In en, this message translates to:
  /// **'Add Offering'**
  String get addOffering;

  /// No description provided for @addStaff.
  ///
  /// In en, this message translates to:
  /// **'Add Staff'**
  String get addStaff;

  /// Cash approval threshold (ETB)
  ///
  /// In en, this message translates to:
  /// **'Admin Setting Approval Threshold'**
  String get adminSettingApprovalThreshold;

  /// Select at least one identity type.
  ///
  /// In en, this message translates to:
  /// **'Admin Setting At Least One Kyc'**
  String get adminSettingAtLeastOneKyc;

  /// Rejected ID retention (days)
  ///
  /// In en, this message translates to:
  /// **'Admin Setting Id Retention'**
  String get adminSettingIdRetention;

  /// Enter a valid setting value.
  ///
  /// In en, this message translates to:
  /// **'Admin Setting Invalid'**
  String get adminSettingInvalid;

  /// Required KYC identity types
  ///
  /// In en, this message translates to:
  /// **'Admin Setting Kyc Types'**
  String get adminSettingKycTypes;

  /// Enter 1 to 3650 days.
  ///
  /// In en, this message translates to:
  /// **'Admin Setting Retention Range'**
  String get adminSettingRetentionRange;

  /// Setting saved.
  ///
  /// In en, this message translates to:
  /// **'Admin Setting Saved'**
  String get adminSettingSaved;

  /// Admin settings
  ///
  /// In en, this message translates to:
  /// **'Admin Settings'**
  String get adminSettings;

  /// Manage approval thresholds and required KYC types
  ///
  /// In en, this message translates to:
  /// **'Admin Settings Subtitle'**
  String get adminSettingsSubtitle;

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All Caught Up'**
  String get allCaughtUp;

  /// No description provided for @allStatuses.
  ///
  /// In en, this message translates to:
  /// **'All Statuses'**
  String get allStatuses;

  /// No description provided for @allocateToPool.
  ///
  /// In en, this message translates to:
  /// **'Allocate To Pool'**
  String get allocateToPool;

  /// No description provided for @allocated.
  ///
  /// In en, this message translates to:
  /// **'Allocated'**
  String get allocated;

  /// No description provided for @announcementManagement.
  ///
  /// In en, this message translates to:
  /// **'Announcement Management'**
  String get announcementManagement;

  /// No description provided for @announcementSaved.
  ///
  /// In en, this message translates to:
  /// **'Announcement Saved'**
  String get announcementSaved;

  /// No description provided for @announcementsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements Subtitle'**
  String get announcementsSubtitle;

  /// No description provided for @announcementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements Title'**
  String get announcementsTitle;

  /// No description provided for @annualResultAwaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Awaiting approval'**
  String get annualResultAwaitingApproval;

  /// No description provided for @annualResultStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'Annual Result Status Approved'**
  String get annualResultStatusApproved;

  /// No description provided for @annualResultStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Annual Result Status Draft'**
  String get annualResultStatusDraft;

  /// No description provided for @annualResultStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Annual Result Status Pending'**
  String get annualResultStatusPending;

  /// No description provided for @annualResultStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Annual Result Status Rejected'**
  String get annualResultStatusRejected;

  /// No description provided for @annualResults.
  ///
  /// In en, this message translates to:
  /// **'Annual Results'**
  String get annualResults;

  /// No description provided for @annualResultsApproved.
  ///
  /// In en, this message translates to:
  /// **'Annual Results Approved'**
  String get annualResultsApproved;

  /// No description provided for @annualResultsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No annual results yet'**
  String get annualResultsEmpty;

  /// No description provided for @annualResultsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Record the first audited annual result to publish VPS and EPS.'**
  String get annualResultsEmptyBody;

  /// No description provided for @annualResultsSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Annual Results Submitted'**
  String get annualResultsSubmitted;

  /// No description provided for @annualResultsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Annual Results Subtitle'**
  String get annualResultsSubtitle;

  /// No description provided for @approvalsDecided.
  ///
  /// In en, this message translates to:
  /// **'Approvals Decided'**
  String get approvalsDecided;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @approveAnnualResults.
  ///
  /// In en, this message translates to:
  /// **'Approve annual results'**
  String get approveAnnualResults;

  /// No description provided for @approveAnnualResultsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Approve these annual results?'**
  String get approveAnnualResultsConfirm;

  /// No description provided for @approvePolicy.
  ///
  /// In en, this message translates to:
  /// **'Approve Policy'**
  String get approvePolicy;

  /// No description provided for @archiveAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Archive Announcement'**
  String get archiveAnnouncement;

  /// No description provided for @archiveCourse.
  ///
  /// In en, this message translates to:
  /// **'Archive Course'**
  String get archiveCourse;

  /// No description provided for @assignDuty.
  ///
  /// In en, this message translates to:
  /// **'Assign Duty'**
  String get assignDuty;

  /// No description provided for @audience.
  ///
  /// In en, this message translates to:
  /// **'Audience'**
  String get audience;

  /// No description provided for @audienceAll.
  ///
  /// In en, this message translates to:
  /// **'Audience All'**
  String get audienceAll;

  /// No description provided for @audienceMembers.
  ///
  /// In en, this message translates to:
  /// **'Audience Members'**
  String get audienceMembers;

  /// No description provided for @audienceStaff.
  ///
  /// In en, this message translates to:
  /// **'Audience Staff'**
  String get audienceStaff;

  /// No description provided for @auditActions.
  ///
  /// In en, this message translates to:
  /// **'Audit Actions'**
  String get auditActions;

  /// No description provided for @auditReportRef.
  ///
  /// In en, this message translates to:
  /// **'Audit Report Ref'**
  String get auditReportRef;

  /// No description provided for @auditReportRefHint.
  ///
  /// In en, this message translates to:
  /// **'Audit Report Ref Hint'**
  String get auditReportRefHint;

  /// No description provided for @auditedEps.
  ///
  /// In en, this message translates to:
  /// **'Audited Eps'**
  String get auditedEps;

  /// No description provided for @auditedNetAssets.
  ///
  /// In en, this message translates to:
  /// **'Audited Net Assets'**
  String get auditedNetAssets;

  /// No description provided for @auditedNetProfit.
  ///
  /// In en, this message translates to:
  /// **'Audited Net Profit'**
  String get auditedNetProfit;

  /// No description provided for @auditedShareValue.
  ///
  /// In en, this message translates to:
  /// **'Audited share value'**
  String get auditedShareValue;

  /// No description provided for @auditedVps.
  ///
  /// In en, this message translates to:
  /// **'Audited Vps'**
  String get auditedVps;

  /// No description provided for @bodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Body Label'**
  String get bodyLabel;

  /// No description provided for @cannotApproveOwnResult.
  ///
  /// In en, this message translates to:
  /// **'Another board or control committee member must approve this result.'**
  String get cannotApproveOwnResult;

  /// No description provided for @capacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get capacity;

  /// No description provided for @certificateIssued.
  ///
  /// In en, this message translates to:
  /// **'Certificate Issued'**
  String get certificateIssued;

  /// No description provided for @completeCourse.
  ///
  /// In en, this message translates to:
  /// **'Complete Course'**
  String get completeCourse;

  /// No description provided for @courseApplied.
  ///
  /// In en, this message translates to:
  /// **'Course Applied'**
  String get courseApplied;

  /// No description provided for @courseApply.
  ///
  /// In en, this message translates to:
  /// **'Course Apply'**
  String get courseApply;

  /// No description provided for @courseCatalog.
  ///
  /// In en, this message translates to:
  /// **'Course Catalog'**
  String get courseCatalog;

  /// No description provided for @courseCategoryCooperative.
  ///
  /// In en, this message translates to:
  /// **'Course Category Cooperative'**
  String get courseCategoryCooperative;

  /// No description provided for @courseCategoryEntrepreneurship.
  ///
  /// In en, this message translates to:
  /// **'Course Category Entrepreneurship'**
  String get courseCategoryEntrepreneurship;

  /// No description provided for @courseCategoryFinancial.
  ///
  /// In en, this message translates to:
  /// **'Course Category Financial'**
  String get courseCategoryFinancial;

  /// No description provided for @courseCategoryGeneral.
  ///
  /// In en, this message translates to:
  /// **'Course Category General'**
  String get courseCategoryGeneral;

  /// No description provided for @courseCode.
  ///
  /// In en, this message translates to:
  /// **'Course Code'**
  String get courseCode;

  /// No description provided for @courseDescription.
  ///
  /// In en, this message translates to:
  /// **'Course Description'**
  String get courseDescription;

  /// No description provided for @courseFull.
  ///
  /// In en, this message translates to:
  /// **'Course Full'**
  String get courseFull;

  /// No description provided for @courseManagement.
  ///
  /// In en, this message translates to:
  /// **'Course Management'**
  String get courseManagement;

  /// No description provided for @courseSaved.
  ///
  /// In en, this message translates to:
  /// **'Course Saved'**
  String get courseSaved;

  /// No description provided for @courseStatusApplied.
  ///
  /// In en, this message translates to:
  /// **'Course Status Applied'**
  String get courseStatusApplied;

  /// No description provided for @courseStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'Course Status Approved'**
  String get courseStatusApproved;

  /// No description provided for @courseStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Course Status Completed'**
  String get courseStatusCompleted;

  /// No description provided for @courseStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Course Status Rejected'**
  String get courseStatusRejected;

  /// No description provided for @courseStatusWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Course Status Withdrawn'**
  String get courseStatusWithdrawn;

  /// No description provided for @courseSummary.
  ///
  /// In en, this message translates to:
  /// **'Course Summary'**
  String get courseSummary;

  /// No description provided for @courseTitle.
  ///
  /// In en, this message translates to:
  /// **'Course Title'**
  String get courseTitle;

  /// No description provided for @courseTitleAm.
  ///
  /// In en, this message translates to:
  /// **'Course Title Am'**
  String get courseTitleAm;

  /// No description provided for @courseTitleOm.
  ///
  /// In en, this message translates to:
  /// **'Course Title Om'**
  String get courseTitleOm;

  /// No description provided for @courseWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Course Withdraw'**
  String get courseWithdraw;

  /// No description provided for @courseWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Course Withdrawn'**
  String get courseWithdrawn;

  /// No description provided for @coursesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Courses Subtitle'**
  String get coursesSubtitle;

  /// No description provided for @coursesTitle.
  ///
  /// In en, this message translates to:
  /// **'Courses Title'**
  String get coursesTitle;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @currentDuties.
  ///
  /// In en, this message translates to:
  /// **'Current Duties'**
  String get currentDuties;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current Password'**
  String get currentPassword;

  /// No description provided for @deactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get deactivate;

  /// No description provided for @deactivateStaff.
  ///
  /// In en, this message translates to:
  /// **'Deactivate Staff'**
  String get deactivateStaff;

  /// No description provided for @deactivateStaffBody.
  ///
  /// In en, this message translates to:
  /// **'Deactivate Staff Body'**
  String get deactivateStaffBody;

  /// No description provided for @disburse.
  ///
  /// In en, this message translates to:
  /// **'Disburse'**
  String get disburse;

  /// No description provided for @disbursementRequested.
  ///
  /// In en, this message translates to:
  /// **'Disbursement Requested'**
  String get disbursementRequested;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End Date'**
  String get endDate;

  /// No description provided for @enrollments.
  ///
  /// In en, this message translates to:
  /// **'Enrollments'**
  String get enrollments;

  /// No description provided for @enrollmentsDecided.
  ///
  /// In en, this message translates to:
  /// **'Enrollments Decided'**
  String get enrollmentsDecided;

  /// No description provided for @fiscalYear.
  ///
  /// In en, this message translates to:
  /// **'Fiscal Year'**
  String get fiscalYear;

  /// No description provided for @fiscalYearEnd.
  ///
  /// In en, this message translates to:
  /// **'Fiscal Year End'**
  String get fiscalYearEnd;

  /// No description provided for @fiscalYearEndNote.
  ///
  /// In en, this message translates to:
  /// **'Fiscal Year End Note'**
  String get fiscalYearEndNote;

  /// No description provided for @fromPool.
  ///
  /// In en, this message translates to:
  /// **'From Pool'**
  String get fromPool;

  /// No description provided for @invalidInteger.
  ///
  /// In en, this message translates to:
  /// **'Invalid Integer'**
  String get invalidInteger;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Invalid Number'**
  String get invalidNumber;

  /// No description provided for @kycAddDocument.
  ///
  /// In en, this message translates to:
  /// **'Kyc Add Document'**
  String get kycAddDocument;

  /// No description provided for @kycApproved.
  ///
  /// In en, this message translates to:
  /// **'Kyc Approved'**
  String get kycApproved;

  /// No description provided for @kycApprovedLabel.
  ///
  /// In en, this message translates to:
  /// **'Kyc Approved Label'**
  String get kycApprovedLabel;

  /// No description provided for @kycChooseType.
  ///
  /// In en, this message translates to:
  /// **'Kyc Choose Type'**
  String get kycChooseType;

  /// No description provided for @kycDrivingLicense.
  ///
  /// In en, this message translates to:
  /// **'Kyc Driving License'**
  String get kycDrivingLicense;

  /// No description provided for @kycIdentityApproved.
  ///
  /// In en, this message translates to:
  /// **'Kyc Identity Approved'**
  String get kycIdentityApproved;

  /// No description provided for @kycIdentityRequired.
  ///
  /// In en, this message translates to:
  /// **'Kyc Identity Required'**
  String get kycIdentityRequired;

  /// No description provided for @kycKebeleId.
  ///
  /// In en, this message translates to:
  /// **'Kyc Kebele Id'**
  String get kycKebeleId;

  /// No description provided for @kycNationalId.
  ///
  /// In en, this message translates to:
  /// **'Kyc National Id'**
  String get kycNationalId;

  /// No description provided for @kycNoDocuments.
  ///
  /// In en, this message translates to:
  /// **'Kyc No Documents'**
  String get kycNoDocuments;

  /// No description provided for @kycOther.
  ///
  /// In en, this message translates to:
  /// **'Kyc Other'**
  String get kycOther;

  /// No description provided for @kycPassport.
  ///
  /// In en, this message translates to:
  /// **'Kyc Passport'**
  String get kycPassport;

  /// No description provided for @kycPending.
  ///
  /// In en, this message translates to:
  /// **'Kyc Pending'**
  String get kycPending;

  /// No description provided for @kycPendingUpload.
  ///
  /// In en, this message translates to:
  /// **'Kyc Pending Upload'**
  String get kycPendingUpload;

  /// No description provided for @kycProofOfAddress.
  ///
  /// In en, this message translates to:
  /// **'Kyc Proof Of Address'**
  String get kycProofOfAddress;

  /// No description provided for @kycRejected.
  ///
  /// In en, this message translates to:
  /// **'Kyc Rejected'**
  String get kycRejected;

  /// No description provided for @kycResubmit.
  ///
  /// In en, this message translates to:
  /// **'Kyc Resubmit'**
  String get kycResubmit;

  /// No description provided for @kycReviewed.
  ///
  /// In en, this message translates to:
  /// **'Kyc Reviewed'**
  String get kycReviewed;

  /// No description provided for @kycReviews.
  ///
  /// In en, this message translates to:
  /// **'Kyc Reviews'**
  String get kycReviews;

  /// No description provided for @kycSavedOffline.
  ///
  /// In en, this message translates to:
  /// **'Kyc Saved Offline'**
  String get kycSavedOffline;

  /// No description provided for @kycSelfie.
  ///
  /// In en, this message translates to:
  /// **'Kyc Selfie'**
  String get kycSelfie;

  /// No description provided for @kycSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Kyc Subtitle'**
  String get kycSubtitle;

  /// No description provided for @kycSuperseded.
  ///
  /// In en, this message translates to:
  /// **'Kyc Superseded'**
  String get kycSuperseded;

  /// No description provided for @kycTitle.
  ///
  /// In en, this message translates to:
  /// **'Kyc Title'**
  String get kycTitle;

  /// No description provided for @kycTurnaround.
  ///
  /// In en, this message translates to:
  /// **'Kyc Turnaround'**
  String get kycTurnaround;

  /// No description provided for @kycUploaded.
  ///
  /// In en, this message translates to:
  /// **'Kyc Uploaded'**
  String get kycUploaded;

  /// No description provided for @lastActive.
  ///
  /// In en, this message translates to:
  /// **'Last Active'**
  String get lastActive;

  /// No description provided for @liquidityPools.
  ///
  /// In en, this message translates to:
  /// **'Liquidity Pools'**
  String get liquidityPools;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark All Read'**
  String get markAllRead;

  /// No description provided for @memberSavings.
  ///
  /// In en, this message translates to:
  /// **'Member Savings'**
  String get memberSavings;

  /// No description provided for @memberServices.
  ///
  /// In en, this message translates to:
  /// **'Member Services'**
  String get memberServices;

  /// No description provided for @membersReviewed.
  ///
  /// In en, this message translates to:
  /// **'Members Reviewed'**
  String get membersReviewed;

  /// No description provided for @minReserve.
  ///
  /// In en, this message translates to:
  /// **'Min Reserve'**
  String get minReserve;

  /// No description provided for @minReservePct.
  ///
  /// In en, this message translates to:
  /// **'Min Reserve Pct'**
  String get minReservePct;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @mustBeNonNegative.
  ///
  /// In en, this message translates to:
  /// **'Must Be Non Negative'**
  String get mustBeNonNegative;

  /// No description provided for @myCourses.
  ///
  /// In en, this message translates to:
  /// **'My Courses'**
  String get myCourses;

  /// No description provided for @newAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'New Announcement'**
  String get newAnnouncement;

  /// No description provided for @newCourse.
  ///
  /// In en, this message translates to:
  /// **'New Course'**
  String get newCourse;

  /// No description provided for @noAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'No Announcements'**
  String get noAnnouncements;

  /// No description provided for @noCourseOfferings.
  ///
  /// In en, this message translates to:
  /// **'No Course Offerings'**
  String get noCourseOfferings;

  /// No description provided for @noCourses.
  ///
  /// In en, this message translates to:
  /// **'No Courses'**
  String get noCourses;

  /// No description provided for @noDuties.
  ///
  /// In en, this message translates to:
  /// **'No Duties'**
  String get noDuties;

  /// No description provided for @noEnrollments.
  ///
  /// In en, this message translates to:
  /// **'No Enrollments'**
  String get noEnrollments;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No Notifications'**
  String get noNotifications;

  /// No description provided for @noPolicies.
  ///
  /// In en, this message translates to:
  /// **'No Policies'**
  String get noPolicies;

  /// No description provided for @noStaff.
  ///
  /// In en, this message translates to:
  /// **'No Staff'**
  String get noStaff;

  /// No description provided for @notificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications Subtitle'**
  String get notificationsSubtitle;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications Title'**
  String get notificationsTitle;

  /// No description provided for @offeringSaved.
  ///
  /// In en, this message translates to:
  /// **'Offering Saved'**
  String get offeringSaved;

  /// No description provided for @offeringTitle.
  ///
  /// In en, this message translates to:
  /// **'Offering Title'**
  String get offeringTitle;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordMinHint.
  ///
  /// In en, this message translates to:
  /// **'Password Min Hint'**
  String get passwordMinHint;

  /// No description provided for @pinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pinned;

  /// No description provided for @policies.
  ///
  /// In en, this message translates to:
  /// **'Policies'**
  String get policies;

  /// No description provided for @policyDecided.
  ///
  /// In en, this message translates to:
  /// **'Policy Decided'**
  String get policyDecided;

  /// No description provided for @policyProposed.
  ///
  /// In en, this message translates to:
  /// **'Policy Proposed'**
  String get policyProposed;

  /// No description provided for @policyVersion.
  ///
  /// In en, this message translates to:
  /// **'Policy Version'**
  String get policyVersion;

  /// No description provided for @pool.
  ///
  /// In en, this message translates to:
  /// **'Pool'**
  String get pool;

  /// No description provided for @poolAllocated.
  ///
  /// In en, this message translates to:
  /// **'Pool Allocated'**
  String get poolAllocated;

  /// No description provided for @poolBalances.
  ///
  /// In en, this message translates to:
  /// **'Pool Balances'**
  String get poolBalances;

  /// No description provided for @poolTransferred.
  ///
  /// In en, this message translates to:
  /// **'Pool Transferred'**
  String get poolTransferred;

  /// No description provided for @proposePolicy.
  ///
  /// In en, this message translates to:
  /// **'Propose Policy'**
  String get proposePolicy;

  /// No description provided for @publishAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Publish Announcement'**
  String get publishAnnouncement;

  /// No description provided for @publishCourse.
  ///
  /// In en, this message translates to:
  /// **'Publish Course'**
  String get publishCourse;

  /// No description provided for @recordAnnualResults.
  ///
  /// In en, this message translates to:
  /// **'Record audited results'**
  String get recordAnnualResults;

  /// No description provided for @rejectDocument.
  ///
  /// In en, this message translates to:
  /// **'Reject Document'**
  String get rejectDocument;

  /// No description provided for @rejectPolicy.
  ///
  /// In en, this message translates to:
  /// **'Reject Policy'**
  String get rejectPolicy;

  /// No description provided for @reserveBreached.
  ///
  /// In en, this message translates to:
  /// **'Reserve Breached'**
  String get reserveBreached;

  /// No description provided for @reserveHealthy.
  ///
  /// In en, this message translates to:
  /// **'Reserve Healthy'**
  String get reserveHealthy;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @savingsExceedLiabilities.
  ///
  /// In en, this message translates to:
  /// **'Savings Exceed Liabilities'**
  String get savingsExceedLiabilities;

  /// No description provided for @shareBasis.
  ///
  /// In en, this message translates to:
  /// **'Share Basis'**
  String get shareBasis;

  /// No description provided for @shareBasisAuthorized.
  ///
  /// In en, this message translates to:
  /// **'Share Basis Authorized'**
  String get shareBasisAuthorized;

  /// No description provided for @shareBasisSold.
  ///
  /// In en, this message translates to:
  /// **'Share Basis Sold'**
  String get shareBasisSold;

  /// No description provided for @shareRequestsDecided.
  ///
  /// In en, this message translates to:
  /// **'Share Requests Decided'**
  String get shareRequestsDecided;

  /// No description provided for @soldSharesAtYearEnd.
  ///
  /// In en, this message translates to:
  /// **'Sold Shares At Year End'**
  String get soldSharesAtYearEnd;

  /// No description provided for @staffCreated.
  ///
  /// In en, this message translates to:
  /// **'Staff Created'**
  String get staffCreated;

  /// No description provided for @staffDeactivated.
  ///
  /// In en, this message translates to:
  /// **'Staff Deactivated'**
  String get staffDeactivated;

  /// No description provided for @staffManagement.
  ///
  /// In en, this message translates to:
  /// **'Staff Management'**
  String get staffManagement;

  /// No description provided for @staffPerformance.
  ///
  /// In en, this message translates to:
  /// **'Staff Performance'**
  String get staffPerformance;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get startDate;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Status Active'**
  String get statusActive;

  /// No description provided for @statusArchived.
  ///
  /// In en, this message translates to:
  /// **'Status Archived'**
  String get statusArchived;

  /// No description provided for @statusDraft.
  ///
  /// In en, this message translates to:
  /// **'Status Draft'**
  String get statusDraft;

  /// No description provided for @statusPendingApproval.
  ///
  /// In en, this message translates to:
  /// **'Status Pending Approval'**
  String get statusPendingApproval;

  /// No description provided for @statusPublished.
  ///
  /// In en, this message translates to:
  /// **'Status Published'**
  String get statusPublished;

  /// No description provided for @statusSuperseded.
  ///
  /// In en, this message translates to:
  /// **'Status Superseded'**
  String get statusSuperseded;

  /// No description provided for @submitAnnualResults.
  ///
  /// In en, this message translates to:
  /// **'Submit Annual Results'**
  String get submitAnnualResults;

  /// No description provided for @titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title Label'**
  String get titleLabel;

  /// No description provided for @toPool.
  ///
  /// In en, this message translates to:
  /// **'To Pool'**
  String get toPool;

  /// No description provided for @totalAssets.
  ///
  /// In en, this message translates to:
  /// **'Total Assets'**
  String get totalAssets;

  /// No description provided for @totalLiabilities.
  ///
  /// In en, this message translates to:
  /// **'Total Liabilities'**
  String get totalLiabilities;

  /// No description provided for @totalSharesAtYearEnd.
  ///
  /// In en, this message translates to:
  /// **'Total Shares At Year End'**
  String get totalSharesAtYearEnd;

  /// No description provided for @transferBetweenPools.
  ///
  /// In en, this message translates to:
  /// **'Transfer Between Pools'**
  String get transferBetweenPools;

  /// No description provided for @unallocated.
  ///
  /// In en, this message translates to:
  /// **'Unallocated'**
  String get unallocated;

  /// No description provided for @valuationNotPublished.
  ///
  /// In en, this message translates to:
  /// **'Audited valuation not published yet'**
  String get valuationNotPublished;

  /// No description provided for @valuationNotPublishedBody.
  ///
  /// In en, this message translates to:
  /// **'The board has not approved annual results for the share value card.'**
  String get valuationNotPublishedBody;

  /// No description provided for @valuationOffline.
  ///
  /// In en, this message translates to:
  /// **'Valuation Offline'**
  String get valuationOffline;

  /// No description provided for @viewDocument.
  ///
  /// In en, this message translates to:
  /// **'View Document'**
  String get viewDocument;

  /// No description provided for @allowedRange.
  ///
  /// In en, this message translates to:
  /// **'Allowed: {min} - {max}'**
  String allowedRange(String min, String max);

  /// No description provided for @annualResultApprovedOn.
  ///
  /// In en, this message translates to:
  /// **'Approved on {date}'**
  String annualResultApprovedOn(String date);

  /// No description provided for @approveAnnualResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Approve annual results for {year}? If VPS is positive, share value will be updated.'**
  String approveAnnualResultsBody(int year);

  /// No description provided for @auditedAsOf.
  ///
  /// In en, this message translates to:
  /// **'Audited, as of {date}'**
  String auditedAsOf(String date);

  /// No description provided for @courseCertificate.
  ///
  /// In en, this message translates to:
  /// **'Certificate: {no}'**
  String courseCertificate(String no);

  /// No description provided for @courseSeats.
  ///
  /// In en, this message translates to:
  /// **'{taken}/{capacity} seats'**
  String courseSeats(int taken, int capacity);

  /// No description provided for @unreadNotifications.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String unreadNotifications(int count);

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @adminModules.
  ///
  /// In en, this message translates to:
  /// **'Administration'**
  String get adminModules;

  /// No description provided for @announcementManagementSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Draft and publish member notices'**
  String get announcementManagementSubtitle;

  /// No description provided for @courseManagementSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage courses, offerings and enrollments'**
  String get courseManagementSubtitle;

  /// No description provided for @kycReviewsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review member identity documents'**
  String get kycReviewsSubtitle;

  /// No description provided for @liquidityPoolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allocate pooled cash and set reserve limits'**
  String get liquidityPoolsSubtitle;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @shareOperations.
  ///
  /// In en, this message translates to:
  /// **'Share operations'**
  String get shareOperations;

  /// No description provided for @shareOperationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review requests and post share ledger entries'**
  String get shareOperationsSubtitle;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOutEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Sign out everywhere'**
  String get signOutEverywhere;

  /// No description provided for @signOutEverywhereBody.
  ///
  /// In en, this message translates to:
  /// **'This ends all active sessions on every device.'**
  String get signOutEverywhereBody;

  /// No description provided for @staffManagementSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create staff accounts and assign duties'**
  String get staffManagementSubtitle;

  /// No description provided for @staffPerformanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Activity across reviews, approvals and enrollments'**
  String get staffPerformanceSubtitle;

  /// Review the immutable action trail
  ///
  /// In en, this message translates to:
  /// **'Review the immutable action trail'**
  String get auditLogSubtitle;

  /// No description provided for @accountantTools.
  ///
  /// In en, this message translates to:
  /// **'Accounting'**
  String get accountantTools;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @adminPasswordResetHint.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password? Ask a SACCO admin to reset it for you.'**
  String get adminPasswordResetHint;

  /// No description provided for @allRoles.
  ///
  /// In en, this message translates to:
  /// **'All roles'**
  String get allRoles;

  /// No description provided for @allTasks.
  ///
  /// In en, this message translates to:
  /// **'All tasks'**
  String get allTasks;

  /// No description provided for @assignTask.
  ///
  /// In en, this message translates to:
  /// **'Assign task'**
  String get assignTask;

  /// No description provided for @cancelTask.
  ///
  /// In en, this message translates to:
  /// **'Cancel task'**
  String get cancelTask;

  /// No description provided for @cashLedger.
  ///
  /// In en, this message translates to:
  /// **'Cash ledger'**
  String get cashLedger;

  /// No description provided for @cashierTools.
  ///
  /// In en, this message translates to:
  /// **'Cashier desk'**
  String get cashierTools;

  /// No description provided for @completeTask.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get completeTask;

  /// No description provided for @disable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get disable;

  /// No description provided for @disableStaff.
  ///
  /// In en, this message translates to:
  /// **'Disable staff account?'**
  String get disableStaff;

  /// No description provided for @disableStaffBody.
  ///
  /// In en, this message translates to:
  /// **'This signs the staff member out, blocks sign-in and revokes staff privileges.'**
  String get disableStaffBody;

  /// No description provided for @editStaff.
  ///
  /// In en, this message translates to:
  /// **'Edit staff'**
  String get editStaff;

  /// No description provided for @emailOrPhone.
  ///
  /// In en, this message translates to:
  /// **'Email or phone'**
  String get emailOrPhone;

  /// No description provided for @enable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enable;

  /// No description provided for @enableStaff.
  ///
  /// In en, this message translates to:
  /// **'Enable staff account?'**
  String get enableStaff;

  /// No description provided for @enableStaffBody.
  ///
  /// In en, this message translates to:
  /// **'This restores sign-in and staff access for this account.'**
  String get enableStaffBody;

  /// No description provided for @generatePassword.
  ///
  /// In en, this message translates to:
  /// **'Generate password'**
  String get generatePassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get inactive;

  /// No description provided for @kycPendingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String kycPendingCount(int count);

  /// No description provided for @kycResubmission.
  ///
  /// In en, this message translates to:
  /// **'Resubmitted'**
  String get kycResubmission;

  /// No description provided for @lastSignIn.
  ///
  /// In en, this message translates to:
  /// **'Last sign-in'**
  String get lastSignIn;

  /// No description provided for @loadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loadingLabel;

  /// No description provided for @loanOfficerTasks.
  ///
  /// In en, this message translates to:
  /// **'Loan tasks'**
  String get loanOfficerTasks;

  /// No description provided for @memberPasswordResetHint.
  ///
  /// In en, this message translates to:
  /// **'Search members by name, email, phone or member number to set a new password.'**
  String get memberPasswordResetHint;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @myTasksSummary.
  ///
  /// In en, this message translates to:
  /// **'{open} open · {inProgress} in progress'**
  String myTasksSummary(int open, int inProgress);

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @noCashEntries.
  ///
  /// In en, this message translates to:
  /// **'No cash ledger entries yet.'**
  String get noCashEntries;

  /// No description provided for @noMatchingStaff.
  ///
  /// In en, this message translates to:
  /// **'No staff match these filters.'**
  String get noMatchingStaff;

  /// No description provided for @noMembersFound.
  ///
  /// In en, this message translates to:
  /// **'No members found. Try a different search.'**
  String get noMembersFound;

  /// No description provided for @noTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks assigned in this queue.'**
  String get noTasks;

  /// No description provided for @priorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get priorityHigh;

  /// No description provided for @priorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get priorityLow;

  /// No description provided for @priorityNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get priorityNormal;

  /// No description provided for @priorityUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get priorityUrgent;

  /// No description provided for @queueAccount.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get queueAccount;

  /// No description provided for @queueGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get queueGeneral;

  /// No description provided for @queueKycFollowUp.
  ///
  /// In en, this message translates to:
  /// **'KYC follow-up'**
  String get queueKycFollowUp;

  /// No description provided for @queueLoans.
  ///
  /// In en, this message translates to:
  /// **'Loans'**
  String get queueLoans;

  /// No description provided for @queuePayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get queuePayments;

  /// No description provided for @registrationReviewQueue.
  ///
  /// In en, this message translates to:
  /// **'Registration review'**
  String get registrationReviewQueue;

  /// No description provided for @reopenTask.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get reopenTask;

  /// No description provided for @resetStaffPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetStaffPassword;

  /// No description provided for @resetStaffPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Set a new password for this account. Share it securely; it will not be shown again.'**
  String get resetStaffPasswordBody;

  /// No description provided for @reviewerQueueHint.
  ///
  /// In en, this message translates to:
  /// **'Review pending registrations and documents. Rejected documents show the reason to the member.'**
  String get reviewerQueueHint;

  /// No description provided for @roleAccountant.
  ///
  /// In en, this message translates to:
  /// **'Accountant'**
  String get roleAccountant;

  /// No description provided for @roleCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get roleCashier;

  /// No description provided for @roleFinanceManager.
  ///
  /// In en, this message translates to:
  /// **'Finance manager'**
  String get roleFinanceManager;

  /// No description provided for @roleLoanOfficer.
  ///
  /// In en, this message translates to:
  /// **'Loan officer'**
  String get roleLoanOfficer;

  /// No description provided for @roleRegistrationReviewer.
  ///
  /// In en, this message translates to:
  /// **'Registration reviewer'**
  String get roleRegistrationReviewer;

  /// No description provided for @roleSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get roleSupport;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchMembers.
  ///
  /// In en, this message translates to:
  /// **'Search members'**
  String get searchMembers;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @staffDisabled.
  ///
  /// In en, this message translates to:
  /// **'Staff account disabled.'**
  String get staffDisabled;

  /// No description provided for @staffEnabled.
  ///
  /// In en, this message translates to:
  /// **'Staff account enabled.'**
  String get staffEnabled;

  /// No description provided for @staffPasswordReset.
  ///
  /// In en, this message translates to:
  /// **'Password reset.'**
  String get staffPasswordReset;

  /// No description provided for @staffUpdated.
  ///
  /// In en, this message translates to:
  /// **'Staff account updated.'**
  String get staffUpdated;

  /// No description provided for @startTask.
  ///
  /// In en, this message translates to:
  /// **'Start task'**
  String get startTask;

  /// No description provided for @supportTasks.
  ///
  /// In en, this message translates to:
  /// **'Support tasks'**
  String get supportTasks;

  /// No description provided for @taskAssigned.
  ///
  /// In en, this message translates to:
  /// **'Task assigned.'**
  String get taskAssigned;

  /// No description provided for @taskDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get taskDescription;

  /// No description provided for @taskPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get taskPriority;

  /// No description provided for @taskQueueLabel.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get taskQueueLabel;

  /// No description provided for @taskStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get taskStatusCancelled;

  /// No description provided for @taskStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get taskStatusDone;

  /// No description provided for @taskStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get taskStatusInProgress;

  /// No description provided for @taskStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get taskStatusOpen;

  /// No description provided for @taskTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get taskTitle;

  /// No description provided for @tasksQueueHint.
  ///
  /// In en, this message translates to:
  /// **'Tasks assigned to you. Pick a queue or status to filter; badges show active work.'**
  String get tasksQueueHint;

  /// No description provided for @tasksUpdated.
  ///
  /// In en, this message translates to:
  /// **'Task updated.'**
  String get tasksUpdated;

  /// No description provided for @shareMarket.
  ///
  /// In en, this message translates to:
  /// **'Share market'**
  String get shareMarket;

  /// No description provided for @marketChartTab.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get marketChartTab;

  /// No description provided for @marketAboutTab.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get marketAboutTab;

  /// No description provided for @marketTradeTab.
  ///
  /// In en, this message translates to:
  /// **'Trade'**
  String get marketTradeTab;

  /// No description provided for @sharePriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Share price'**
  String get sharePriceLabel;

  /// No description provided for @marketClosedTitle.
  ///
  /// In en, this message translates to:
  /// **'Trading is closed'**
  String get marketClosedTitle;

  /// No description provided for @marketClosedBanner.
  ///
  /// In en, this message translates to:
  /// **'Share trading is temporarily closed. You can still view the market and manage open requests.'**
  String get marketClosedBanner;

  /// No description provided for @marketChange24h.
  ///
  /// In en, this message translates to:
  /// **'24h change'**
  String get marketChange24h;

  /// No description provided for @marketHigh24h.
  ///
  /// In en, this message translates to:
  /// **'24h high'**
  String get marketHigh24h;

  /// No description provided for @marketLow24h.
  ///
  /// In en, this message translates to:
  /// **'24h low'**
  String get marketLow24h;

  /// No description provided for @marketVolume24h.
  ///
  /// In en, this message translates to:
  /// **'24h volume'**
  String get marketVolume24h;

  /// No description provided for @marketAllTimeHigh.
  ///
  /// In en, this message translates to:
  /// **'All-time high'**
  String get marketAllTimeHigh;

  /// No description provided for @marketAllTimeLow.
  ///
  /// In en, this message translates to:
  /// **'All-time low'**
  String get marketAllTimeLow;

  /// No description provided for @marketChange7d.
  ///
  /// In en, this message translates to:
  /// **'7d'**
  String get marketChange7d;

  /// No description provided for @marketChange30d.
  ///
  /// In en, this message translates to:
  /// **'30d'**
  String get marketChange30d;

  /// No description provided for @marketPriceBasisOffer.
  ///
  /// In en, this message translates to:
  /// **'Offer price'**
  String get marketPriceBasisOffer;

  /// No description provided for @marketPriceBasisComputed.
  ///
  /// In en, this message translates to:
  /// **'Computed from NAV'**
  String get marketPriceBasisComputed;

  /// No description provided for @marketLastUpdate.
  ///
  /// In en, this message translates to:
  /// **'Last price update'**
  String get marketLastUpdate;

  /// No description provided for @marketNoData.
  ///
  /// In en, this message translates to:
  /// **'No market data yet'**
  String get marketNoData;

  /// No description provided for @marketNoDataBody.
  ///
  /// In en, this message translates to:
  /// **'Candles will appear after the first share price update.'**
  String get marketNoDataBody;

  /// No description provided for @marketAutoRefresh.
  ///
  /// In en, this message translates to:
  /// **'Auto-refreshes every 30 seconds'**
  String get marketAutoRefresh;

  /// No description provided for @marketOpen.
  ///
  /// In en, this message translates to:
  /// **'Market open'**
  String get marketOpen;

  /// No description provided for @interval15m.
  ///
  /// In en, this message translates to:
  /// **'15m'**
  String get interval15m;

  /// No description provided for @interval1h.
  ///
  /// In en, this message translates to:
  /// **'1h'**
  String get interval1h;

  /// No description provided for @interval4h.
  ///
  /// In en, this message translates to:
  /// **'4h'**
  String get interval4h;

  /// No description provided for @interval1d.
  ///
  /// In en, this message translates to:
  /// **'1D'**
  String get interval1d;

  /// No description provided for @interval1w.
  ///
  /// In en, this message translates to:
  /// **'1W'**
  String get interval1w;

  /// No description provided for @chartLegendMA5.
  ///
  /// In en, this message translates to:
  /// **'MA5'**
  String get chartLegendMA5;

  /// No description provided for @chartLegendMA10.
  ///
  /// In en, this message translates to:
  /// **'MA10'**
  String get chartLegendMA10;

  /// No description provided for @chartLegendMA20.
  ///
  /// In en, this message translates to:
  /// **'MA20'**
  String get chartLegendMA20;

  /// No description provided for @chartAverageBuy.
  ///
  /// In en, this message translates to:
  /// **'Average buy'**
  String get chartAverageBuy;

  /// No description provided for @chartResetZoom.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get chartResetZoom;

  /// No description provided for @chartZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get chartZoomIn;

  /// No description provided for @chartZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get chartZoomOut;

  /// No description provided for @holdingStripTitle.
  ///
  /// In en, this message translates to:
  /// **'Your holding'**
  String get holdingStripTitle;

  /// No description provided for @holdingShares.
  ///
  /// In en, this message translates to:
  /// **'Shares'**
  String get holdingShares;

  /// No description provided for @holdingValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get holdingValue;

  /// No description provided for @holdingAvgBuy.
  ///
  /// In en, this message translates to:
  /// **'Avg buy price'**
  String get holdingAvgBuy;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About {name}'**
  String aboutTitle(String name);

  /// No description provided for @aboutAuthorizedShares.
  ///
  /// In en, this message translates to:
  /// **'Authorised shares'**
  String get aboutAuthorizedShares;

  /// No description provided for @aboutOfferedShares.
  ///
  /// In en, this message translates to:
  /// **'Offered shares'**
  String get aboutOfferedShares;

  /// No description provided for @aboutSoldShares.
  ///
  /// In en, this message translates to:
  /// **'Shares sold'**
  String get aboutSoldShares;

  /// No description provided for @aboutCirculatingShares.
  ///
  /// In en, this message translates to:
  /// **'Circulating shares'**
  String get aboutCirculatingShares;

  /// No description provided for @aboutAvailableShares.
  ///
  /// In en, this message translates to:
  /// **'Available shares'**
  String get aboutAvailableShares;

  /// No description provided for @aboutPooledCash.
  ///
  /// In en, this message translates to:
  /// **'Pooled cash'**
  String get aboutPooledCash;

  /// No description provided for @aboutNetOtherAssets.
  ///
  /// In en, this message translates to:
  /// **'Net other assets'**
  String get aboutNetOtherAssets;

  /// No description provided for @aboutTotalNav.
  ///
  /// In en, this message translates to:
  /// **'Total NAV'**
  String get aboutTotalNav;

  /// No description provided for @aboutOfferPrice.
  ///
  /// In en, this message translates to:
  /// **'Offer price'**
  String get aboutOfferPrice;

  /// No description provided for @aboutLivePrice.
  ///
  /// In en, this message translates to:
  /// **'Live price'**
  String get aboutLivePrice;

  /// No description provided for @aboutPriceBasis.
  ///
  /// In en, this message translates to:
  /// **'Price basis'**
  String get aboutPriceBasis;

  /// No description provided for @aboutLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated'**
  String get aboutLastUpdated;

  /// No description provided for @aboutPooledCashExplain.
  ///
  /// In en, this message translates to:
  /// **'Pooled cash is the money the SACCO holds from share purchases and operations.'**
  String get aboutPooledCashExplain;

  /// No description provided for @aboutOtherAssetsExplain.
  ///
  /// In en, this message translates to:
  /// **'Other net assets are what the SACCO owns minus what it owes, excluding pooled cash.'**
  String get aboutOtherAssetsExplain;

  /// No description provided for @aboutNavFormula.
  ///
  /// In en, this message translates to:
  /// **'Each share is worth pooled cash plus net other assets, divided by shares sold.'**
  String get aboutNavFormula;

  /// No description provided for @aboutBasisOfferExplain.
  ///
  /// In en, this message translates to:
  /// **'No shares have been sold yet, so the price is the offer price.'**
  String get aboutBasisOfferExplain;

  /// No description provided for @aboutBasisComputedExplain.
  ///
  /// In en, this message translates to:
  /// **'The price is calculated from total NAV divided by shares sold.'**
  String get aboutBasisComputedExplain;

  /// No description provided for @aboutDataNote.
  ///
  /// In en, this message translates to:
  /// **'Figures come live from the SACCO share ledger.'**
  String get aboutDataNote;

  /// No description provided for @tradeBuyShares.
  ///
  /// In en, this message translates to:
  /// **'Buy shares'**
  String get tradeBuyShares;

  /// No description provided for @tradeSellShares.
  ///
  /// In en, this message translates to:
  /// **'Sell shares'**
  String get tradeSellShares;

  /// No description provided for @tradeNewBuyRequest.
  ///
  /// In en, this message translates to:
  /// **'New buy request'**
  String get tradeNewBuyRequest;

  /// No description provided for @tradeNewSellRequest.
  ///
  /// In en, this message translates to:
  /// **'New sell request'**
  String get tradeNewSellRequest;

  /// No description provided for @tradeFinalPriceNote.
  ///
  /// In en, this message translates to:
  /// **'The final price is set at approval using the live share price.'**
  String get tradeFinalPriceNote;

  /// No description provided for @tradeEstimatedTotal.
  ///
  /// In en, this message translates to:
  /// **'Estimated total'**
  String get tradeEstimatedTotal;

  /// No description provided for @tradeLivePrice.
  ///
  /// In en, this message translates to:
  /// **'Live price'**
  String get tradeLivePrice;

  /// No description provided for @tradeAvailableToBuy.
  ///
  /// In en, this message translates to:
  /// **'Available to buy'**
  String get tradeAvailableToBuy;

  /// No description provided for @tradeSharesYouHold.
  ///
  /// In en, this message translates to:
  /// **'Shares you hold'**
  String get tradeSharesYouHold;

  /// No description provided for @tradeShares.
  ///
  /// In en, this message translates to:
  /// **'Shares'**
  String get tradeShares;

  /// No description provided for @tradeQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get tradeQuantity;

  /// No description provided for @tradeSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get tradeSendRequest;

  /// No description provided for @tradeRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent.'**
  String get tradeRequestSent;

  /// No description provided for @tradeRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send request.'**
  String get tradeRequestFailed;

  /// No description provided for @tradeMyRequests.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get tradeMyRequests;

  /// No description provided for @tradeNoRequests.
  ///
  /// In en, this message translates to:
  /// **'You have no share requests yet.'**
  String get tradeNoRequests;

  /// No description provided for @tradeOpenRequests.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get tradeOpenRequests;

  /// No description provided for @tradeInReviewRequests.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get tradeInReviewRequests;

  /// No description provided for @tradeCompletedRequests.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tradeCompletedRequests;

  /// No description provided for @tradeRejectedRequests.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get tradeRejectedRequests;

  /// No description provided for @tradeCancelledRequests.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get tradeCancelledRequests;

  /// No description provided for @tradeStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get tradeStatusOpen;

  /// No description provided for @tradeStatusInReview.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get tradeStatusInReview;

  /// No description provided for @tradeStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get tradeStatusApproved;

  /// No description provided for @tradeStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tradeStatusCompleted;

  /// No description provided for @tradeStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get tradeStatusRejected;

  /// No description provided for @tradeStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get tradeStatusCancelled;

  /// No description provided for @tradeStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get tradeStatusUnknown;

  /// No description provided for @tradeTypeBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get tradeTypeBuy;

  /// No description provided for @tradeTypeSell.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get tradeTypeSell;

  /// No description provided for @tradeStatusOpenBanner.
  ///
  /// In en, this message translates to:
  /// **'Waiting for SACCO staff to review this request.'**
  String get tradeStatusOpenBanner;

  /// No description provided for @tradeStatusInReviewBanner.
  ///
  /// In en, this message translates to:
  /// **'A staff member is reviewing this request.'**
  String get tradeStatusInReviewBanner;

  /// No description provided for @tradeStatusCompletedBanner.
  ///
  /// In en, this message translates to:
  /// **'Completed at the final approval price.'**
  String get tradeStatusCompletedBanner;

  /// No description provided for @tradeStatusRejectedBanner.
  ///
  /// In en, this message translates to:
  /// **'This request was rejected.'**
  String get tradeStatusRejectedBanner;

  /// No description provided for @tradeStatusCancelledBanner.
  ///
  /// In en, this message translates to:
  /// **'This request was cancelled.'**
  String get tradeStatusCancelledBanner;

  /// No description provided for @tradeCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get tradeCancelRequest;

  /// No description provided for @tradeCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel this request?'**
  String get tradeCancelConfirm;

  /// No description provided for @tradeCancelConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The request will be closed and cannot be reopened.'**
  String get tradeCancelConfirmBody;

  /// No description provided for @tradeCancelled.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled.'**
  String get tradeCancelled;

  /// No description provided for @tradeRejectionReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String tradeRejectionReason(String reason);

  /// No description provided for @tradeQuotedPrice.
  ///
  /// In en, this message translates to:
  /// **'Quoted price'**
  String get tradeQuotedPrice;

  /// No description provided for @tradeFinalPrice.
  ///
  /// In en, this message translates to:
  /// **'Final price'**
  String get tradeFinalPrice;

  /// No description provided for @tradeFinalAmount.
  ///
  /// In en, this message translates to:
  /// **'Final amount'**
  String get tradeFinalAmount;

  /// No description provided for @tradePaymentReference.
  ///
  /// In en, this message translates to:
  /// **'Payment reference'**
  String get tradePaymentReference;

  /// No description provided for @tradePaymentReferenceHint.
  ///
  /// In en, this message translates to:
  /// **'Bank or mobile money reference'**
  String get tradePaymentReferenceHint;

  /// No description provided for @tradePaymentReferenceRequired.
  ///
  /// In en, this message translates to:
  /// **'A payment reference is required for buy approvals.'**
  String get tradePaymentReferenceRequired;

  /// No description provided for @tradeSetPaymentReference.
  ///
  /// In en, this message translates to:
  /// **'Set payment reference'**
  String get tradeSetPaymentReference;

  /// No description provided for @tradePaymentReferenceSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment reference saved.'**
  String get tradePaymentReferenceSaved;

  /// No description provided for @tradeChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Request chat'**
  String get tradeChatTitle;

  /// No description provided for @tradeMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Write a message…'**
  String get tradeMessageHint;

  /// No description provided for @tradeSendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get tradeSendMessage;

  /// No description provided for @tradeAttachProof.
  ///
  /// In en, this message translates to:
  /// **'Attach payment proof'**
  String get tradeAttachProof;

  /// No description provided for @tradeAttachImage.
  ///
  /// In en, this message translates to:
  /// **'Attach image'**
  String get tradeAttachImage;

  /// No description provided for @tradeProofUploaded.
  ///
  /// In en, this message translates to:
  /// **'Proof attached.'**
  String get tradeProofUploaded;

  /// No description provided for @tradeAttachmentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Attachment unavailable'**
  String get tradeAttachmentUnavailable;

  /// No description provided for @tradeRequestClosed.
  ///
  /// In en, this message translates to:
  /// **'This request is closed. Chat is read-only.'**
  String get tradeRequestClosed;

  /// No description provided for @tradeNoMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Say hello or attach your payment proof.'**
  String get tradeNoMessages;

  /// No description provided for @tradeStaff.
  ///
  /// In en, this message translates to:
  /// **'SACCO staff'**
  String get tradeStaff;

  /// No description provided for @tradeMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get tradeMember;

  /// No description provided for @tradeUnread.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String tradeUnread(int count);

  /// No description provided for @tradeReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get tradeReceipt;

  /// No description provided for @tradeViewReceipt.
  ///
  /// In en, this message translates to:
  /// **'View receipt'**
  String get tradeViewReceipt;

  /// No description provided for @tradeDownloadReceipt.
  ///
  /// In en, this message translates to:
  /// **'Download receipt'**
  String get tradeDownloadReceipt;

  /// No description provided for @tradeReceiptSaved.
  ///
  /// In en, this message translates to:
  /// **'Receipt saved.'**
  String get tradeReceiptSaved;

  /// No description provided for @tradeReceiptDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the receipt.'**
  String get tradeReceiptDownloadFailed;

  /// No description provided for @tradeReceiptNumber.
  ///
  /// In en, this message translates to:
  /// **'Receipt number'**
  String get tradeReceiptNumber;

  /// No description provided for @tradeReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Share trade receipt'**
  String get tradeReceiptTitle;

  /// No description provided for @tradeReceiptCompletedAt.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tradeReceiptCompletedAt;

  /// No description provided for @tradeReceiptMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get tradeReceiptMember;

  /// No description provided for @tradeReceiptServedBy.
  ///
  /// In en, this message translates to:
  /// **'Processed by'**
  String get tradeReceiptServedBy;

  /// No description provided for @tradeReceiptShareLedger.
  ///
  /// In en, this message translates to:
  /// **'Share ledger entry'**
  String get tradeReceiptShareLedger;

  /// No description provided for @tradeReceiptCashLedger.
  ///
  /// In en, this message translates to:
  /// **'Cash ledger entry'**
  String get tradeReceiptCashLedger;

  /// No description provided for @tradeReceiptThankYou.
  ///
  /// In en, this message translates to:
  /// **'Thank you for trading with Maida SACCO.'**
  String get tradeReceiptThankYou;

  /// No description provided for @staffTradeRequestsTab.
  ///
  /// In en, this message translates to:
  /// **'Share requests'**
  String get staffTradeRequestsTab;

  /// No description provided for @staffTradeInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Share requests'**
  String get staffTradeInboxTitle;

  /// No description provided for @staffTradeFilterOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get staffTradeFilterOpen;

  /// No description provided for @staffTradeFilterInReview.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get staffTradeFilterInReview;

  /// No description provided for @staffTradeFilterMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get staffTradeFilterMine;

  /// No description provided for @staffTradeFilterCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get staffTradeFilterCompleted;

  /// No description provided for @staffTradeFilterRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get staffTradeFilterRejected;

  /// No description provided for @staffTradeFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get staffTradeFilterAll;

  /// No description provided for @staffTradeInboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No share requests in this filter.'**
  String get staffTradeInboxEmpty;

  /// No description provided for @staffTradeTake.
  ///
  /// In en, this message translates to:
  /// **'Take'**
  String get staffTradeTake;

  /// No description provided for @staffTradeTaken.
  ///
  /// In en, this message translates to:
  /// **'Request assigned to you.'**
  String get staffTradeTaken;

  /// No description provided for @staffTradeAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get staffTradeAssign;

  /// No description provided for @staffTradeAssignTitle.
  ///
  /// In en, this message translates to:
  /// **'Assign to staff'**
  String get staffTradeAssignTitle;

  /// No description provided for @staffTradeAssignNone.
  ///
  /// In en, this message translates to:
  /// **'No staff available.'**
  String get staffTradeAssignNone;

  /// No description provided for @staffTradeAssigned.
  ///
  /// In en, this message translates to:
  /// **'Request assigned.'**
  String get staffTradeAssigned;

  /// No description provided for @staffTradeApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get staffTradeApprove;

  /// No description provided for @staffTradeApproveTitle.
  ///
  /// In en, this message translates to:
  /// **'Approve share request'**
  String get staffTradeApproveTitle;

  /// No description provided for @staffTradeApproveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Approve {type} for {shares} shares at the live price?'**
  String staffTradeApproveConfirm(String type, int shares);

  /// No description provided for @staffTradeApproveBuyRefNote.
  ///
  /// In en, this message translates to:
  /// **'Enter the payment reference received for this purchase.'**
  String get staffTradeApproveBuyRefNote;

  /// No description provided for @staffTradeApproved.
  ///
  /// In en, this message translates to:
  /// **'Trade approved — receipt {receipt}.'**
  String staffTradeApproved(String receipt);

  /// No description provided for @staffTradeRejectTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject share request'**
  String get staffTradeRejectTitle;

  /// No description provided for @staffTradeRejectReason.
  ///
  /// In en, this message translates to:
  /// **'Rejection reason'**
  String get staffTradeRejectReason;

  /// No description provided for @staffTradeRejected.
  ///
  /// In en, this message translates to:
  /// **'Request rejected.'**
  String get staffTradeRejected;

  /// No description provided for @staffTradeConfirmApproval.
  ///
  /// In en, this message translates to:
  /// **'Second confirm'**
  String get staffTradeConfirmApproval;

  /// No description provided for @staffTradeConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Second confirmation recorded.'**
  String get staffTradeConfirmed;

  /// No description provided for @staffTradeApprovalLimit.
  ///
  /// In en, this message translates to:
  /// **'Approval limit'**
  String get staffTradeApprovalLimit;

  /// No description provided for @staffTradeApprovalLimitHint.
  ///
  /// In en, this message translates to:
  /// **'0 means no second confirmation is needed.'**
  String get staffTradeApprovalLimitHint;

  /// No description provided for @adminSettingShareMarketOpen.
  ///
  /// In en, this message translates to:
  /// **'Share market open'**
  String get adminSettingShareMarketOpen;

  /// No description provided for @adminSettingShareApprovalLimit.
  ///
  /// In en, this message translates to:
  /// **'Trade approval limit (ETB)'**
  String get adminSettingShareApprovalLimit;

  /// No description provided for @adminSettingShareMessageRateLimit.
  ///
  /// In en, this message translates to:
  /// **'Message rate limit (per 10 min)'**
  String get adminSettingShareMessageRateLimit;

  /// No description provided for @adminSettingSharePublicName.
  ///
  /// In en, this message translates to:
  /// **'Public share name'**
  String get adminSettingSharePublicName;

  /// No description provided for @adminSettingPriceUpdateHours.
  ///
  /// In en, this message translates to:
  /// **'Price update hours'**
  String get adminSettingPriceUpdateHours;

  /// No description provided for @adminSettingMarketOpenValue.
  ///
  /// In en, this message translates to:
  /// **'Open — members can trade'**
  String get adminSettingMarketOpenValue;

  /// No description provided for @adminSettingMarketOpenClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed — trading is paused'**
  String get adminSettingMarketOpenClosed;

  /// No description provided for @adminSettingUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get adminSettingUnlimited;

  /// No description provided for @adminSettingMessagesPer10Min.
  ///
  /// In en, this message translates to:
  /// **'{count} per 10 minutes'**
  String adminSettingMessagesPer10Min(int count);

  /// No description provided for @adminTradeSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Share trading'**
  String get adminTradeSettingsTitle;

  /// No description provided for @adminTradeSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Market switch, approval limits and chat controls'**
  String get adminTradeSettingsSubtitle;

  /// No description provided for @tradeReviewersTitle.
  ///
  /// In en, this message translates to:
  /// **'Trade reviewers'**
  String get tradeReviewersTitle;

  /// No description provided for @tradeReviewersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Admin and cashier can review. Grant other staff access here.'**
  String get tradeReviewersSubtitle;

  /// No description provided for @tradeReviewerGranted.
  ///
  /// In en, this message translates to:
  /// **'Reviewer access updated.'**
  String get tradeReviewerGranted;

  /// No description provided for @staffTradeOpenChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get staffTradeOpenChat;

  /// No description provided for @tradeEstimatedNote.
  ///
  /// In en, this message translates to:
  /// **'Estimate only — shares × live price'**
  String get tradeEstimatedNote;

  /// No description provided for @tradeAttachmentPreviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load image.'**
  String get tradeAttachmentPreviewFailed;

  /// No description provided for @tradeSellingLimitNote.
  ///
  /// In en, this message translates to:
  /// **'You can sell up to the shares you hold.'**
  String get tradeSellingLimitNote;

  /// No description provided for @tradeBuyingLimitNote.
  ///
  /// In en, this message translates to:
  /// **'You can buy up to the shares available.'**
  String get tradeBuyingLimitNote;

  /// No description provided for @tradeInsufficientShares.
  ///
  /// In en, this message translates to:
  /// **'You do not have enough shares.'**
  String get tradeInsufficientShares;

  /// No description provided for @tradeSelectReviewer.
  ///
  /// In en, this message translates to:
  /// **'Select a staff member'**
  String get tradeSelectReviewer;

  /// No description provided for @tradeNoReviewAccess.
  ///
  /// In en, this message translates to:
  /// **'You cannot review share requests.'**
  String get tradeNoReviewAccess;

  /// No description provided for @tradeReviewerOnlyAdmin.
  ///
  /// In en, this message translates to:
  /// **'Only admins can change trade reviewer access.'**
  String get tradeReviewerOnlyAdmin;

  /// No description provided for @shareMarketPreview.
  ///
  /// In en, this message translates to:
  /// **'7-day market'**
  String get shareMarketPreview;

  /// No description provided for @shareMarketOpenCta.
  ///
  /// In en, this message translates to:
  /// **'Open market'**
  String get shareMarketOpenCta;

  /// No description provided for @homeUnreadNotifications.
  ///
  /// In en, this message translates to:
  /// **'Unread notifications'**
  String get homeUnreadNotifications;

  /// No description provided for @tradeReviewers.
  ///
  /// In en, this message translates to:
  /// **'Reviewers'**
  String get tradeReviewers;

  /// No description provided for @tradeOpenChat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get tradeOpenChat;

  /// No description provided for @tradeActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Action failed.'**
  String get tradeActionFailed;

  /// No description provided for @tradeRequestNotFound.
  ///
  /// In en, this message translates to:
  /// **'Request not found.'**
  String get tradeRequestNotFound;

  /// No description provided for @tradeMessageEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write a message or attach an image.'**
  String get tradeMessageEmpty;

  /// No description provided for @tradeProofImage.
  ///
  /// In en, this message translates to:
  /// **'Payment proof'**
  String get tradeProofImage;

  /// No description provided for @marketClosedError.
  ///
  /// In en, this message translates to:
  /// **'Share trading is currently closed.'**
  String get marketClosedError;

  /// No description provided for @secondConfirmationError.
  ///
  /// In en, this message translates to:
  /// **'This approval needs a second staff confirmation.'**
  String get secondConfirmationError;

  /// No description provided for @insufficientHeldSharesError.
  ///
  /// In en, this message translates to:
  /// **'You do not have enough shares for this sale.'**
  String get insufficientHeldSharesError;

  /// No description provided for @aboutAuthorizedExplain.
  ///
  /// In en, this message translates to:
  /// **'The maximum number of shares the SACCO is authorised to issue.'**
  String get aboutAuthorizedExplain;

  /// No description provided for @aboutOfferedExplain.
  ///
  /// In en, this message translates to:
  /// **'The shares currently offered to members for purchase.'**
  String get aboutOfferedExplain;

  /// No description provided for @aboutSoldExplain.
  ///
  /// In en, this message translates to:
  /// **'The total number of shares sold to members.'**
  String get aboutSoldExplain;

  /// No description provided for @aboutCirculatingExplain.
  ///
  /// In en, this message translates to:
  /// **'Shares currently held by members.'**
  String get aboutCirculatingExplain;

  /// No description provided for @aboutAvailableExplain.
  ///
  /// In en, this message translates to:
  /// **'Offered shares that are still available to buy.'**
  String get aboutAvailableExplain;

  /// No description provided for @aboutLivePriceExplain.
  ///
  /// In en, this message translates to:
  /// **'The price each share is worth right now.'**
  String get aboutLivePriceExplain;

  /// No description provided for @aboutLastUpdateExplain.
  ///
  /// In en, this message translates to:
  /// **'When the share figures and price were last updated.'**
  String get aboutLastUpdateExplain;

  /// No description provided for @aboutOfferPriceExplain.
  ///
  /// In en, this message translates to:
  /// **'The price offered until shares are sold and NAV sets the price.'**
  String get aboutOfferPriceExplain;

  /// No description provided for @tradeType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get tradeType;

  /// No description provided for @adminSettingIntRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number between {min} and {max}.'**
  String adminSettingIntRange(int min, int max);

  /// No description provided for @adminSettingNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name between 1 and 80 characters.'**
  String get adminSettingNameRequired;

  /// No description provided for @adminShareAmountValueTitle.
  ///
  /// In en, this message translates to:
  /// **'Share amount & value'**
  String get adminShareAmountValueTitle;

  /// No description provided for @adminShareAmountValueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set total shares and their total value — updates price, charts and reports'**
  String get adminShareAmountValueSubtitle;

  /// No description provided for @shareAmountIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter the real share amount and its total value. The value per share is total value ÷ total shares and becomes the live share price shown on the dashboard, chart and reports.'**
  String get shareAmountIntro;

  /// No description provided for @shareAmountTotalShares.
  ///
  /// In en, this message translates to:
  /// **'Total shares'**
  String get shareAmountTotalShares;

  /// No description provided for @shareAmountTotalValue.
  ///
  /// In en, this message translates to:
  /// **'Total value (ETB)'**
  String get shareAmountTotalValue;

  /// No description provided for @shareAmountPricePreview.
  ///
  /// In en, this message translates to:
  /// **'Value per share'**
  String get shareAmountPricePreview;

  /// No description provided for @shareAmountEffectiveValue.
  ///
  /// In en, this message translates to:
  /// **'Effective total value'**
  String get shareAmountEffectiveValue;

  /// No description provided for @shareAmountHelp.
  ///
  /// In en, this message translates to:
  /// **'If shares are already sold, net other assets are adjusted so the live price matches your value per share. Total shares cannot be less than sold shares.'**
  String get shareAmountHelp;

  /// No description provided for @shareAmountValidationShares.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive whole number of shares.'**
  String get shareAmountValidationShares;

  /// No description provided for @shareAmountValidationValue.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive total value.'**
  String get shareAmountValidationValue;

  /// No description provided for @shareAmountReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Reason is required.'**
  String get shareAmountReasonRequired;

  /// No description provided for @shareAmountUpdated.
  ///
  /// In en, this message translates to:
  /// **'Share amount and value updated.'**
  String get shareAmountUpdated;

  /// No description provided for @shareAmountConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm share amount & value'**
  String get shareAmountConfirmTitle;

  /// No description provided for @shareAmountSave.
  ///
  /// In en, this message translates to:
  /// **'Save share amount & value'**
  String get shareAmountSave;

  /// No description provided for @shareAmountBelowSold.
  ///
  /// In en, this message translates to:
  /// **'Total shares cannot be less than sold shares.'**
  String get shareAmountBelowSold;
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
