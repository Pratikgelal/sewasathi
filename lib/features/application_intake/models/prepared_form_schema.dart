/// One line of the form that staff fill in on the customer's behalf.
class PreparedFormField {
  const PreparedFormField({
    required this.key,
    required this.label,
    this.kycKey,
    this.dataKey,
    this.isRequired = true,
  });

  final String key;
  final String label;

  /// Where the starting value comes from: the customer's KYC snapshot...
  final String? kycKey;

  /// ...or the application form answers.
  final String? dataKey;
  final bool isRequired;
}

/// The details staff copy onto the official government form (US-18).
/// Values start pre-filled from the customer's KYC and application answers,
/// so staff only check and correct them.
class PreparedFormSchema {
  PreparedFormSchema._();

  static const List<PreparedFormField> fields = [
    PreparedFormField(key: 'fullName', label: 'Full name', kycKey: 'fullName'),
    PreparedFormField(
      key: 'dateOfBirth',
      label: 'Date of birth',
      kycKey: 'dateOfBirth',
    ),
    PreparedFormField(key: 'gender', label: 'Gender', kycKey: 'gender'),
    PreparedFormField(
      key: 'maritalStatus',
      label: 'Marital status',
      kycKey: 'maritalStatus',
    ),
    PreparedFormField(
      key: 'nationality',
      label: 'Nationality',
      kycKey: 'nationality',
    ),
    PreparedFormField(
      key: 'fatherName',
      label: "Father's full name",
      kycKey: 'fatherName',
    ),
    PreparedFormField(
      key: 'motherName',
      label: "Mother's full name",
      kycKey: 'motherName',
    ),
    PreparedFormField(
      key: 'grandfatherName',
      label: "Grandfather's full name",
      kycKey: 'grandfatherName',
    ),
    PreparedFormField(
      key: 'spouseName',
      label: "Spouse's full name",
      kycKey: 'spouseName',
      isRequired: false,
    ),
    PreparedFormField(
      key: 'citizenshipNumber',
      label: 'Citizenship number',
      kycKey: 'citizenshipNumber',
    ),
    PreparedFormField(
      key: 'citizenshipIssueDistrict',
      label: 'Citizenship issued from',
      kycKey: 'citizenshipIssueDistrict',
    ),
    PreparedFormField(
      key: 'citizenshipIssueDate',
      label: 'Citizenship issue date',
      kycKey: 'citizenshipIssueDate',
    ),
    PreparedFormField(
      key: 'permanentProvince',
      label: 'Permanent province',
      kycKey: 'permanentProvince',
    ),
    PreparedFormField(
      key: 'permanentDistrict',
      label: 'Permanent district',
      kycKey: 'permanentDistrict',
    ),
    PreparedFormField(
      key: 'permanentMunicipality',
      label: 'Municipality / rural municipality',
      kycKey: 'permanentMunicipality',
    ),
    PreparedFormField(
      key: 'permanentWard',
      label: 'Ward number',
      kycKey: 'permanentWard',
    ),
    PreparedFormField(
      key: 'permanentTole',
      label: 'Tole / street',
      kycKey: 'permanentTole',
      isRequired: false,
    ),
    PreparedFormField(
      key: 'temporaryAddress',
      label: 'Current address',
      kycKey: 'temporaryAddress',
      isRequired: false,
    ),
    PreparedFormField(
      key: 'occupation',
      label: 'Occupation',
      kycKey: 'occupation',
    ),
    PreparedFormField(
      key: 'phone',
      label: 'Mobile number',
      dataKey: 'contactPhone',
      kycKey: 'phone',
    ),
    PreparedFormField(key: 'email', label: 'Email address', kycKey: 'email'),
    PreparedFormField(
      key: 'preferredOffice',
      label: 'Government office / district',
      dataKey: 'preferredOffice',
    ),
    PreparedFormField(
      key: 'existingDocumentNumber',
      label: 'Existing document number',
      dataKey: 'existingDocumentNumber',
      isRequired: false,
    ),
    PreparedFormField(
      key: 'purpose',
      label: 'Purpose of application',
      dataKey: 'purpose',
    ),
  ];
}
