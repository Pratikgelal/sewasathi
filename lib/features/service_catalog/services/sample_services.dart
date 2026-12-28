import '../models/service_category.dart';
import '../models/service_item.dart';

/// ILLUSTRATIVE sample data. None of the fees, documents or instructions
/// below are verified official government information.
class SampleServices {
  SampleServices._();

  static const List<String> _generalTips = [
    'Take photos in good light so every word is readable.',
    'Upload the original documents, not screenshots.',
    'Keep the originals with you in case the office asks to see them.',
  ];

  static const List<String> _officeNote = [
    'Requirements can differ by office and applicant. '
        'Please confirm with the relevant government office.',
  ];

  static const List<ServiceItem> all = [
    // ---------------- PAN ----------------
    ServiceItem(
      serviceId: 'pan_new',
      title: 'New PAN Registration',
      category: ServiceCategory.pan,
      description:
          'Apply for a Permanent Account Number (PAN) for the first time.',
      requiredDocuments: [
        'Citizenship certificate (front and back)',
        'Recent passport-size photo',
        'Proof of address',
        'Business registration certificate (if registering a business)',
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 0,
      serviceFee: 300,
    ),
    ServiceItem(
      serviceId: 'pan_correction',
      title: 'PAN Correction',
      category: ServiceCategory.pan,
      description:
          'Correct a mistake in your name, address or other PAN details.',
      requiredDocuments: [
        'Existing PAN card or PAN number',
        'Citizenship certificate (front and back)',
        'Document that proves the correct details',
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 0,
      serviceFee: 300,
    ),
    ServiceItem(
      serviceId: 'pan_replacement',
      title: 'PAN Replacement',
      category: ServiceCategory.pan,
      description: 'Get a replacement if your PAN card is lost or damaged.',
      requiredDocuments: [
        'PAN number',
        'Citizenship certificate (front and back)',
        'Recent passport-size photo',
        'Police report or application letter (if the card was lost)',
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 200,
      serviceFee: 300,
    ),
    // ---------------- Passport ----------------
    ServiceItem(
      serviceId: 'passport_new',
      title: 'New Passport Application',
      category: ServiceCategory.passport,
      description: 'Apply for your first passport.',
      requiredDocuments: [
        'Citizenship certificate (front and back)',
        'Recent passport-size photo (white background)',
        'Other applicable supporting documents',
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 5000,
      serviceFee: 500,
      expressSurcharge: 3000,
      standardDays: 21,
      expressDays: 7,
    ),
    ServiceItem(
      serviceId: 'passport_renewal',
      title: 'Passport Renewal',
      category: ServiceCategory.passport,
      description: 'Renew a passport that is expired or about to expire.',
      requiredDocuments: [
        'Existing passport',
        'Citizenship certificate (front and back)',
        'Recent passport-size photo (white background)',
        'Other applicable supporting documents',
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 5000,
      serviceFee: 500,
      expressSurcharge: 3000,
      standardDays: 21,
      expressDays: 7,
    ),
    ServiceItem(
      serviceId: 'passport_replacement',
      title: 'Passport Replacement',
      category: ServiceCategory.passport,
      description: 'Replace a lost, stolen or damaged passport.',
      requiredDocuments: [
        'Citizenship certificate (front and back)',
        'Recent passport-size photo (white background)',
        'Police report (if lost or stolen)',
        'Damaged passport (if damaged)',
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 10000,
      serviceFee: 500,
    ),
    // ---------------- Driving license ----------------
    ServiceItem(
      serviceId: 'license_new',
      title: 'New Driving License',
      category: ServiceCategory.drivingLicense,
      description: 'Apply for a new driving license.',
      requiredDocuments: [
        'Citizenship certificate (front and back)',
        'Recent passport-size photo',
        'Medical certificate',
        'Blood group report',
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 1000,
      serviceFee: 400,
      expressSurcharge: 1500,
      standardDays: 14,
      expressDays: 5,
    ),
    ServiceItem(
      serviceId: 'license_renewal',
      title: 'Driving License Renewal',
      category: ServiceCategory.drivingLicense,
      description: 'Renew a driving license that is expired or expiring soon.',
      requiredDocuments: [
        'Existing driving license',
        'Citizenship certificate (front and back)',
        'Recent passport-size photo',
        'Medical certificate',
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 1500,
      serviceFee: 400,
      expressSurcharge: 1500,
      standardDays: 14,
      expressDays: 5,
    ),
    ServiceItem(
      serviceId: 'license_replacement',
      title: 'License Replacement',
      category: ServiceCategory.drivingLicense,
      description: 'Replace a lost or damaged driving license.',
      requiredDocuments: [
        'Citizenship certificate (front and back)',
        'Recent passport-size photo',
        'Police report (if lost)',
        'Damaged license (if damaged)',
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 1500,
      serviceFee: 400,
    ),
    // ---------------- Ward ----------------
    ServiceItem(
      serviceId: 'ward_recommendation',
      title: 'Ward Recommendation Letter',
      category: ServiceCategory.ward,
      description: 'Get a recommendation letter from your ward office.',
      requiredDocuments: [
        'Citizenship certificate (front and back)',
        'Application letter stating the purpose',
        'Proof of residence',
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 100,
      serviceFee: 200,
    ),
    ServiceItem(
      serviceId: 'ward_birth_registration',
      title: 'Birth Registration Assistance',
      category: ServiceCategory.ward,
      description: 'Help registering a birth with the local ward office.',
      requiredDocuments: [
        "Parents' citizenship certificates",
        'Hospital birth record (if available)',
        "Parents' marriage certificate",
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 0,
      serviceFee: 300,
    ),
    ServiceItem(
      serviceId: 'ward_marriage_registration',
      title: 'Marriage Registration Assistance',
      category: ServiceCategory.ward,
      description: 'Help registering a marriage with the local ward office.',
      requiredDocuments: [
        "Both partners' citizenship certificates",
        'Recent passport-size photo of each partner',
        'Two witnesses with their citizenship copies',
      ],
      instructions: _generalTips,
      importantNotes: _officeNote,
      governmentFee: 0,
      serviceFee: 300,
    ),
  ];
}
