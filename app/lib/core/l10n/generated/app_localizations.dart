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

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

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
  /// **'Request data deletion'**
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
  /// **'Staff dashboard'**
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
  /// **'Wrong email or password.'**
  String get invalidCredentialsError;

  /// No description provided for @emailNotConfirmedError.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your email before signing in.'**
  String get emailNotConfirmedError;

  /// No description provided for @captchaError.
  ///
  /// In en, this message translates to:
  /// **'Captcha verification failed. Please try again.'**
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

  /// No description provided for @addOffering.
  ///
  /// In en, this message translates to:
  /// **'Add offering'**
  String get addOffering;

  /// No description provided for @addStaff.
  ///
  /// In en, this message translates to:
  /// **'Add staff'**
  String get addStaff;

  /// No description provided for @adminModules.
  ///
  /// In en, this message translates to:
  /// **'Administration'**
  String get adminModules;

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You are all caught up'**
  String get allCaughtUp;

  /// No description provided for @allStatuses.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get allStatuses;

  /// No description provided for @allocateToPool.
  ///
  /// In en, this message translates to:
  /// **'Allocate to pool'**
  String get allocateToPool;

  /// No description provided for @allocated.
  ///
  /// In en, this message translates to:
  /// **'Allocated'**
  String get allocated;

  /// No description provided for @allowedRange.
  ///
  /// In en, this message translates to:
  /// **'Allowed range: {min}% - {max}%'**
  String allowedRange(String min, String max);

  /// No description provided for @announcementManagement.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get announcementManagement;

  /// No description provided for @announcementManagementSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Draft and publish member notices'**
  String get announcementManagementSubtitle;

  /// No description provided for @announcementSaved.
  ///
  /// In en, this message translates to:
  /// **'Announcement saved'**
  String get announcementSaved;

  /// No description provided for @announcementsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'News from your SACCO'**
  String get announcementsSubtitle;

  /// No description provided for @announcementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get announcementsTitle;

  /// No description provided for @approvalsDecided.
  ///
  /// In en, this message translates to:
  /// **'Approvals decided'**
  String get approvalsDecided;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @approvePolicy.
  ///
  /// In en, this message translates to:
  /// **'Approve policy'**
  String get approvePolicy;

  /// No description provided for @archiveAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archiveAnnouncement;

  /// No description provided for @archiveCourse.
  ///
  /// In en, this message translates to:
  /// **'Archive course'**
  String get archiveCourse;

  /// No description provided for @assignDuty.
  ///
  /// In en, this message translates to:
  /// **'Assign duty'**
  String get assignDuty;

  /// No description provided for @audience.
  ///
  /// In en, this message translates to:
  /// **'Audience'**
  String get audience;

  /// No description provided for @audienceAll.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get audienceAll;

  /// No description provided for @audienceMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get audienceMembers;

  /// No description provided for @audienceStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get audienceStaff;

  /// No description provided for @auditActions.
  ///
  /// In en, this message translates to:
  /// **'Audit actions'**
  String get auditActions;

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignIn;

  /// No description provided for @bodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get bodyLabel;

  /// No description provided for @capacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get capacity;

  /// No description provided for @certificateIssued.
  ///
  /// In en, this message translates to:
  /// **'Certificate issued'**
  String get certificateIssued;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @completeCourse.
  ///
  /// In en, this message translates to:
  /// **'Course completed'**
  String get completeCourse;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @courseApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied to course'**
  String get courseApplied;

  /// No description provided for @courseApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get courseApply;

  /// No description provided for @courseCatalog.
  ///
  /// In en, this message translates to:
  /// **'Course catalog'**
  String get courseCatalog;

  /// No description provided for @courseCategoryCooperative.
  ///
  /// In en, this message translates to:
  /// **'Cooperative'**
  String get courseCategoryCooperative;

  /// No description provided for @courseCategoryEntrepreneurship.
  ///
  /// In en, this message translates to:
  /// **'Entrepreneurship'**
  String get courseCategoryEntrepreneurship;

  /// No description provided for @courseCategoryFinancial.
  ///
  /// In en, this message translates to:
  /// **'Financial literacy'**
  String get courseCategoryFinancial;

  /// No description provided for @courseCategoryGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get courseCategoryGeneral;

  /// No description provided for @courseCertificate.
  ///
  /// In en, this message translates to:
  /// **'Certificate {code}'**
  String courseCertificate(String code);

  /// No description provided for @courseCode.
  ///
  /// In en, this message translates to:
  /// **'Course code'**
  String get courseCode;

  /// No description provided for @courseDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get courseDescription;

  /// No description provided for @courseFull.
  ///
  /// In en, this message translates to:
  /// **'Course full'**
  String get courseFull;

  /// No description provided for @courseManagement.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get courseManagement;

  /// No description provided for @courseManagementSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage courses, offerings and enrollments'**
  String get courseManagementSubtitle;

  /// No description provided for @courseSaved.
  ///
  /// In en, this message translates to:
  /// **'Course saved'**
  String get courseSaved;

  /// No description provided for @courseSeats.
  ///
  /// In en, this message translates to:
  /// **'{taken}/{capacity} seats'**
  String courseSeats(int taken, int capacity);

  /// No description provided for @courseStatusApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied'**
  String get courseStatusApplied;

  /// No description provided for @courseStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get courseStatusApproved;

  /// No description provided for @courseStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get courseStatusCompleted;

  /// No description provided for @courseStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get courseStatusRejected;

  /// No description provided for @courseStatusWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get courseStatusWithdrawn;

  /// No description provided for @courseSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get courseSummary;

  /// No description provided for @courseTitle.
  ///
  /// In en, this message translates to:
  /// **'Course title'**
  String get courseTitle;

  /// No description provided for @courseTitleAm.
  ///
  /// In en, this message translates to:
  /// **'Title (Amharic)'**
  String get courseTitleAm;

  /// No description provided for @courseTitleOm.
  ///
  /// In en, this message translates to:
  /// **'Title (Oromo)'**
  String get courseTitleOm;

  /// No description provided for @courseWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw application'**
  String get courseWithdraw;

  /// No description provided for @courseWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Application withdrawn'**
  String get courseWithdrawn;

  /// No description provided for @coursesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Learn and grow with your cooperative'**
  String get coursesSubtitle;

  /// No description provided for @coursesTitle.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get coursesTitle;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @currentDuties.
  ///
  /// In en, this message translates to:
  /// **'Current duties'**
  String get currentDuties;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @deactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get deactivate;

  /// No description provided for @deactivateStaff.
  ///
  /// In en, this message translates to:
  /// **'Deactivate staff'**
  String get deactivateStaff;

  /// No description provided for @deactivateStaffBody.
  ///
  /// In en, this message translates to:
  /// **'This removes all staff roles. Continue?'**
  String get deactivateStaffBody;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get endDate;

  /// No description provided for @enrollments.
  ///
  /// In en, this message translates to:
  /// **'Enrollments'**
  String get enrollments;

  /// No description provided for @enrollmentsDecided.
  ///
  /// In en, this message translates to:
  /// **'Enrollments decided'**
  String get enrollmentsDecided;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @fromPool.
  ///
  /// In en, this message translates to:
  /// **'From pool'**
  String get fromPool;

  /// No description provided for @kycAddDocument.
  ///
  /// In en, this message translates to:
  /// **'Add document'**
  String get kycAddDocument;

  /// No description provided for @kycApproved.
  ///
  /// In en, this message translates to:
  /// **'KYC approved'**
  String get kycApproved;

  /// No description provided for @kycApprovedLabel.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get kycApprovedLabel;

  /// No description provided for @kycChooseType.
  ///
  /// In en, this message translates to:
  /// **'Choose document type'**
  String get kycChooseType;

  /// No description provided for @kycDrivingLicense.
  ///
  /// In en, this message translates to:
  /// **'Driving licence'**
  String get kycDrivingLicense;

  /// No description provided for @kycIdentityApproved.
  ///
  /// In en, this message translates to:
  /// **'Identity verified'**
  String get kycIdentityApproved;

  /// No description provided for @kycIdentityRequired.
  ///
  /// In en, this message translates to:
  /// **'Verify your identity to use member services'**
  String get kycIdentityRequired;

  /// No description provided for @kycKebeleId.
  ///
  /// In en, this message translates to:
  /// **'Kebele ID'**
  String get kycKebeleId;

  /// No description provided for @kycNoDocuments.
  ///
  /// In en, this message translates to:
  /// **'No documents submitted yet'**
  String get kycNoDocuments;

  /// No description provided for @kycOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get kycOther;

  /// No description provided for @kycPassport.
  ///
  /// In en, this message translates to:
  /// **'Passport'**
  String get kycPassport;

  /// No description provided for @kycPending.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get kycPending;

  /// No description provided for @kycPendingUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload a document to continue'**
  String get kycPendingUpload;

  /// No description provided for @kycProofOfAddress.
  ///
  /// In en, this message translates to:
  /// **'Proof of address'**
  String get kycProofOfAddress;

  /// No description provided for @kycQueueEmpty.
  ///
  /// In en, this message translates to:
  /// **'No documents to review'**
  String get kycQueueEmpty;

  /// No description provided for @kycRejected.
  ///
  /// In en, this message translates to:
  /// **'KYC rejected'**
  String get kycRejected;

  /// No description provided for @kycResubmit.
  ///
  /// In en, this message translates to:
  /// **'Resubmit'**
  String get kycResubmit;

  /// No description provided for @kycReviewed.
  ///
  /// In en, this message translates to:
  /// **'KYC reviewed'**
  String get kycReviewed;

  /// No description provided for @kycReviews.
  ///
  /// In en, this message translates to:
  /// **'KYC reviews'**
  String get kycReviews;

  /// No description provided for @kycReviewsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review member identity documents'**
  String get kycReviewsSubtitle;

  /// No description provided for @kycSavedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved offline. It will sync when you are back online.'**
  String get kycSavedOffline;

  /// No description provided for @kycSelfie.
  ///
  /// In en, this message translates to:
  /// **'Selfie'**
  String get kycSelfie;

  /// No description provided for @kycSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upload one document to verify your identity'**
  String get kycSubtitle;

  /// No description provided for @kycSuperseded.
  ///
  /// In en, this message translates to:
  /// **'Superseded'**
  String get kycSuperseded;

  /// No description provided for @kycTitle.
  ///
  /// In en, this message translates to:
  /// **'Identity verification'**
  String get kycTitle;

  /// No description provided for @kycTurnaround.
  ///
  /// In en, this message translates to:
  /// **'Reviews are usually completed within two working days'**
  String get kycTurnaround;

  /// No description provided for @kycUploaded.
  ///
  /// In en, this message translates to:
  /// **'Document uploaded'**
  String get kycUploaded;

  /// No description provided for @lastActive.
  ///
  /// In en, this message translates to:
  /// **'Last active'**
  String get lastActive;

  /// No description provided for @liquidityPools.
  ///
  /// In en, this message translates to:
  /// **'Liquidity pools'**
  String get liquidityPools;

  /// No description provided for @liquidityPoolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allocate pooled cash and set reserve limits'**
  String get liquidityPoolsSubtitle;

  /// No description provided for @loginWithOtpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a one-time code sent to your phone'**
  String get loginWithOtpSubtitle;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @memberServices.
  ///
  /// In en, this message translates to:
  /// **'Member services'**
  String get memberServices;

  /// No description provided for @membersReviewed.
  ///
  /// In en, this message translates to:
  /// **'Members reviewed'**
  String get membersReviewed;

  /// No description provided for @minReserve.
  ///
  /// In en, this message translates to:
  /// **'Minimum reserve'**
  String get minReserve;

  /// No description provided for @minReservePct.
  ///
  /// In en, this message translates to:
  /// **'Minimum reserve (%)'**
  String get minReservePct;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @myCourses.
  ///
  /// In en, this message translates to:
  /// **'My courses'**
  String get myCourses;

  /// No description provided for @newAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'New announcement'**
  String get newAnnouncement;

  /// No description provided for @newCourse.
  ///
  /// In en, this message translates to:
  /// **'New course'**
  String get newCourse;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @noAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'No announcements yet'**
  String get noAnnouncements;

  /// No description provided for @noCourseOfferings.
  ///
  /// In en, this message translates to:
  /// **'No course offerings'**
  String get noCourseOfferings;

  /// No description provided for @noCourses.
  ///
  /// In en, this message translates to:
  /// **'No courses yet'**
  String get noCourses;

  /// No description provided for @noDuties.
  ///
  /// In en, this message translates to:
  /// **'No active duties'**
  String get noDuties;

  /// No description provided for @noEnrollments.
  ///
  /// In en, this message translates to:
  /// **'No enrollments'**
  String get noEnrollments;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get noNotifications;

  /// No description provided for @noPolicies.
  ///
  /// In en, this message translates to:
  /// **'No pool policies yet'**
  String get noPolicies;

  /// No description provided for @noStaff.
  ///
  /// In en, this message translates to:
  /// **'No staff members'**
  String get noStaff;

  /// No description provided for @notificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stay up to date with your SACCO'**
  String get notificationsSubtitle;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @offeringSaved.
  ///
  /// In en, this message translates to:
  /// **'Offering saved'**
  String get offeringSaved;

  /// No description provided for @offeringTitle.
  ///
  /// In en, this message translates to:
  /// **'Offering title'**
  String get offeringTitle;

  /// No description provided for @otpLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a code'**
  String get otpLoginTitle;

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

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChanged;

  /// No description provided for @passwordMinHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordMinHint;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordMismatch;

  /// No description provided for @passwordResetSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password reset. Sign in with your new password.'**
  String get passwordResetSuccess;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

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
  /// **'Policy decision recorded'**
  String get policyDecided;

  /// No description provided for @policyProposed.
  ///
  /// In en, this message translates to:
  /// **'Policy proposed'**
  String get policyProposed;

  /// No description provided for @policyVersion.
  ///
  /// In en, this message translates to:
  /// **'Policy version'**
  String get policyVersion;

  /// No description provided for @pool.
  ///
  /// In en, this message translates to:
  /// **'Pool'**
  String get pool;

  /// No description provided for @poolAllocated.
  ///
  /// In en, this message translates to:
  /// **'Pool allocated'**
  String get poolAllocated;

  /// No description provided for @poolBalances.
  ///
  /// In en, this message translates to:
  /// **'Pool balances'**
  String get poolBalances;

  /// No description provided for @poolTransferred.
  ///
  /// In en, this message translates to:
  /// **'Cash moved between pools'**
  String get poolTransferred;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @proposePolicy.
  ///
  /// In en, this message translates to:
  /// **'Propose policy'**
  String get proposePolicy;

  /// No description provided for @publishAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Publish announcement'**
  String get publishAnnouncement;

  /// No description provided for @publishCourse.
  ///
  /// In en, this message translates to:
  /// **'Publish course'**
  String get publishCourse;

  /// No description provided for @rejectDocument.
  ///
  /// In en, this message translates to:
  /// **'Reject document'**
  String get rejectDocument;

  /// No description provided for @rejectPolicy.
  ///
  /// In en, this message translates to:
  /// **'Reject policy'**
  String get rejectPolicy;

  /// No description provided for @reserveBreached.
  ///
  /// In en, this message translates to:
  /// **'Minimum reserve breached'**
  String get reserveBreached;

  /// No description provided for @reserveHealthy.
  ///
  /// In en, this message translates to:
  /// **'Reserve healthy'**
  String get reserveHealthy;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get resetPasswordTitle;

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

  /// No description provided for @sendResetOtp.
  ///
  /// In en, this message translates to:
  /// **'Send reset code'**
  String get sendResetOtp;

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

  /// No description provided for @shareRequestsDecided.
  ///
  /// In en, this message translates to:
  /// **'Share requests decided'**
  String get shareRequestsDecided;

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

  /// No description provided for @staffCreated.
  ///
  /// In en, this message translates to:
  /// **'Staff account created'**
  String get staffCreated;

  /// No description provided for @staffDeactivated.
  ///
  /// In en, this message translates to:
  /// **'Staff deactivated'**
  String get staffDeactivated;

  /// No description provided for @staffManagement.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staffManagement;

  /// No description provided for @staffManagementSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create staff accounts and assign duties'**
  String get staffManagementSubtitle;

  /// No description provided for @staffPerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get staffPerformance;

  /// No description provided for @staffPerformanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Activity across reviews, approvals and enrollments'**
  String get staffPerformanceSubtitle;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get startDate;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get statusArchived;

  /// No description provided for @statusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get statusDraft;

  /// No description provided for @statusPendingApproval.
  ///
  /// In en, this message translates to:
  /// **'Pending approval'**
  String get statusPendingApproval;

  /// No description provided for @statusPublished.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get statusPublished;

  /// No description provided for @statusSuperseded.
  ///
  /// In en, this message translates to:
  /// **'Superseded'**
  String get statusSuperseded;

  /// No description provided for @titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleLabel;

  /// No description provided for @toPool.
  ///
  /// In en, this message translates to:
  /// **'To pool'**
  String get toPool;

  /// No description provided for @transferBetweenPools.
  ///
  /// In en, this message translates to:
  /// **'Transfer between pools'**
  String get transferBetweenPools;

  /// No description provided for @unallocated.
  ///
  /// In en, this message translates to:
  /// **'Unallocated'**
  String get unallocated;

  /// No description provided for @unreadNotifications.
  ///
  /// In en, this message translates to:
  /// **'{count} unread notifications'**
  String unreadNotifications(int count);

  /// No description provided for @useOtpInstead.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a one-time code'**
  String get useOtpInstead;

  /// No description provided for @viewDocument.
  ///
  /// In en, this message translates to:
  /// **'View document'**
  String get viewDocument;

  /// No description provided for @kycNationalId.
  ///
  /// In en, this message translates to:
  /// **'National ID'**
  String get kycNationalId;

  /// No description provided for @disburse.
  ///
  /// In en, this message translates to:
  /// **'Request disbursement'**
  String get disburse;

  /// No description provided for @disbursementRequested.
  ///
  /// In en, this message translates to:
  /// **'Disbursement request submitted for approval'**
  String get disbursementRequested;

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

  /// No description provided for @annualResults.
  ///
  /// In en, this message translates to:
  /// **'Annual results'**
  String get annualResults;

  /// No description provided for @annualResultsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Record audited results and approve the share valuation'**
  String get annualResultsSubtitle;

  /// No description provided for @recordAnnualResults.
  ///
  /// In en, this message translates to:
  /// **'Record audited results'**
  String get recordAnnualResults;

  /// No description provided for @annualResultsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No annual results yet'**
  String get annualResultsEmpty;

  /// No description provided for @annualResultsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Approved audited results will appear here and update the member share value.'**
  String get annualResultsEmptyBody;

  /// No description provided for @fiscalYear.
  ///
  /// In en, this message translates to:
  /// **'Fiscal year'**
  String get fiscalYear;

  /// No description provided for @fiscalYearEnd.
  ///
  /// In en, this message translates to:
  /// **'Year end'**
  String get fiscalYearEnd;

  /// No description provided for @auditedNetProfit.
  ///
  /// In en, this message translates to:
  /// **'Audited net surplus / profit'**
  String get auditedNetProfit;

  /// No description provided for @totalAssets.
  ///
  /// In en, this message translates to:
  /// **'Total assets'**
  String get totalAssets;

  /// No description provided for @totalLiabilities.
  ///
  /// In en, this message translates to:
  /// **'Total liabilities'**
  String get totalLiabilities;

  /// No description provided for @memberSavings.
  ///
  /// In en, this message translates to:
  /// **'Member savings (liability)'**
  String get memberSavings;

  /// No description provided for @totalSharesAtYearEnd.
  ///
  /// In en, this message translates to:
  /// **'Total shares at year end'**
  String get totalSharesAtYearEnd;

  /// No description provided for @soldSharesAtYearEnd.
  ///
  /// In en, this message translates to:
  /// **'Sold shares at year end'**
  String get soldSharesAtYearEnd;

  /// No description provided for @auditReportRef.
  ///
  /// In en, this message translates to:
  /// **'Audit report reference'**
  String get auditReportRef;

  /// No description provided for @auditReportRefHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. AUD-2025-01'**
  String get auditReportRefHint;

  /// No description provided for @submitAnnualResults.
  ///
  /// In en, this message translates to:
  /// **'Submit for approval'**
  String get submitAnnualResults;

  /// No description provided for @annualResultsSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Annual results submitted for approval.'**
  String get annualResultsSubmitted;

  /// No description provided for @annualResultsApproved.
  ///
  /// In en, this message translates to:
  /// **'Annual results approved. Share value updated when VPS is positive.'**
  String get annualResultsApproved;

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

  /// No description provided for @approveAnnualResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Fiscal year {year}. If VPS is positive, the current share value will be updated automatically. The offer price will not change.'**
  String approveAnnualResultsBody(int year);

  /// No description provided for @annualResultStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get annualResultStatusDraft;

  /// No description provided for @annualResultStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending approval'**
  String get annualResultStatusPending;

  /// No description provided for @annualResultStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get annualResultStatusApproved;

  /// No description provided for @annualResultStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get annualResultStatusRejected;

  /// No description provided for @annualResultApprovedOn.
  ///
  /// In en, this message translates to:
  /// **'Approved {date}'**
  String annualResultApprovedOn(String date);

  /// No description provided for @annualResultAwaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Awaiting second approval'**
  String get annualResultAwaitingApproval;

  /// No description provided for @cannotApproveOwnResult.
  ///
  /// In en, this message translates to:
  /// **'Another board or control committee member must approve this result.'**
  String get cannotApproveOwnResult;

  /// No description provided for @auditedShareValue.
  ///
  /// In en, this message translates to:
  /// **'Audited share value'**
  String get auditedShareValue;

  /// No description provided for @auditedVps.
  ///
  /// In en, this message translates to:
  /// **'VPS (net assets per share)'**
  String get auditedVps;

  /// No description provided for @auditedEps.
  ///
  /// In en, this message translates to:
  /// **'EPS (profit per share)'**
  String get auditedEps;

  /// No description provided for @auditedNetAssets.
  ///
  /// In en, this message translates to:
  /// **'Net assets'**
  String get auditedNetAssets;

  /// No description provided for @auditedAsOf.
  ///
  /// In en, this message translates to:
  /// **'Audited, as of {date}'**
  String auditedAsOf(String date);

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
  /// **'Offline: audited values may be out of date.'**
  String get valuationOffline;

  /// No description provided for @shareBasis.
  ///
  /// In en, this message translates to:
  /// **'Share basis'**
  String get shareBasis;

  /// No description provided for @shareBasisAuthorized.
  ///
  /// In en, this message translates to:
  /// **'Authorized shares'**
  String get shareBasisAuthorized;

  /// No description provided for @shareBasisSold.
  ///
  /// In en, this message translates to:
  /// **'Sold shares'**
  String get shareBasisSold;

  /// No description provided for @invalidInteger.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number.'**
  String get invalidInteger;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get invalidNumber;

  /// No description provided for @mustBeNonNegative.
  ///
  /// In en, this message translates to:
  /// **'Must be zero or more.'**
  String get mustBeNonNegative;

  /// No description provided for @savingsExceedLiabilities.
  ///
  /// In en, this message translates to:
  /// **'Member savings cannot exceed total liabilities.'**
  String get savingsExceedLiabilities;

  /// No description provided for @fiscalYearEndNote.
  ///
  /// In en, this message translates to:
  /// **'The year-end label comes from the office setting (currently Sene 30).'**
  String get fiscalYearEndNote;

  /// Admin settings
  ///
  /// In en, this message translates to:
  /// **'Admin settings'**
  String get adminSettings;

  /// Manage approval thresholds and required KYC types
  ///
  /// In en, this message translates to:
  /// **'Manage approval thresholds and required KYC types'**
  String get adminSettingsSubtitle;

  /// Review the immutable action trail
  ///
  /// In en, this message translates to:
  /// **'Review the immutable action trail'**
  String get auditLogSubtitle;

  /// Cash approval threshold (ETB)
  ///
  /// In en, this message translates to:
  /// **'Cash approval threshold (ETB)'**
  String get adminSettingApprovalThreshold;

  /// Rejected ID retention (days)
  ///
  /// In en, this message translates to:
  /// **'Rejected ID retention (days)'**
  String get adminSettingIdRetention;

  /// Required KYC identity types
  ///
  /// In en, this message translates to:
  /// **'Required KYC identity types'**
  String get adminSettingKycTypes;

  /// Setting saved.
  ///
  /// In en, this message translates to:
  /// **'Setting saved.'**
  String get adminSettingSaved;

  /// Enter a valid setting value.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid setting value.'**
  String get adminSettingInvalid;

  /// Select at least one identity type.
  ///
  /// In en, this message translates to:
  /// **'Select at least one identity type.'**
  String get adminSettingAtLeastOneKyc;

  /// Enter 1 to 3650 days.
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 3650 days.'**
  String get adminSettingRetentionRange;

  /// No description provided for @needsChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Fix your documents'**
  String get needsChangesTitle;

  /// No description provided for @needsChangesBody.
  ///
  /// In en, this message translates to:
  /// **'Your registration needs changes. Please review the staff feedback and resubmit the requested document(s).'**
  String get needsChangesBody;

  /// No description provided for @fixDocumentsAction.
  ///
  /// In en, this message translates to:
  /// **'Review and resubmit'**
  String get fixDocumentsAction;

  /// No description provided for @statusNeedsChanges.
  ///
  /// In en, this message translates to:
  /// **'Needs changes'**
  String get statusNeedsChanges;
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
