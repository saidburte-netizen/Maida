// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Maida SACCO';

  @override
  String get slogan => 'Save together. Grow together.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get getStarted => 'Get started';

  @override
  String get skip => 'Skip';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get done => 'Done';

  @override
  String get languageTitle => 'Choose your language';

  @override
  String get languageSubtitle => 'You can change this later in Settings.';

  @override
  String get english => 'English';

  @override
  String get amharic => 'አማርኛ';

  @override
  String get oromo => 'Afaan Oromoo';

  @override
  String get onboardingTitle1 => 'A SACCO is your cooperative';

  @override
  String get onboardingBody1 =>
      'Members pool savings and finance each other interest-free, with transparent books and shared ownership.';

  @override
  String get onboardingTitle2 => 'Shares build shared value';

  @override
  String get onboardingBody2 =>
      'Each share represents your stake. The current share value is calculated from pooled cash and other net assets.';

  @override
  String get onboardingTitle3 => 'Interest-free by design';

  @override
  String get onboardingBody3 =>
      'Maida SACCO finances members without interest. Save together, grow together.';

  @override
  String get register => 'Register';

  @override
  String get login => 'Log in';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get createAccount => 'Create an account';

  @override
  String get alreadyMember => 'Already a member?';

  @override
  String get noAccount => 'New to Maida SACCO?';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get phoneHint => '+251 9XXXXXXXX or +251 7XXXXXXXX';

  @override
  String get profileTitle => 'Complete your profile';

  @override
  String get registrationStepPersonal => 'Personal details';

  @override
  String get registrationStepAddress => 'Address and work';

  @override
  String get registrationStepIdentity => 'Identity documents';

  @override
  String get registrationStepReview => 'Review details';

  @override
  String get fullName => 'Full name';

  @override
  String get emailOptional => 'Email (optional)';

  @override
  String get town => 'Kebele / Town';

  @override
  String get occupation => 'Occupation';

  @override
  String get referrerMemberNo => 'Referrer member number (optional)';

  @override
  String get memberNoLabel => 'Member number';

  @override
  String get emailLabel => 'Email';

  @override
  String get townLabel => 'Town';

  @override
  String get occupationLabel => 'Occupation';

  @override
  String get requiredField => 'This field is required.';

  @override
  String get invalidPhone => 'Use +251 9XXXXXXXX or +251 7XXXXXXXX.';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get invalidMemberNo => 'Use format MD-000001.';

  @override
  String get positiveNumber => 'Enter a positive whole number.';

  @override
  String get invalidAmount => 'Enter a valid amount.';

  @override
  String get idPhotoTitle => 'Identity document';

  @override
  String get dateOfBirth => 'Date of birth';

  @override
  String get dateOfBirthRequired => 'Enter your date of birth.';

  @override
  String get gender => 'Gender';

  @override
  String get genderFemale => 'Female';

  @override
  String get genderMale => 'Male';

  @override
  String get genderOther => 'Other';

  @override
  String get genderPreferNotToSay => 'Prefer not to say';

  @override
  String get region => 'Region';

  @override
  String get zone => 'Zone';

  @override
  String get woreda => 'Woreda';

  @override
  String get kebeleOptional => 'Kebele (optional)';

  @override
  String get idType => 'ID type';

  @override
  String get idTypeFayida => 'Fayida / National ID';

  @override
  String get idTypeKebele => 'Kebele ID';

  @override
  String get idTypePassport => 'Passport';

  @override
  String get idTypeDriversLicense => 'Driving licence';

  @override
  String get idNumber => 'ID number';

  @override
  String get idFront => 'ID front';

  @override
  String get idBack => 'ID back';

  @override
  String get idPhotosRequired =>
      'Add photos of both the front and back of your ID.';

  @override
  String get livenessUnavailableTitle => 'Live identity check unavailable';

  @override
  String get livenessUnavailableBody =>
      'Registration cannot be submitted until live selfie verification is available. Your draft and ID photos can be saved securely.';

  @override
  String get saveKycDraft => 'Save registration draft';

  @override
  String get kycDraftSaved =>
      'Registration draft and ID photos saved securely.';

  @override
  String get kycStatusUnavailable =>
      'No KYC submission status is available yet.';

  @override
  String get kycDocumentUploaded => 'Previously uploaded securely';

  @override
  String get chooseCamera => 'Take photo';

  @override
  String get chooseGallery => 'Choose from gallery';

  @override
  String get uploadId => 'Upload ID photo';

  @override
  String get idPhotoRequired => 'Upload an identity document photo.';

  @override
  String get photoTooLarge =>
      'The selected photo is still too large. Choose a smaller image.';

  @override
  String get photoCompressionFailed =>
      'Could not prepare the photo. Try another image.';

  @override
  String get consent =>
      'I confirm the information is accurate and I agree to the SACCO terms.';

  @override
  String get consentRequired => 'You must confirm the consent statement.';

  @override
  String get submit => 'Submit';

  @override
  String get underReviewTitle => 'Under review';

  @override
  String get underReviewBody =>
      'Your registration is complete. Our team is reviewing your identity document. You will be able to use member features after verification.';

  @override
  String get refreshStatus => 'Refresh status';

  @override
  String get accountRejected =>
      'Your registration was rejected. Please contact the SACCO office.';

  @override
  String get accountSuspended =>
      'Your account is suspended. Please contact the SACCO office.';

  @override
  String get statusUnknown => 'Account status unavailable.';

  @override
  String get currentShareValue => 'Current share value';

  @override
  String get soldShares => 'Sold shares';

  @override
  String get remainingShares => 'Remaining shares';

  @override
  String get pooledCash => 'Pooled cash';

  @override
  String get offerPrice => 'Offer price';

  @override
  String asOf(String time) {
    return 'As of $time (Addis time)';
  }

  @override
  String get updatedJustNow => 'Updated just now';

  @override
  String staleBadge(String time) {
    return 'Saved value from $time';
  }

  @override
  String offlineStale(String time) {
    return 'Offline: showing saved value from $time';
  }

  @override
  String get refresh => 'Refresh';

  @override
  String get shareHistory => 'Share value history';

  @override
  String get shareValueHelp =>
      'Current value is pooled cash plus net other assets, divided by sold shares. It equals the offer price when no shares are sold.';

  @override
  String get myShares => 'My shares';

  @override
  String get mySharesCard => 'Your shares';

  @override
  String get sharesHeld => 'Shares held';

  @override
  String get currentValue => 'Current value';

  @override
  String get noHoldings => 'No shares recorded yet.';

  @override
  String get requestBuyShares => 'Request to buy shares';

  @override
  String get sharesToBuy => 'Shares to buy';

  @override
  String get total => 'Total';

  @override
  String remainingAvailable(int count) {
    return '$count shares available';
  }

  @override
  String get submitRequest => 'Submit request';

  @override
  String get myRequests => 'My requests';

  @override
  String get noRequests => 'No requests yet.';

  @override
  String get transactions => 'Transactions';

  @override
  String get noTransactions => 'No transactions yet.';

  @override
  String get loadMore => 'Load more';

  @override
  String get requestSubmitted => 'Purchase request submitted.';

  @override
  String get purchaseConfirmed => 'Purchase confirmed.';

  @override
  String get requestStatusPending => 'Pending';

  @override
  String get requestStatusConfirmed => 'Confirmed';

  @override
  String get requestStatusRejected => 'Rejected';

  @override
  String get requestStatusCancelled => 'Cancelled';

  @override
  String get requestStatusExpired => 'Expired';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get profile => 'Profile';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get saveProfile => 'Save profile';

  @override
  String get profileSaved => 'Profile updated.';

  @override
  String get changePassword => 'Change password';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmPassword => 'Confirm new password';

  @override
  String get passwordChanged => 'Password changed.';

  @override
  String get passwordMismatch => 'Passwords do not match.';

  @override
  String get passwordTooShort => 'Password must be at least 8 characters.';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirm => 'Log out?';

  @override
  String get confirmLogoutBody =>
      'Your cached data will be cleared from this device.';

  @override
  String get cancel => 'Cancel';

  @override
  String get requestDataDeletion => 'Delete my account';

  @override
  String get dataDeletionUnavailable =>
      'Data deletion requests are not yet available in the backend contract. Please contact the SACCO office.';

  @override
  String get dataDeletionBody =>
      'A data deletion request asks the SACCO to remove your personal data where legally permitted.';

  @override
  String get dataDeletionRetained =>
      'Your profile details and ID photo will be removed where permitted. Financial and audit records may be retained when required for accounting or legal purposes.';

  @override
  String get accountDeletionConfirm => 'Submit account deletion request?';

  @override
  String get accountDeletionSubmitted =>
      'Your account deletion request was submitted.';

  @override
  String get accountDeletionStatus => 'Account deletion status';

  @override
  String get accountDeletionNoRequests =>
      'You have no account deletion requests.';

  @override
  String get deletionStatusPending => 'Pending review';

  @override
  String get deletionStatusProcessing => 'Processing';

  @override
  String get deletionStatusCompleted => 'Completed';

  @override
  String get deletionStatusRejected => 'Rejected';

  @override
  String get accountDeletionQueue => 'Account deletion requests';

  @override
  String get processDeletionRequest => 'Start processing';

  @override
  String get completeDeletionRequest => 'Mark completed';

  @override
  String get accountDeletionStaffInfo =>
      'Mark completed only after the required personal data has been removed. Keep financial and audit records required for accounting.';

  @override
  String get confirmDeletionReview =>
      'Confirm this account deletion request review.';

  @override
  String get deletionUpdated => 'Account deletion request updated.';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get accountDeletionPage => 'Account deletion information';

  @override
  String get policyLinkUnavailable => 'This policy link is not configured.';

  @override
  String get supportNotConfigured => 'Support contact is not configured.';

  @override
  String get linkOpenFailed => 'Could not open this link.';

  @override
  String get aboutApp => 'About Maida SACCO';

  @override
  String get appInfoUnavailable => 'App version is unavailable.';

  @override
  String get contactSupport => 'Contact support';

  @override
  String get loggedOut => 'Logged out.';

  @override
  String get deleteCacheDone => 'Cached data cleared.';

  @override
  String get staffDashboard => 'Staff';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get balanceCheck => 'Balance check';

  @override
  String get allChecksPass => 'All balance checks passed.';

  @override
  String get failedChecks => 'Failed checks';

  @override
  String get pendingRequests => 'Pending purchase requests';

  @override
  String get confirmPurchase => 'Confirm purchase';

  @override
  String get cashReceived => 'Cash received';

  @override
  String get paymentReference => 'Payment reference';

  @override
  String get confirm => 'Confirm';

  @override
  String get reject => 'Reject';

  @override
  String get reason => 'Reason';

  @override
  String get postCashEntry => 'Post cash entry';

  @override
  String get amount => 'Amount';

  @override
  String get memo => 'Memo';

  @override
  String get category => 'Category';

  @override
  String get direction => 'Direction';

  @override
  String get redeemShares => 'Redeem shares';

  @override
  String get memberId => 'Member ID';

  @override
  String get approvals => 'Approvals';

  @override
  String get setOfferPrice => 'Set offer price';

  @override
  String get newPrice => 'New offer price';

  @override
  String get increaseAuthorizedShares => 'Increase authorized shares';

  @override
  String get additionalShares => 'Additional shares';

  @override
  String get memberQueue => 'Member review queue';

  @override
  String get kycReviewQueueTitle => 'KYC review queue';

  @override
  String get kycQueueEmpty => 'No KYC submissions need review.';

  @override
  String get kycReviewTitle => 'Review registration';

  @override
  String kycAgeHours(Object hours) {
    return '$hours hours waiting';
  }

  @override
  String get kycSubmitted => 'Submitted';

  @override
  String get kycInReview => 'In review';

  @override
  String get kycNeedsChanges => 'Changes requested';

  @override
  String get kycApproveDocument => 'Approve document';

  @override
  String get kycRejectDocument => 'Reject document';

  @override
  String get kycApproveRegistration => 'Approve registration';

  @override
  String get kycRejectRegistration => 'Reject registration';

  @override
  String get pendingStatus => 'Pending';

  @override
  String get livenessSelfie => 'Liveness selfie';

  @override
  String get verifyMember => 'Verify member';

  @override
  String get rejectMember => 'Reject member';

  @override
  String get note => 'Note';

  @override
  String get auditLog => 'Audit log';

  @override
  String get noAuditEntries => 'No audit entries yet.';

  @override
  String get readOnlyNotice =>
      'Read-only: control committee members cannot make changes.';

  @override
  String get viewPhoto => 'View ID photo';

  @override
  String get photoUnavailable => 'ID photo unavailable.';

  @override
  String get signedUrlFailed => 'Could not open the ID photo.';

  @override
  String get purchaseRejected => 'Purchase request rejected.';

  @override
  String get memberVerified => 'Member verified.';

  @override
  String get memberRejected => 'Member rejected.';

  @override
  String get priceUpdated => 'Offer price updated.';

  @override
  String get authorizedSharesUpdated => 'Authorized shares updated.';

  @override
  String get cashPosted => 'Cash entry posted.';

  @override
  String get sharesRedeemed => 'Shares redeemed.';

  @override
  String get approvalRecorded => 'Approval recorded.';

  @override
  String get requestId => 'Request ID';

  @override
  String get paymentRef => 'Payment reference';

  @override
  String get cashReceivedHint => 'Amount received in ETB';

  @override
  String get offerPriceHint => 'New price per share in ETB';

  @override
  String get sharesHint => 'Number of shares';

  @override
  String get memberIdHint => 'Member UUID';

  @override
  String get reasonHint => 'Explain the reason';

  @override
  String get noteHint => 'Optional note';

  @override
  String get staffOnly => 'Staff only';

  @override
  String get accessDenied => 'You do not have access to this area.';

  @override
  String get roleMember => 'Member';

  @override
  String get roleSecretary => 'Secretary';

  @override
  String get roleTreasurer => 'Treasurer';

  @override
  String get roleBoardChair => 'Board chair';

  @override
  String get roleControlCommittee => 'Control committee';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get shareValueHelpTitle => 'How is it calculated?';

  @override
  String get remainingFormula =>
      'Remaining shares = authorized shares - sold shares';

  @override
  String get currentValueFormula =>
      'Current share value = (pooled cash + net other assets) / sold shares';

  @override
  String get confirmTitle => 'Confirm this action';

  @override
  String get exactNumbers =>
      'Please check the exact numbers before submitting.';

  @override
  String get cannotWriteOffline =>
      'You are offline. Write actions are disabled.';

  @override
  String get offlineBanner => 'You are offline. Write actions are disabled.';

  @override
  String get genericError => 'Something went wrong. Please try again.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get loading => 'Loading...';

  @override
  String get noData => 'Nothing to show yet.';

  @override
  String get loadFailed => 'Could not load this page.';

  @override
  String get networkError =>
      'No internet connection. Check your network and try again.';

  @override
  String get timeoutError => 'The request took too long. Please try again.';

  @override
  String get unauthorizedError =>
      'Your session has expired. Please log in again.';

  @override
  String get invalidCredentialsError =>
      'The username or password is incorrect.';

  @override
  String get forbiddenError =>
      'You do not have permission to perform this action.';

  @override
  String get validationError => 'Please check the information you entered.';

  @override
  String get rateLimitedError =>
      'Too many attempts. Please wait and try again.';

  @override
  String get conflictError =>
      'This action conflicts with a recent update. Refresh and try again.';

  @override
  String get insufficientSharesError =>
      'Not enough shares are available for this request.';

  @override
  String get insufficientCashError => 'Insufficient cash for this operation.';

  @override
  String get approvalRequiredError =>
      'This action requires approval before it can be applied.';

  @override
  String get notVerifiedError =>
      'Your account must be verified before performing this action.';

  @override
  String get serverError => 'A server error occurred. Please try again later.';

  @override
  String get unknownError => 'Something went wrong. Please try again.';

  @override
  String stepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String memberSince(String date) {
    return 'Member since $date';
  }

  @override
  String get shareValueUpdated => 'Share value updated.';

  @override
  String get requestFailed => 'The request could not be completed.';

  @override
  String get photoSelected => 'ID photo selected.';

  @override
  String purchaseRequestedBy(int shares, String amount) {
    return 'Requested $shares shares for ETB $amount';
  }

  @override
  String get approvalPending => 'Pending approval';

  @override
  String get approvedStatus => 'Approved';

  @override
  String get rejectedStatus => 'Rejected';

  @override
  String get statusLabel => 'Status';

  @override
  String get dateLabel => 'Date';

  @override
  String get sharesLabel => 'Shares';

  @override
  String get amountLabel => 'Amount';

  @override
  String get cashDirectionIn => 'Cash in';

  @override
  String get cashDirectionOut => 'Cash out';

  @override
  String get categorySharePurchase => 'Share purchase';

  @override
  String get categoryShareRedemption => 'Share redemption';

  @override
  String get categoryDeposit => 'Deposit';

  @override
  String get categoryWithdrawal => 'Withdrawal';

  @override
  String get categoryExpense => 'Expense';

  @override
  String get categoryIncome => 'Income';

  @override
  String get categoryAdjustment => 'Adjustment';

  @override
  String get memberNumberOptional => 'e.g. MD-000001';

  @override
  String get phoneExample => '+251 912 345 678';

  @override
  String shareCount(int count) {
    return '$count shares';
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

  @override
  String get addOffering => 'Add Offering';

  @override
  String get addStaff => 'Add Staff';

  @override
  String get adminSettingApprovalThreshold =>
      'Admin Setting Approval Threshold';

  @override
  String get adminSettingAtLeastOneKyc => 'Admin Setting At Least One Kyc';

  @override
  String get adminSettingIdRetention => 'Admin Setting Id Retention';

  @override
  String get adminSettingInvalid => 'Admin Setting Invalid';

  @override
  String get adminSettingKycTypes => 'Admin Setting Kyc Types';

  @override
  String get adminSettingRetentionRange => 'Admin Setting Retention Range';

  @override
  String get adminSettingSaved => 'Admin Setting Saved';

  @override
  String get adminSettings => 'Admin Settings';

  @override
  String get adminSettingsSubtitle => 'Admin Settings Subtitle';

  @override
  String get allCaughtUp => 'All Caught Up';

  @override
  String get allStatuses => 'All Statuses';

  @override
  String get allocateToPool => 'Allocate To Pool';

  @override
  String get allocated => 'Allocated';

  @override
  String get announcementManagement => 'Announcement Management';

  @override
  String get announcementSaved => 'Announcement Saved';

  @override
  String get announcementsSubtitle => 'Announcements Subtitle';

  @override
  String get announcementsTitle => 'Announcements Title';

  @override
  String get annualResultAwaitingApproval => 'Awaiting approval';

  @override
  String get annualResultStatusApproved => 'Annual Result Status Approved';

  @override
  String get annualResultStatusDraft => 'Annual Result Status Draft';

  @override
  String get annualResultStatusPending => 'Annual Result Status Pending';

  @override
  String get annualResultStatusRejected => 'Annual Result Status Rejected';

  @override
  String get annualResults => 'Annual Results';

  @override
  String get annualResultsApproved => 'Annual Results Approved';

  @override
  String get annualResultsEmpty => 'No annual results yet';

  @override
  String get annualResultsEmptyBody =>
      'Record the first audited annual result to publish VPS and EPS.';

  @override
  String get annualResultsSubmitted => 'Annual Results Submitted';

  @override
  String get annualResultsSubtitle => 'Annual Results Subtitle';

  @override
  String get approvalsDecided => 'Approvals Decided';

  @override
  String get approve => 'Approve';

  @override
  String get approveAnnualResults => 'Approve annual results';

  @override
  String get approveAnnualResultsConfirm => 'Approve these annual results?';

  @override
  String get approvePolicy => 'Approve Policy';

  @override
  String get archiveAnnouncement => 'Archive Announcement';

  @override
  String get archiveCourse => 'Archive Course';

  @override
  String get assignDuty => 'Assign Duty';

  @override
  String get audience => 'Audience';

  @override
  String get audienceAll => 'Audience All';

  @override
  String get audienceMembers => 'Audience Members';

  @override
  String get audienceStaff => 'Audience Staff';

  @override
  String get auditActions => 'Audit Actions';

  @override
  String get auditReportRef => 'Audit Report Ref';

  @override
  String get auditReportRefHint => 'Audit Report Ref Hint';

  @override
  String get auditedEps => 'Audited Eps';

  @override
  String get auditedNetAssets => 'Audited Net Assets';

  @override
  String get auditedNetProfit => 'Audited Net Profit';

  @override
  String get auditedShareValue => 'Audited share value';

  @override
  String get auditedVps => 'Audited Vps';

  @override
  String get bodyLabel => 'Body Label';

  @override
  String get cannotApproveOwnResult =>
      'Another board or control committee member must approve this result.';

  @override
  String get capacity => 'Capacity';

  @override
  String get certificateIssued => 'Certificate Issued';

  @override
  String get completeCourse => 'Complete Course';

  @override
  String get courseApplied => 'Course Applied';

  @override
  String get courseApply => 'Course Apply';

  @override
  String get courseCatalog => 'Course Catalog';

  @override
  String get courseCategoryCooperative => 'Course Category Cooperative';

  @override
  String get courseCategoryEntrepreneurship =>
      'Course Category Entrepreneurship';

  @override
  String get courseCategoryFinancial => 'Course Category Financial';

  @override
  String get courseCategoryGeneral => 'Course Category General';

  @override
  String get courseCode => 'Course Code';

  @override
  String get courseDescription => 'Course Description';

  @override
  String get courseFull => 'Course Full';

  @override
  String get courseManagement => 'Course Management';

  @override
  String get courseSaved => 'Course Saved';

  @override
  String get courseStatusApplied => 'Course Status Applied';

  @override
  String get courseStatusApproved => 'Course Status Approved';

  @override
  String get courseStatusCompleted => 'Course Status Completed';

  @override
  String get courseStatusRejected => 'Course Status Rejected';

  @override
  String get courseStatusWithdrawn => 'Course Status Withdrawn';

  @override
  String get courseSummary => 'Course Summary';

  @override
  String get courseTitle => 'Course Title';

  @override
  String get courseTitleAm => 'Course Title Am';

  @override
  String get courseTitleOm => 'Course Title Om';

  @override
  String get courseWithdraw => 'Course Withdraw';

  @override
  String get courseWithdrawn => 'Course Withdrawn';

  @override
  String get coursesSubtitle => 'Courses Subtitle';

  @override
  String get coursesTitle => 'Courses Title';

  @override
  String get create => 'Create';

  @override
  String get currentDuties => 'Current Duties';

  @override
  String get currentPassword => 'Current Password';

  @override
  String get deactivate => 'Deactivate';

  @override
  String get deactivateStaff => 'Deactivate Staff';

  @override
  String get deactivateStaffBody => 'Deactivate Staff Body';

  @override
  String get disburse => 'Disburse';

  @override
  String get disbursementRequested => 'Disbursement Requested';

  @override
  String get edit => 'Edit';

  @override
  String get endDate => 'End Date';

  @override
  String get enrollments => 'Enrollments';

  @override
  String get enrollmentsDecided => 'Enrollments Decided';

  @override
  String get fiscalYear => 'Fiscal Year';

  @override
  String get fiscalYearEnd => 'Fiscal Year End';

  @override
  String get fiscalYearEndNote => 'Fiscal Year End Note';

  @override
  String get fromPool => 'From Pool';

  @override
  String get invalidInteger => 'Invalid Integer';

  @override
  String get invalidNumber => 'Invalid Number';

  @override
  String get kycAddDocument => 'Kyc Add Document';

  @override
  String get kycApproved => 'Kyc Approved';

  @override
  String get kycApprovedLabel => 'Kyc Approved Label';

  @override
  String get kycChooseType => 'Kyc Choose Type';

  @override
  String get kycDrivingLicense => 'Kyc Driving License';

  @override
  String get kycIdentityApproved => 'Kyc Identity Approved';

  @override
  String get kycIdentityRequired => 'Kyc Identity Required';

  @override
  String get kycKebeleId => 'Kyc Kebele Id';

  @override
  String get kycNationalId => 'Kyc National Id';

  @override
  String get kycNoDocuments => 'Kyc No Documents';

  @override
  String get kycOther => 'Kyc Other';

  @override
  String get kycPassport => 'Kyc Passport';

  @override
  String get kycPending => 'Kyc Pending';

  @override
  String get kycPendingUpload => 'Kyc Pending Upload';

  @override
  String get kycProofOfAddress => 'Kyc Proof Of Address';

  @override
  String get kycRejected => 'Kyc Rejected';

  @override
  String get kycResubmit => 'Kyc Resubmit';

  @override
  String get kycReviewed => 'Kyc Reviewed';

  @override
  String get kycReviews => 'Kyc Reviews';

  @override
  String get kycSavedOffline => 'Kyc Saved Offline';

  @override
  String get kycSelfie => 'Kyc Selfie';

  @override
  String get kycSubtitle => 'Kyc Subtitle';

  @override
  String get kycSuperseded => 'Kyc Superseded';

  @override
  String get kycTitle => 'Kyc Title';

  @override
  String get kycTurnaround => 'Kyc Turnaround';

  @override
  String get kycUploaded => 'Kyc Uploaded';

  @override
  String get lastActive => 'Last Active';

  @override
  String get liquidityPools => 'Liquidity Pools';

  @override
  String get markAllRead => 'Mark All Read';

  @override
  String get memberSavings => 'Member Savings';

  @override
  String get memberServices => 'Member Services';

  @override
  String get membersReviewed => 'Members Reviewed';

  @override
  String get minReserve => 'Min Reserve';

  @override
  String get minReservePct => 'Min Reserve Pct';

  @override
  String get more => 'More';

  @override
  String get mustBeNonNegative => 'Must Be Non Negative';

  @override
  String get myCourses => 'My Courses';

  @override
  String get newAnnouncement => 'New Announcement';

  @override
  String get newCourse => 'New Course';

  @override
  String get noAnnouncements => 'No Announcements';

  @override
  String get noCourseOfferings => 'No Course Offerings';

  @override
  String get noCourses => 'No Courses';

  @override
  String get noDuties => 'No Duties';

  @override
  String get noEnrollments => 'No Enrollments';

  @override
  String get noNotifications => 'No Notifications';

  @override
  String get noPolicies => 'No Policies';

  @override
  String get noStaff => 'No Staff';

  @override
  String get notificationsSubtitle => 'Notifications Subtitle';

  @override
  String get notificationsTitle => 'Notifications Title';

  @override
  String get offeringSaved => 'Offering Saved';

  @override
  String get offeringTitle => 'Offering Title';

  @override
  String get overview => 'Overview';

  @override
  String get password => 'Password';

  @override
  String get passwordMinHint => 'Password Min Hint';

  @override
  String get pinned => 'Pinned';

  @override
  String get policies => 'Policies';

  @override
  String get policyDecided => 'Policy Decided';

  @override
  String get policyProposed => 'Policy Proposed';

  @override
  String get policyVersion => 'Policy Version';

  @override
  String get pool => 'Pool';

  @override
  String get poolAllocated => 'Pool Allocated';

  @override
  String get poolBalances => 'Pool Balances';

  @override
  String get poolTransferred => 'Pool Transferred';

  @override
  String get proposePolicy => 'Propose Policy';

  @override
  String get publishAnnouncement => 'Publish Announcement';

  @override
  String get publishCourse => 'Publish Course';

  @override
  String get recordAnnualResults => 'Record audited results';

  @override
  String get rejectDocument => 'Reject Document';

  @override
  String get rejectPolicy => 'Reject Policy';

  @override
  String get reserveBreached => 'Reserve Breached';

  @override
  String get reserveHealthy => 'Reserve Healthy';

  @override
  String get retry => 'Retry';

  @override
  String get role => 'Role';

  @override
  String get save => 'Save';

  @override
  String get savingsExceedLiabilities => 'Savings Exceed Liabilities';

  @override
  String get shareBasis => 'Share Basis';

  @override
  String get shareBasisAuthorized => 'Share Basis Authorized';

  @override
  String get shareBasisSold => 'Share Basis Sold';

  @override
  String get shareRequestsDecided => 'Share Requests Decided';

  @override
  String get soldSharesAtYearEnd => 'Sold Shares At Year End';

  @override
  String get staffCreated => 'Staff Created';

  @override
  String get staffDeactivated => 'Staff Deactivated';

  @override
  String get staffManagement => 'Staff Management';

  @override
  String get staffPerformance => 'Staff Performance';

  @override
  String get startDate => 'Start Date';

  @override
  String get statusActive => 'Status Active';

  @override
  String get statusArchived => 'Status Archived';

  @override
  String get statusDraft => 'Status Draft';

  @override
  String get statusPendingApproval => 'Status Pending Approval';

  @override
  String get statusPublished => 'Status Published';

  @override
  String get statusSuperseded => 'Status Superseded';

  @override
  String get submitAnnualResults => 'Submit Annual Results';

  @override
  String get titleLabel => 'Title Label';

  @override
  String get toPool => 'To Pool';

  @override
  String get totalAssets => 'Total Assets';

  @override
  String get totalLiabilities => 'Total Liabilities';

  @override
  String get totalSharesAtYearEnd => 'Total Shares At Year End';

  @override
  String get transferBetweenPools => 'Transfer Between Pools';

  @override
  String get unallocated => 'Unallocated';

  @override
  String get valuationNotPublished => 'Audited valuation not published yet';

  @override
  String get valuationNotPublishedBody =>
      'The board has not approved annual results for the share value card.';

  @override
  String get valuationOffline => 'Valuation Offline';

  @override
  String get viewDocument => 'View Document';

  @override
  String allowedRange(String min, String max) {
    return 'Allowed: $min - $max';
  }

  @override
  String annualResultApprovedOn(String date) {
    return 'Approved on $date';
  }

  @override
  String approveAnnualResultsBody(int year) {
    return 'Approve annual results for $year? If VPS is positive, share value will be updated.';
  }

  @override
  String auditedAsOf(String date) {
    return 'Audited, as of $date';
  }

  @override
  String courseCertificate(String no) {
    return 'Certificate: $no';
  }

  @override
  String courseSeats(int taken, int capacity) {
    return '$taken/$capacity seats';
  }

  @override
  String unreadNotifications(int count) {
    return '$count unread';
  }

  @override
  String get email => 'Email';

  @override
  String get adminModules => 'Administration';

  @override
  String get announcementManagementSubtitle =>
      'Draft and publish member notices';

  @override
  String get courseManagementSubtitle =>
      'Manage courses, offerings and enrollments';

  @override
  String get kycReviewsSubtitle => 'Review member identity documents';

  @override
  String get liquidityPoolsSubtitle =>
      'Allocate pooled cash and set reserve limits';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get shareOperations => 'Share operations';

  @override
  String get shareOperationsSubtitle =>
      'Review requests and post share ledger entries';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOutEverywhere => 'Sign out everywhere';

  @override
  String get signOutEverywhereBody =>
      'This ends all active sessions on every device.';

  @override
  String get staffManagementSubtitle =>
      'Create staff accounts and assign duties';

  @override
  String get staffPerformanceSubtitle =>
      'Activity across reviews, approvals and enrollments';

  @override
  String get auditLogSubtitle => 'Review the immutable action trail';

  @override
  String get accountantTools => 'Accounting';

  @override
  String get active => 'Active';

  @override
  String get adminPasswordResetHint =>
      'Forgot your password? Ask a SACCO admin to reset it for you.';

  @override
  String get allRoles => 'All roles';

  @override
  String get allTasks => 'All tasks';

  @override
  String get assignTask => 'Assign task';

  @override
  String get cancelTask => 'Cancel task';

  @override
  String get cashLedger => 'Cash ledger';

  @override
  String get cashierTools => 'Cashier desk';

  @override
  String get completeTask => 'Complete';

  @override
  String get disable => 'Disable';

  @override
  String get disableStaff => 'Disable staff account?';

  @override
  String get disableStaffBody =>
      'This signs the staff member out, blocks sign-in and revokes staff privileges.';

  @override
  String get editStaff => 'Edit staff';

  @override
  String get emailOrPhone => 'Email or phone';

  @override
  String get enable => 'Enable';

  @override
  String get enableStaff => 'Enable staff account?';

  @override
  String get enableStaffBody =>
      'This restores sign-in and staff access for this account.';

  @override
  String get generatePassword => 'Generate password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get inactive => 'Disabled';

  @override
  String kycPendingCount(int count) {
    return '$count pending';
  }

  @override
  String get kycResubmission => 'Resubmitted';

  @override
  String get lastSignIn => 'Last sign-in';

  @override
  String get loadingLabel => 'Loading...';

  @override
  String get loanOfficerTasks => 'Loan tasks';

  @override
  String get memberPasswordResetHint =>
      'Search members by name, email, phone or member number to set a new password.';

  @override
  String get members => 'Members';

  @override
  String myTasksSummary(int open, int inProgress) {
    return '$open open · $inProgress in progress';
  }

  @override
  String get never => 'Never';

  @override
  String get noCashEntries => 'No cash ledger entries yet.';

  @override
  String get noMatchingStaff => 'No staff match these filters.';

  @override
  String get noMembersFound => 'No members found. Try a different search.';

  @override
  String get noTasks => 'No tasks assigned in this queue.';

  @override
  String get priorityHigh => 'High';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityNormal => 'Normal';

  @override
  String get priorityUrgent => 'Urgent';

  @override
  String get queueAccount => 'Accounts';

  @override
  String get queueGeneral => 'General';

  @override
  String get queueKycFollowUp => 'KYC follow-up';

  @override
  String get queueLoans => 'Loans';

  @override
  String get queuePayments => 'Payments';

  @override
  String get registrationReviewQueue => 'Registration review';

  @override
  String get reopenTask => 'Reopen';

  @override
  String get resetStaffPassword => 'Reset password';

  @override
  String get resetStaffPasswordBody =>
      'Set a new password for this account. Share it securely; it will not be shown again.';

  @override
  String get reviewerQueueHint =>
      'Review pending registrations and documents. Rejected documents show the reason to the member.';

  @override
  String get roleAccountant => 'Accountant';

  @override
  String get roleCashier => 'Cashier';

  @override
  String get roleFinanceManager => 'Finance manager';

  @override
  String get roleLoanOfficer => 'Loan officer';

  @override
  String get roleRegistrationReviewer => 'Registration reviewer';

  @override
  String get roleSupport => 'Support';

  @override
  String get search => 'Search';

  @override
  String get searchMembers => 'Search members';

  @override
  String get showPassword => 'Show password';

  @override
  String get staffDisabled => 'Staff account disabled.';

  @override
  String get staffEnabled => 'Staff account enabled.';

  @override
  String get staffPasswordReset => 'Password reset.';

  @override
  String get staffUpdated => 'Staff account updated.';

  @override
  String get startTask => 'Start task';

  @override
  String get supportTasks => 'Support tasks';

  @override
  String get taskAssigned => 'Task assigned.';

  @override
  String get taskDescription => 'Description';

  @override
  String get taskPriority => 'Priority';

  @override
  String get taskQueueLabel => 'Queue';

  @override
  String get taskStatusCancelled => 'Cancelled';

  @override
  String get taskStatusDone => 'Done';

  @override
  String get taskStatusInProgress => 'In progress';

  @override
  String get taskStatusOpen => 'Open';

  @override
  String get taskTitle => 'Title';

  @override
  String get tasksQueueHint =>
      'Tasks assigned to you. Pick a queue or status to filter; badges show active work.';

  @override
  String get tasksUpdated => 'Task updated.';

  @override
  String get shareMarket => 'Share market';

  @override
  String get marketChartTab => 'Chart';

  @override
  String get marketAboutTab => 'About';

  @override
  String get marketTradeTab => 'Trade';

  @override
  String get sharePriceLabel => 'Share price';

  @override
  String get marketClosedTitle => 'Trading is closed';

  @override
  String get marketClosedBanner =>
      'Share trading is temporarily closed. You can still view the market and manage open requests.';

  @override
  String get marketChange24h => '24h change';

  @override
  String get marketHigh24h => '24h high';

  @override
  String get marketLow24h => '24h low';

  @override
  String get marketVolume24h => '24h volume';

  @override
  String get marketAllTimeHigh => 'All-time high';

  @override
  String get marketAllTimeLow => 'All-time low';

  @override
  String get marketChange7d => '7d';

  @override
  String get marketChange30d => '30d';

  @override
  String get marketPriceBasisOffer => 'Offer price';

  @override
  String get marketPriceBasisComputed => 'Computed from NAV';

  @override
  String get marketLastUpdate => 'Last price update';

  @override
  String get marketNoData => 'No market data yet';

  @override
  String get marketNoDataBody =>
      'Candles will appear after the first share price update.';

  @override
  String get marketAutoRefresh => 'Auto-refreshes every 30 seconds';

  @override
  String get marketOpen => 'Market open';

  @override
  String get interval15m => '15m';

  @override
  String get interval1h => '1h';

  @override
  String get interval4h => '4h';

  @override
  String get interval1d => '1D';

  @override
  String get interval1w => '1W';

  @override
  String get chartLegendMA5 => 'MA5';

  @override
  String get chartLegendMA10 => 'MA10';

  @override
  String get chartLegendMA20 => 'MA20';

  @override
  String get chartAverageBuy => 'Average buy';

  @override
  String get chartResetZoom => 'Reset zoom';

  @override
  String get chartZoomIn => 'Zoom in';

  @override
  String get chartZoomOut => 'Zoom out';

  @override
  String get holdingStripTitle => 'Your holding';

  @override
  String get holdingShares => 'Shares';

  @override
  String get holdingValue => 'Value';

  @override
  String get holdingAvgBuy => 'Avg buy price';

  @override
  String aboutTitle(String name) {
    return 'About $name';
  }

  @override
  String get aboutAuthorizedShares => 'Authorised shares';

  @override
  String get aboutOfferedShares => 'Offered shares';

  @override
  String get aboutSoldShares => 'Shares sold';

  @override
  String get aboutCirculatingShares => 'Circulating shares';

  @override
  String get aboutAvailableShares => 'Available shares';

  @override
  String get aboutPooledCash => 'Pooled cash';

  @override
  String get aboutNetOtherAssets => 'Net other assets';

  @override
  String get aboutTotalNav => 'Total NAV';

  @override
  String get aboutOfferPrice => 'Offer price';

  @override
  String get aboutLivePrice => 'Live price';

  @override
  String get aboutPriceBasis => 'Price basis';

  @override
  String get aboutLastUpdated => 'Last updated';

  @override
  String get aboutPooledCashExplain =>
      'Pooled cash is the money the SACCO holds from share purchases and operations.';

  @override
  String get aboutOtherAssetsExplain =>
      'Other net assets are what the SACCO owns minus what it owes, excluding pooled cash.';

  @override
  String get aboutNavFormula =>
      'Each share is worth pooled cash plus net other assets, divided by shares sold.';

  @override
  String get aboutBasisOfferExplain =>
      'No shares have been sold yet, so the price is the offer price.';

  @override
  String get aboutBasisComputedExplain =>
      'The price is calculated from total NAV divided by shares sold.';

  @override
  String get aboutDataNote => 'Figures come live from the SACCO share ledger.';

  @override
  String get tradeBuyShares => 'Buy shares';

  @override
  String get tradeSellShares => 'Sell shares';

  @override
  String get tradeNewBuyRequest => 'New buy request';

  @override
  String get tradeNewSellRequest => 'New sell request';

  @override
  String get tradeFinalPriceNote =>
      'The final price is set at approval using the live share price.';

  @override
  String get tradeEstimatedTotal => 'Estimated total';

  @override
  String get tradeLivePrice => 'Live price';

  @override
  String get tradeAvailableToBuy => 'Available to buy';

  @override
  String get tradeSharesYouHold => 'Shares you hold';

  @override
  String get tradeShares => 'Shares';

  @override
  String get tradeQuantity => 'Quantity';

  @override
  String get tradeSendRequest => 'Send request';

  @override
  String get tradeRequestSent => 'Request sent.';

  @override
  String get tradeRequestFailed => 'Could not send request.';

  @override
  String get tradeMyRequests => 'My requests';

  @override
  String get tradeNoRequests => 'You have no share requests yet.';

  @override
  String get tradeOpenRequests => 'Open';

  @override
  String get tradeInReviewRequests => 'In review';

  @override
  String get tradeCompletedRequests => 'Completed';

  @override
  String get tradeRejectedRequests => 'Rejected';

  @override
  String get tradeCancelledRequests => 'Cancelled';

  @override
  String get tradeStatusOpen => 'Open';

  @override
  String get tradeStatusInReview => 'In review';

  @override
  String get tradeStatusApproved => 'Approved';

  @override
  String get tradeStatusCompleted => 'Completed';

  @override
  String get tradeStatusRejected => 'Rejected';

  @override
  String get tradeStatusCancelled => 'Cancelled';

  @override
  String get tradeStatusUnknown => 'Unknown';

  @override
  String get tradeTypeBuy => 'Buy';

  @override
  String get tradeTypeSell => 'Sell';

  @override
  String get tradeStatusOpenBanner =>
      'Waiting for SACCO staff to review this request.';

  @override
  String get tradeStatusInReviewBanner =>
      'A staff member is reviewing this request.';

  @override
  String get tradeStatusCompletedBanner =>
      'Completed at the final approval price.';

  @override
  String get tradeStatusRejectedBanner => 'This request was rejected.';

  @override
  String get tradeStatusCancelledBanner => 'This request was cancelled.';

  @override
  String get tradeCancelRequest => 'Cancel request';

  @override
  String get tradeCancelConfirm => 'Cancel this request?';

  @override
  String get tradeCancelConfirmBody =>
      'The request will be closed and cannot be reopened.';

  @override
  String get tradeCancelled => 'Request cancelled.';

  @override
  String tradeRejectionReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get tradeQuotedPrice => 'Quoted price';

  @override
  String get tradeFinalPrice => 'Final price';

  @override
  String get tradeFinalAmount => 'Final amount';

  @override
  String get tradePaymentReference => 'Payment reference';

  @override
  String get tradePaymentReferenceHint => 'Bank or mobile money reference';

  @override
  String get tradePaymentReferenceRequired =>
      'A payment reference is required for buy approvals.';

  @override
  String get tradeSetPaymentReference => 'Set payment reference';

  @override
  String get tradePaymentReferenceSaved => 'Payment reference saved.';

  @override
  String get tradeChatTitle => 'Request chat';

  @override
  String get tradeMessageHint => 'Write a message…';

  @override
  String get tradeSendMessage => 'Send';

  @override
  String get tradeAttachProof => 'Attach payment proof';

  @override
  String get tradeAttachImage => 'Attach image';

  @override
  String get tradeProofUploaded => 'Proof attached.';

  @override
  String get tradeAttachmentUnavailable => 'Attachment unavailable';

  @override
  String get tradeRequestClosed => 'This request is closed. Chat is read-only.';

  @override
  String get tradeNoMessages =>
      'No messages yet. Say hello or attach your payment proof.';

  @override
  String get tradeStaff => 'SACCO staff';

  @override
  String get tradeMember => 'Member';

  @override
  String tradeUnread(int count) {
    return '$count unread';
  }

  @override
  String get tradeReceipt => 'Receipt';

  @override
  String get tradeViewReceipt => 'View receipt';

  @override
  String get tradeDownloadReceipt => 'Download receipt';

  @override
  String get tradeReceiptSaved => 'Receipt saved.';

  @override
  String get tradeReceiptDownloadFailed => 'Could not save the receipt.';

  @override
  String get tradeReceiptNumber => 'Receipt number';

  @override
  String get tradeReceiptTitle => 'Share trade receipt';

  @override
  String get tradeReceiptCompletedAt => 'Completed';

  @override
  String get tradeReceiptMember => 'Member';

  @override
  String get tradeReceiptServedBy => 'Processed by';

  @override
  String get tradeReceiptShareLedger => 'Share ledger entry';

  @override
  String get tradeReceiptCashLedger => 'Cash ledger entry';

  @override
  String get tradeReceiptThankYou => 'Thank you for trading with Maida SACCO.';

  @override
  String get staffTradeRequestsTab => 'Share requests';

  @override
  String get staffTradeInboxTitle => 'Share requests';

  @override
  String get staffTradeFilterOpen => 'Open';

  @override
  String get staffTradeFilterInReview => 'In review';

  @override
  String get staffTradeFilterMine => 'Mine';

  @override
  String get staffTradeFilterCompleted => 'Completed';

  @override
  String get staffTradeFilterRejected => 'Rejected';

  @override
  String get staffTradeFilterAll => 'All';

  @override
  String get staffTradeInboxEmpty => 'No share requests in this filter.';

  @override
  String get staffTradeTake => 'Take';

  @override
  String get staffTradeTaken => 'Request assigned to you.';

  @override
  String get staffTradeAssign => 'Assign';

  @override
  String get staffTradeAssignTitle => 'Assign to staff';

  @override
  String get staffTradeAssignNone => 'No staff available.';

  @override
  String get staffTradeAssigned => 'Request assigned.';

  @override
  String get staffTradeApprove => 'Approve';

  @override
  String get staffTradeApproveTitle => 'Approve share request';

  @override
  String staffTradeApproveConfirm(String type, int shares) {
    return 'Approve $type for $shares shares at the live price?';
  }

  @override
  String get staffTradeApproveBuyRefNote =>
      'Enter the payment reference received for this purchase.';

  @override
  String staffTradeApproved(String receipt) {
    return 'Trade approved — receipt $receipt.';
  }

  @override
  String get staffTradeRejectTitle => 'Reject share request';

  @override
  String get staffTradeRejectReason => 'Rejection reason';

  @override
  String get staffTradeRejected => 'Request rejected.';

  @override
  String get staffTradeConfirmApproval => 'Second confirm';

  @override
  String get staffTradeConfirmed => 'Second confirmation recorded.';

  @override
  String get staffTradeApprovalLimit => 'Approval limit';

  @override
  String get staffTradeApprovalLimitHint =>
      '0 means no second confirmation is needed.';

  @override
  String get adminSettingShareMarketOpen => 'Share market open';

  @override
  String get adminSettingShareApprovalLimit => 'Trade approval limit (ETB)';

  @override
  String get adminSettingShareMessageRateLimit =>
      'Message rate limit (per 10 min)';

  @override
  String get adminSettingSharePublicName => 'Public share name';

  @override
  String get adminSettingPriceUpdateHours => 'Price update hours';

  @override
  String get adminSettingMarketOpenValue => 'Open — members can trade';

  @override
  String get adminSettingMarketOpenClosed => 'Closed — trading is paused';

  @override
  String get adminSettingUnlimited => 'Unlimited';

  @override
  String adminSettingMessagesPer10Min(int count) {
    return '$count per 10 minutes';
  }

  @override
  String get adminTradeSettingsTitle => 'Share trading';

  @override
  String get adminTradeSettingsSubtitle =>
      'Market switch, approval limits and chat controls';

  @override
  String get tradeReviewersTitle => 'Trade reviewers';

  @override
  String get tradeReviewersSubtitle =>
      'Admin and cashier can review. Grant other staff access here.';

  @override
  String get tradeReviewerGranted => 'Reviewer access updated.';

  @override
  String get staffTradeOpenChat => 'Chat';

  @override
  String get tradeEstimatedNote => 'Estimate only — shares × live price';

  @override
  String get tradeAttachmentPreviewFailed => 'Could not load image.';

  @override
  String get tradeSellingLimitNote => 'You can sell up to the shares you hold.';

  @override
  String get tradeBuyingLimitNote => 'You can buy up to the shares available.';

  @override
  String get tradeInsufficientShares => 'You do not have enough shares.';

  @override
  String get tradeSelectReviewer => 'Select a staff member';

  @override
  String get tradeNoReviewAccess => 'You cannot review share requests.';

  @override
  String get tradeReviewerOnlyAdmin =>
      'Only admins can change trade reviewer access.';

  @override
  String get shareMarketPreview => '7-day market';

  @override
  String get shareMarketOpenCta => 'Open market';

  @override
  String get homeUnreadNotifications => 'Unread notifications';

  @override
  String get tradeReviewers => 'Reviewers';

  @override
  String get tradeOpenChat => 'Open chat';

  @override
  String get tradeActionFailed => 'Action failed.';

  @override
  String get tradeRequestNotFound => 'Request not found.';

  @override
  String get tradeMessageEmpty => 'Write a message or attach an image.';

  @override
  String get tradeProofImage => 'Payment proof';

  @override
  String get marketClosedError => 'Share trading is currently closed.';

  @override
  String get secondConfirmationError =>
      'This approval needs a second staff confirmation.';

  @override
  String get insufficientHeldSharesError =>
      'You do not have enough shares for this sale.';

  @override
  String get aboutAuthorizedExplain =>
      'The maximum number of shares the SACCO is authorised to issue.';

  @override
  String get aboutOfferedExplain =>
      'The shares currently offered to members for purchase.';

  @override
  String get aboutSoldExplain => 'The total number of shares sold to members.';

  @override
  String get aboutCirculatingExplain => 'Shares currently held by members.';

  @override
  String get aboutAvailableExplain =>
      'Offered shares that are still available to buy.';

  @override
  String get aboutLivePriceExplain =>
      'The price each share is worth right now.';

  @override
  String get aboutLastUpdateExplain =>
      'When the share figures and price were last updated.';

  @override
  String get aboutOfferPriceExplain =>
      'The price offered until shares are sold and NAV sets the price.';

  @override
  String get tradeType => 'Type';

  @override
  String adminSettingIntRange(int min, int max) {
    return 'Enter a whole number between $min and $max.';
  }

  @override
  String get adminSettingNameRequired =>
      'Enter a name between 1 and 80 characters.';

  @override
  String get adminShareAmountValueTitle => 'Share amount & value';

  @override
  String get adminShareAmountValueSubtitle =>
      'Set total shares and their total value — updates price, charts and reports';

  @override
  String get shareAmountIntro =>
      'Enter the real share amount and its total value. The value per share is total value ÷ total shares and becomes the live share price shown on the dashboard, chart and reports.';

  @override
  String get shareAmountTotalShares => 'Total shares';

  @override
  String get shareAmountTotalValue => 'Total value (ETB)';

  @override
  String get shareAmountPricePreview => 'Value per share';

  @override
  String get shareAmountEffectiveValue => 'Effective total value';

  @override
  String get shareAmountHelp =>
      'If shares are already sold, net other assets are adjusted so the live price matches your value per share. Total shares cannot be less than sold shares.';

  @override
  String get shareAmountValidationShares =>
      'Enter a positive whole number of shares.';

  @override
  String get shareAmountValidationValue => 'Enter a positive total value.';

  @override
  String get shareAmountReasonRequired => 'Reason is required.';

  @override
  String get shareAmountUpdated => 'Share amount and value updated.';

  @override
  String get shareAmountConfirmTitle => 'Confirm share amount & value';

  @override
  String get shareAmountSave => 'Save share amount & value';

  @override
  String get shareAmountBelowSold =>
      'Total shares cannot be less than sold shares.';
}
