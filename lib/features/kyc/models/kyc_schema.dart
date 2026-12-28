/// How a KYC form field is shown and checked.
enum KycFieldType { text, date, dropdown, phone, email, number, multiline }

class KycField {
  const KycField({
    required this.key,
    required this.label,
    required this.section,
    this.type = KycFieldType.text,
    this.isRequired = true,
    this.options = const [],
    this.hint,
  });

  final String key;
  final String label;
  final String section;
  final KycFieldType type;
  final bool isRequired;
  final List<String> options;
  final String? hint;
}

class KycDocumentDef {
  const KycDocumentDef({required this.key, required this.label});

  /// Stored in Firestore as `\<key>Path`.
  final String key;
  final String label;
}

/// ONE list describes every KYC detail. The customer form, the status view
/// and the admin review screen all read it, so the admin always sees every
/// detail the customer was asked for.
class KycSchema {
  KycSchema._();

  static const List<String> sections = [
    'Personal details',
    'Family details',
    'Citizenship details',
    'Permanent address',
    'Temporary address',
    'Contact details',
    'Emergency contact',
  ];

  static const List<String> provinces = [
    'Koshi',
    'Madhesh',
    'Bagmati',
    'Gandaki',
    'Lumbini',
    'Karnali',
    'Sudurpashchim',
  ];

  static const List<KycField> fields = [
    // Personal
    KycField(
      key: 'fullName',
      label: 'Full name (as on citizenship)',
      section: 'Personal details',
    ),
    KycField(
      key: 'dateOfBirth',
      label: 'Date of birth',
      section: 'Personal details',
      type: KycFieldType.date,
    ),
    KycField(
      key: 'gender',
      label: 'Gender',
      section: 'Personal details',
      type: KycFieldType.dropdown,
      options: ['Male', 'Female', 'Other'],
    ),
    KycField(
      key: 'maritalStatus',
      label: 'Marital status',
      section: 'Personal details',
      type: KycFieldType.dropdown,
      options: ['Single', 'Married', 'Divorced', 'Widowed'],
    ),
    KycField(
      key: 'nationality',
      label: 'Nationality',
      section: 'Personal details',
    ),
    KycField(
      key: 'occupation',
      label: 'Occupation',
      section: 'Personal details',
    ),
    // Family
    KycField(
      key: 'fatherName',
      label: "Father's full name",
      section: 'Family details',
    ),
    KycField(
      key: 'motherName',
      label: "Mother's full name",
      section: 'Family details',
    ),
    KycField(
      key: 'grandfatherName',
      label: "Grandfather's full name",
      section: 'Family details',
    ),
    KycField(
      key: 'spouseName',
      label: "Spouse's full name (if married)",
      section: 'Family details',
      isRequired: false,
    ),
    // Citizenship
    KycField(
      key: 'citizenshipNumber',
      label: 'Citizenship certificate number',
      section: 'Citizenship details',
    ),
    KycField(
      key: 'citizenshipIssueDistrict',
      label: 'Issued from district',
      section: 'Citizenship details',
    ),
    KycField(
      key: 'citizenshipIssueDate',
      label: 'Issue date',
      section: 'Citizenship details',
      type: KycFieldType.date,
    ),
    // Permanent address
    KycField(
      key: 'permanentProvince',
      label: 'Province',
      section: 'Permanent address',
      type: KycFieldType.dropdown,
      options: provinces,
    ),
    KycField(
      key: 'permanentDistrict',
      label: 'District',
      section: 'Permanent address',
    ),
    KycField(
      key: 'permanentMunicipality',
      label: 'Municipality / Rural municipality',
      section: 'Permanent address',
    ),
    KycField(
      key: 'permanentWard',
      label: 'Ward number',
      section: 'Permanent address',
      type: KycFieldType.number,
    ),
    KycField(
      key: 'permanentTole',
      label: 'Tole / Street',
      section: 'Permanent address',
      isRequired: false,
    ),
    // Temporary address
    KycField(
      key: 'temporaryAddress',
      label: 'Current address (if different from permanent)',
      section: 'Temporary address',
      type: KycFieldType.multiline,
      isRequired: false,
    ),
    // Contact
    KycField(
      key: 'phone',
      label: 'Mobile number',
      section: 'Contact details',
      type: KycFieldType.phone,
    ),
    KycField(
      key: 'email',
      label: 'Email address',
      section: 'Contact details',
      type: KycFieldType.email,
    ),
    // Emergency
    KycField(
      key: 'emergencyName',
      label: 'Contact person name',
      section: 'Emergency contact',
    ),
    KycField(
      key: 'emergencyRelation',
      label: 'Relationship',
      section: 'Emergency contact',
    ),
    KycField(
      key: 'emergencyPhone',
      label: 'Contact person mobile',
      section: 'Emergency contact',
      type: KycFieldType.phone,
    ),
  ];

  static const List<KycDocumentDef> documents = [
    KycDocumentDef(
      key: 'citizenshipFront',
      label: 'Citizenship certificate (front)',
    ),
    KycDocumentDef(
      key: 'citizenshipBack',
      label: 'Citizenship certificate (back)',
    ),
    KycDocumentDef(key: 'photo', label: 'Recent passport-size photo'),
  ];
}
