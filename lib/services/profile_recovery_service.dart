import 'dart:convert';

import 'package:studentsyncsa/data/datasources/local/hive_database.dart';

/// One-time recovery of a profile whose data was wiped by an earlier Google
/// sign-in bug. Runs once, guarded by a Hive flag, and only when the saved
/// profile is empty or a name-only shell (no address and no subjects).
class ProfileRecoveryService {
  static const _flag = 'profileRecoveryDone_v2';

  // Values recovered from Chrome's earlier stored copy of the profile.
  // Fields that were garbled by LevelDB encoding are intentionally left blank.
  static const _recovered = {
    'id': '101367534640350333179',
    'personal': {
      'title': 'Mr',
      'initials': 'CJ',
      'firstName': 'Chris',
      'lastName': 'Trollip',
      'maidenName': '',
      'gender': 'Male',
      'dateOfBirth': '1964-04-13T00:00:00.000',
      'idNumber': '6404135090080',
    },
    'contact': {
      'email': 'gabrieltrollip200@gmail.com',
      'phone': '0834684949',
      'workPhone': '0835555555',
    },
    'address': {
      'address': '28 Virginia Road',
      'addressLine2': 'The Hill',
      'addressLine3': 'Johannesburg',
      'province': 'Gauteng',
      'postalCode': '2197',
      'postalAddress': '28 Virginia Road',
    },
    'demographic': {
      'nationality': 'SA Citizen',
      'countryOfBirth': 'South Africa',
      'homeLanguage': 'ENGLISH',
      'populationGroup': 'White',
      'maritalStatus': 'Divorced',
    },
    'status': {
      'disabilityStatus': 'No',
      'bursaryRequired': 'Yes',
      'employmentStatus': '',
    },
    'school': {
      'schoolName': 'GLENVISTA HIGH SCHOOL',
      'currentGrade': '10',
      'yearOfMatric': '2026',
      'currentlyDoing': 'studying at',
      'studiedPreviously': 'No',
    },
    'nextOfKin': {
      'name': 'Laura Buy',
      'mobilePhone': '',
      'homePhone': '',
      'workPhone': '',
      'addressLine1': '20 Alon',
      'addressLine2': 'Blairgowrie',
      'addressLine3': '',
      'addressLine4': '',
      'postalCode': '',
      'email': '',
    },
    'accountContact': {
      'name': 'Chris',
      'mobilePhone': '',
      'homePhone': '',
      'addressLine1': '',
      'addressLine2': '',
      'addressLine3': '',
      'addressLine4': '',
      'postalCode': '',
      'email': '',
    },
    'results': {
      'matricYear': 2026,
      'applicationLevel': '',
      'upgrading': '',
      'matricType': 'NTC3/N3/NSC',
      'examinationNumber': '',
      'schoolLeavingCertificate': 'NTC3/N3/NSC',
      'subjects': [],
    },
    'qualification': {
      'academicYear': 2026,
      'choices': [
        {
          'faculty': 'HUMANITIES, SOCIAL SCIENCES AND',
          'programme': 'BUSINESS ADMINISTRATION',
        },
      ],
      'applicationPeriod': '1ST YEAR',
      'studyMode': 'FULL-TIME',
      'studyTiming': '',
    },
    'agreement': {
      'loginPin': '12345',
      'acceptanceStatus': '',
    },
    'uploadedDocuments': ['OIP.jpg', 'Screenshot 2020-11-19 194303'],
    'grade11Subjects': [],
    'grade12Subjects': [],
    'preferredUniversities': [],
    'preferredCourses': [],
    'careerInterests': [],
    'onboardingComplete': true,
    'createdAt': '2026-11-27T15:34:55.671',
    'updatedAt': '2026-11-28T18:00:00.000',
  };

  static Future<void> run() async {
    try {
      // Only ever run once.
      if (HiveDatabase.settings.get(_flag) == 'true') return;
      await HiveDatabase.settings.put(_flag, 'true');

      final raw = HiveDatabase.profile.get('profile');
      bool needsRecovery = true;
      if (raw != null && raw.isNotEmpty) {
        final Map<String, dynamic> p = jsonDecode(raw) as Map<String, dynamic>;
        final address = (p['address'] as Map?)?['address']?.toString() ?? '';
        final subjects = (p['grade12Subjects'] as List?)?.length ?? 0;
        // A complete profile already has an address — leave it alone.
        if (address.isNotEmpty || subjects > 0) needsRecovery = false;
      }
      if (!needsRecovery) return;

      await HiveDatabase.profile.put('profile', jsonEncode(_recovered));
    } catch (_) {
      // Recovery must never prevent the app from starting.
    }
  }
}
