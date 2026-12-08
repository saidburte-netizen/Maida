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
  String get email => 'Email';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get phoneHint => '+251 9XXXXXXXX or +251 7XXXXXXXX';

  @override
  String get sendOtp => 'Send code';

  @override
  String get phoneRequired => 'Enter your phone number.';

  @override
  String get otpTitle => 'Enter verification code';

  @override
  String get enterOtp => 'Enter the 6-digit code';

  @override
  String otpSentTo(String phone) {
    return 'We sent a 6-digit code to $phone.';
  }

  @override
  String get verify => 'Verify';

  @override
  String resendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get resend => 'Resend code';

  @override
  String attemptsRemaining(int count) {
    return 'Attempts remaining: $count';
  }

  @override
  String get attemptsExceeded => 'Too many attempts. Request a new code.';

  @override
  String get invalidOtp =>
      'The code is incorrect or has expired. Please try again.';

  @override
  String get otpExpired => 'This code has expired. Request a new code.';

  @override
  String get profileTitle => 'Complete your profile';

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
  String get logout => 'Log out';

  @override
  String get logoutConfirm => 'Log out?';

  @override
  String get confirmLogoutBody =>
      'Your cached data will be cleared from this device.';

  @override
  String get cancel => 'Cancel';

  @override
  String get requestDataDeletion => 'Request data deletion';

  @override
  String get dataDeletionUnavailable =>
      'Data deletion requests are not yet available in the backend contract. Please contact the SACCO office.';

  @override
  String get dataDeletionBody =>
      'A data deletion request asks the SACCO to remove your personal data where legally permitted.';

  @override
  String get contactSupport => 'Contact support';

  @override
  String get loggedOut => 'Logged out.';

  @override
  String get deleteCacheDone => 'Cached data cleared.';

  @override
  String get staffDashboard => 'Staff dashboard';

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
  String get invalidCredentialsError => 'Wrong email or password.';

  @override
  String get emailNotConfirmedError =>
      'Please confirm your email before signing in.';

  @override
  String get captchaError => 'Captcha verification failed. Please try again.';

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
  String get otpRateLimited =>
      'Too many code requests. Please wait before trying again.';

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
  String get addOffering => 'Add offering';

  @override
  String get addStaff => 'Add staff';

  @override
  String get adminModules => 'Administration';

  @override
  String get allCaughtUp => 'You are all caught up';

  @override
  String get allStatuses => 'All statuses';

  @override
  String get allocateToPool => 'Allocate to pool';

  @override
  String get allocated => 'Allocated';

  @override
  String allowedRange(String min, String max) {
    return 'Allowed range: $min% - $max%';
  }

  @override
  String get announcementManagement => 'Announcements';

  @override
  String get announcementManagementSubtitle =>
      'Draft and publish member notices';

  @override
  String get announcementSaved => 'Announcement saved';

  @override
  String get announcementsSubtitle => 'News from your SACCO';

  @override
  String get announcementsTitle => 'Announcements';

  @override
  String get approvalsDecided => 'Approvals decided';

  @override
  String get approve => 'Approve';

  @override
  String get approvePolicy => 'Approve policy';

  @override
  String get archiveAnnouncement => 'Archive';

  @override
  String get archiveCourse => 'Archive course';

  @override
  String get assignDuty => 'Assign duty';

  @override
  String get audience => 'Audience';

  @override
  String get audienceAll => 'Everyone';

  @override
  String get audienceMembers => 'Members';

  @override
  String get audienceStaff => 'Staff';

  @override
  String get auditActions => 'Audit actions';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get bodyLabel => 'Message';

  @override
  String get capacity => 'Capacity';

  @override
  String get certificateIssued => 'Certificate issued';

  @override
  String get changePassword => 'Change password';

  @override
  String get completeCourse => 'Course completed';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get courseApplied => 'Applied to course';

  @override
  String get courseApply => 'Apply';

  @override
  String get courseCatalog => 'Course catalog';

  @override
  String get courseCategoryCooperative => 'Cooperative';

  @override
  String get courseCategoryEntrepreneurship => 'Entrepreneurship';

  @override
  String get courseCategoryFinancial => 'Financial literacy';

  @override
  String get courseCategoryGeneral => 'General';

  @override
  String courseCertificate(String code) {
    return 'Certificate $code';
  }

  @override
  String get courseCode => 'Course code';

  @override
  String get courseDescription => 'Description';

  @override
  String get courseFull => 'Course full';

  @override
  String get courseManagement => 'Courses';

  @override
  String get courseManagementSubtitle =>
      'Manage courses, offerings and enrollments';

  @override
  String get courseSaved => 'Course saved';

  @override
  String courseSeats(int taken, int capacity) {
    return '$taken/$capacity seats';
  }

  @override
  String get courseStatusApplied => 'Applied';

  @override
  String get courseStatusApproved => 'Approved';

  @override
  String get courseStatusCompleted => 'Completed';

  @override
  String get courseStatusRejected => 'Rejected';

  @override
  String get courseStatusWithdrawn => 'Withdrawn';

  @override
  String get courseSummary => 'Summary';

  @override
  String get courseTitle => 'Course title';

  @override
  String get courseTitleAm => 'Title (Amharic)';

  @override
  String get courseTitleOm => 'Title (Oromo)';

  @override
  String get courseWithdraw => 'Withdraw application';

  @override
  String get courseWithdrawn => 'Application withdrawn';

  @override
  String get coursesSubtitle => 'Learn and grow with your cooperative';

  @override
  String get coursesTitle => 'Courses';

  @override
  String get create => 'Create';

  @override
  String get currentDuties => 'Current duties';

  @override
  String get currentPassword => 'Current password';

  @override
  String get deactivate => 'Deactivate';

  @override
  String get deactivateStaff => 'Deactivate staff';

  @override
  String get deactivateStaffBody => 'This removes all staff roles. Continue?';

  @override
  String get edit => 'Edit';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get endDate => 'End date';

  @override
  String get enrollments => 'Enrollments';

  @override
  String get enrollmentsDecided => 'Enrollments decided';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get fromPool => 'From pool';

  @override
  String get kycAddDocument => 'Add document';

  @override
  String get kycApproved => 'KYC approved';

  @override
  String get kycApprovedLabel => 'Approved';

  @override
  String get kycChooseType => 'Choose document type';

  @override
  String get kycDrivingLicense => 'Driving licence';

  @override
  String get kycIdentityApproved => 'Identity verified';

  @override
  String get kycIdentityRequired =>
      'Verify your identity to use member services';

  @override
  String get kycKebeleId => 'Kebele ID';

  @override
  String get kycNoDocuments => 'No documents submitted yet';

  @override
  String get kycOther => 'Other';

  @override
  String get kycPassport => 'Passport';

  @override
  String get kycPending => 'Pending review';

  @override
  String get kycPendingUpload => 'Upload a document to continue';

  @override
  String get kycProofOfAddress => 'Proof of address';

  @override
  String get kycQueueEmpty => 'No documents to review';

  @override
  String get kycRejected => 'KYC rejected';

  @override
  String get kycResubmit => 'Resubmit';

  @override
  String get kycReviewed => 'KYC reviewed';

  @override
  String get kycReviews => 'KYC reviews';

  @override
  String get kycReviewsSubtitle => 'Review member identity documents';

  @override
  String get kycSavedOffline =>
      'Saved offline. It will sync when you are back online.';

  @override
  String get kycSelfie => 'Selfie';

  @override
  String get kycSubtitle => 'Upload one document to verify your identity';

  @override
  String get kycSuperseded => 'Superseded';

  @override
  String get kycTitle => 'Identity verification';

  @override
  String get kycTurnaround =>
      'Reviews are usually completed within two working days';

  @override
  String get kycUploaded => 'Document uploaded';

  @override
  String get lastActive => 'Last active';

  @override
  String get liquidityPools => 'Liquidity pools';

  @override
  String get liquidityPoolsSubtitle =>
      'Allocate pooled cash and set reserve limits';

  @override
  String get loginWithOtpSubtitle =>
      'Sign in with a one-time code sent to your phone';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get memberServices => 'Member services';

  @override
  String get membersReviewed => 'Members reviewed';

  @override
  String get minReserve => 'Minimum reserve';

  @override
  String get minReservePct => 'Minimum reserve (%)';

  @override
  String get more => 'More';

  @override
  String get myCourses => 'My courses';

  @override
  String get newAnnouncement => 'New announcement';

  @override
  String get newCourse => 'New course';

  @override
  String get newPassword => 'New password';

  @override
  String get noAnnouncements => 'No announcements yet';

  @override
  String get noCourseOfferings => 'No course offerings';

  @override
  String get noCourses => 'No courses yet';

  @override
  String get noDuties => 'No active duties';

  @override
  String get noEnrollments => 'No enrollments';

  @override
  String get noNotifications => 'No notifications yet';

  @override
  String get noPolicies => 'No pool policies yet';

  @override
  String get noStaff => 'No staff members';

  @override
  String get notificationsSubtitle => 'Stay up to date with your SACCO';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get offeringSaved => 'Offering saved';

  @override
  String get offeringTitle => 'Offering title';

  @override
  String get otpLoginTitle => 'Sign in with a code';

  @override
  String get overview => 'Overview';

  @override
  String get password => 'Password';

  @override
  String get passwordChanged => 'Password changed';

  @override
  String get passwordMinHint => 'At least 8 characters';

  @override
  String get passwordMismatch => 'Passwords do not match';

  @override
  String get passwordResetSuccess =>
      'Password reset. Sign in with your new password.';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get pinned => 'Pinned';

  @override
  String get policies => 'Policies';

  @override
  String get policyDecided => 'Policy decision recorded';

  @override
  String get policyProposed => 'Policy proposed';

  @override
  String get policyVersion => 'Policy version';

  @override
  String get pool => 'Pool';

  @override
  String get poolAllocated => 'Pool allocated';

  @override
  String get poolBalances => 'Pool balances';

  @override
  String get poolTransferred => 'Cash moved between pools';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get proposePolicy => 'Propose policy';

  @override
  String get publishAnnouncement => 'Publish announcement';

  @override
  String get publishCourse => 'Publish course';

  @override
  String get rejectDocument => 'Reject document';

  @override
  String get rejectPolicy => 'Reject policy';

  @override
  String get reserveBreached => 'Minimum reserve breached';

  @override
  String get reserveHealthy => 'Reserve healthy';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get resetPasswordTitle => 'Choose a new password';

  @override
  String get retry => 'Retry';

  @override
  String get role => 'Role';

  @override
  String get save => 'Save';

  @override
  String get sendResetOtp => 'Send reset code';

  @override
  String get shareOperations => 'Share operations';

  @override
  String get shareOperationsSubtitle =>
      'Review requests and post share ledger entries';

  @override
  String get shareRequestsDecided => 'Share requests decided';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOutEverywhere => 'Sign out everywhere';

  @override
  String get signOutEverywhereBody =>
      'This ends all active sessions on every device.';

  @override
  String get staffCreated => 'Staff account created';

  @override
  String get staffDeactivated => 'Staff deactivated';

  @override
  String get staffManagement => 'Staff';

  @override
  String get staffManagementSubtitle =>
      'Create staff accounts and assign duties';

  @override
  String get staffPerformance => 'Performance';

  @override
  String get staffPerformanceSubtitle =>
      'Activity across reviews, approvals and enrollments';

  @override
  String get startDate => 'Start date';

  @override
  String get statusActive => 'Active';

  @override
  String get statusArchived => 'Archived';

  @override
  String get statusDraft => 'Draft';

  @override
  String get statusPendingApproval => 'Pending approval';

  @override
  String get statusPublished => 'Published';

  @override
  String get statusSuperseded => 'Superseded';

  @override
  String get titleLabel => 'Title';

  @override
  String get toPool => 'To pool';

  @override
  String get transferBetweenPools => 'Transfer between pools';

  @override
  String get unallocated => 'Unallocated';

  @override
  String unreadNotifications(int count) {
    return '$count unread notifications';
  }

  @override
  String get useOtpInstead => 'Sign in with a one-time code';

  @override
  String get viewDocument => 'View document';

  @override
  String get kycNationalId => 'National ID';

  @override
  String get disburse => 'Request disbursement';

  @override
  String get disbursementRequested =>
      'Disbursement request submitted for approval';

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
  String get annualResults => 'Annual results';

  @override
  String get annualResultsSubtitle =>
      'Record audited results and approve the share valuation';

  @override
  String get recordAnnualResults => 'Record audited results';

  @override
  String get annualResultsEmpty => 'No annual results yet';

  @override
  String get annualResultsEmptyBody =>
      'Approved audited results will appear here and update the member share value.';

  @override
  String get fiscalYear => 'Fiscal year';

  @override
  String get fiscalYearEnd => 'Year end';

  @override
  String get auditedNetProfit => 'Audited net surplus / profit';

  @override
  String get totalAssets => 'Total assets';

  @override
  String get totalLiabilities => 'Total liabilities';

  @override
  String get memberSavings => 'Member savings (liability)';

  @override
  String get totalSharesAtYearEnd => 'Total shares at year end';

  @override
  String get soldSharesAtYearEnd => 'Sold shares at year end';

  @override
  String get auditReportRef => 'Audit report reference';

  @override
  String get auditReportRefHint => 'e.g. AUD-2025-01';

  @override
  String get submitAnnualResults => 'Submit for approval';

  @override
  String get annualResultsSubmitted => 'Annual results submitted for approval.';

  @override
  String get annualResultsApproved =>
      'Annual results approved. Share value updated when VPS is positive.';

  @override
  String get approveAnnualResults => 'Approve annual results';

  @override
  String get approveAnnualResultsConfirm => 'Approve these annual results?';

  @override
  String approveAnnualResultsBody(int year) {
    return 'Fiscal year $year. If VPS is positive, the current share value will be updated automatically. The offer price will not change.';
  }

  @override
  String get annualResultStatusDraft => 'Draft';

  @override
  String get annualResultStatusPending => 'Pending approval';

  @override
  String get annualResultStatusApproved => 'Approved';

  @override
  String get annualResultStatusRejected => 'Rejected';

  @override
  String annualResultApprovedOn(String date) {
    return 'Approved $date';
  }

  @override
  String get annualResultAwaitingApproval => 'Awaiting second approval';

  @override
  String get cannotApproveOwnResult =>
      'Another board or control committee member must approve this result.';

  @override
  String get auditedShareValue => 'Audited share value';

  @override
  String get auditedVps => 'VPS (net assets per share)';

  @override
  String get auditedEps => 'EPS (profit per share)';

  @override
  String get auditedNetAssets => 'Net assets';

  @override
  String auditedAsOf(String date) {
    return 'Audited, as of $date';
  }

  @override
  String get valuationNotPublished => 'Audited valuation not published yet';

  @override
  String get valuationNotPublishedBody =>
      'The board has not approved annual results for the share value card.';

  @override
  String get valuationOffline => 'Offline: audited values may be out of date.';

  @override
  String get shareBasis => 'Share basis';

  @override
  String get shareBasisAuthorized => 'Authorized shares';

  @override
  String get shareBasisSold => 'Sold shares';

  @override
  String get invalidInteger => 'Enter a whole number.';

  @override
  String get invalidNumber => 'Enter a valid number.';

  @override
  String get mustBeNonNegative => 'Must be zero or more.';

  @override
  String get savingsExceedLiabilities =>
      'Member savings cannot exceed total liabilities.';

  @override
  String get fiscalYearEndNote =>
      'The year-end label comes from the office setting (currently Sene 30).';

  @override
  String get adminSettings => 'Admin settings';

  @override
  String get adminSettingsSubtitle =>
      'Manage approval thresholds and required KYC types';

  @override
  String get auditLogSubtitle => 'Review the immutable action trail';

  @override
  String get adminSettingApprovalThreshold => 'Cash approval threshold (ETB)';

  @override
  String get adminSettingIdRetention => 'Rejected ID retention (days)';

  @override
  String get adminSettingKycTypes => 'Required KYC identity types';

  @override
  String get adminSettingSaved => 'Setting saved.';

  @override
  String get adminSettingInvalid => 'Enter a valid setting value.';

  @override
  String get adminSettingAtLeastOneKyc => 'Select at least one identity type.';

  @override
  String get adminSettingRetentionRange => 'Enter 1 to 3650 days.';

  @override
  String get needsChangesTitle => 'Fix your documents';

  @override
  String get needsChangesBody =>
      'Your registration needs changes. Please review the staff feedback and resubmit the requested document(s).';

  @override
  String get fixDocumentsAction => 'Review and resubmit';

  @override
  String get statusNeedsChanges => 'Needs changes';
}
