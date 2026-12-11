// lib/data/jobs/firestore_job_mapping.dart
//
// Firestore documents of jobs, quotes, invites and matches <-> the job models.
// The models carry no Firestore type; this file (and the Firestore adapter)
// are the only readers and writers of the document shape. Timestamps become
// UTC instants; a document that cannot be read maps to null.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:photobooking/data/jobs/job.dart';
import 'package:photobooking/data/jobs/quote.dart';

DateTime? _date(Object? val) {
  if (val is Timestamp) return val.toDate().toUtc();
  if (val is DateTime) return val.toUtc();
  if (val is String) return DateTime.tryParse(val)?.toUtc();
  return null;
}

/// Safe deserialization from Firestore data.
Job? jobFromFirestore(String id, Map<String, dynamic>? data) {
  if (data == null) return null;
  try {
    final customerRaw = data['customer'];
    final customer = customerRaw is Map<String, dynamic>
        ? JobCustomer.fromJson(customerRaw)
        : const JobCustomer(name: '');

    final scheduleRaw = data['schedule'];
    final schedule = scheduleRaw is Map<String, dynamic>
        ? JobSchedule.fromJson(scheduleRaw)
        : const JobSchedule(kind: ScheduleKind.fixed, durationMinutes: 60);

    final areaRaw = data['area'];
    final area = areaRaw is Map<String, dynamic>
        ? JobArea.fromJson(areaRaw)
        : const JobArea(
            areaId: '',
            name: '',
            city: '',
            cityKey: '',
            lat: 0.0,
            lng: 0.0,
            geohash5: '',
          );

    final budgetRaw = data['budget'];
    final budget = budgetRaw is Map<String, dynamic>
        ? JobBudget.fromJson(budgetRaw)
        : null;

    final wantsRaw = data['wants'];
    final wants = wantsRaw is Map<String, dynamic>
        ? JobWants.fromJson(wantsRaw)
        : const JobWants();

    final referencesRaw = data['references'];
    final references = <JobReference>[];
    if (referencesRaw is List) {
      for (final r in referencesRaw) {
        if (r is Map<String, dynamic>) {
          references.add(JobReference.fromJson(r));
        }
      }
    }

    final recentRaw = data['recentQuoters'];
    final recentQuoters = <RecentQuoter>[];
    if (recentRaw is List) {
      for (final r in recentRaw) {
        if (r is Map<String, dynamic>) {
          recentQuoters.add(RecentQuoter.fromJson(r));
        }
      }
    }

    final checkoutRaw = data['checkout'];
    final checkout = checkoutRaw is Map<String, dynamic>
        ? JobCheckout.fromJson({
          ...checkoutRaw,
          'expiresAt': _date(checkoutRaw['expiresAt']),
        })
        : null;

    final awardedToRaw = data['awardedTo'];
    final awardedTo = awardedToRaw is Map<String, dynamic>
        ? AwardedTo.fromJson(awardedToRaw)
        : null;

    final quoteDeadline =
        _date(data['quoteDeadline']) ?? DateTime.now().toUtc();
    final createdAt =
        _date(data['createdAt']) ?? DateTime.now().toUtc();
    final updatedAt = _date(data['updatedAt']) ?? createdAt;

    return Job(
      id: id,
      customerId: data['customerId'] as String? ?? '',
      customer: customer,
      specialtyId: data['specialtyId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      references: references,
      schedule: schedule,
      dayFrom: data['dayFrom'] as String? ?? '',
      dayTo: data['dayTo'] as String? ?? '',
      area: area,
      budget: budget,
      wants: wants,
      allowedProviders: AllowedProviders.fromCode(data['allowedProviders'] as String?),
      quoteDeadline: quoteDeadline,
      extended: data['extended'] == true,
      status: JobStatus.fromCode(data['status'] as String?),
      quoteCount: (data['quoteCount'] as num?)?.toInt() ?? 0,
      newQuoteCount: (data['newQuoteCount'] as num?)?.toInt() ?? 0,
      viewCount: (data['viewCount'] as num?)?.toInt() ?? 0,
      inviteCount: (data['inviteCount'] as num?)?.toInt() ?? 0,
      matchCount: (data['matchCount'] as num?)?.toInt() ?? 0,
      recentQuoters: recentQuoters,
      awardedQuoteId: data['awardedQuoteId'] as String?,
      bookingId: data['bookingId'] as String?,
      awardedTo: awardedTo,
      checkout: checkout,
      expiringNotifiedAt: _date(data['expiringNotifiedAt']),
      closedAt: _date(data['closedAt']),
      referencesPurgeAfter: _date(data['referencesPurgeAfter']),
      quotesSeenAt: _date(data['quotesSeenAt']),
      version: (data['version'] as num?)?.toInt() ?? 1,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  } catch (_) {
    return null;
  }
}

Quote? quoteFromFirestore(String id, Map<String, dynamic>? data) {
  if (data == null) return null;
  try {
    final pRaw = data['photographer'];
    final photographer = pRaw is Map<String, dynamic>
        ? QuoteProvider.fromJson(pRaw)
        : const QuoteProvider(name: '', providerType: ProviderType.individual);

    final termsRaw = data['terms'];
    final terms = termsRaw is Map<String, dynamic>
        ? QuoteTerms.fromJson(termsRaw)
        : const QuoteTerms(price: 0, durationMinutes: 60);

    final maRaw = data['milestoneAmounts'];
    final milestoneAmounts = maRaw is Map<String, dynamic>
        ? QuoteMilestoneAmounts.fromJson(maRaw)
        : const QuoteMilestoneAmounts(shoot: 0, delivery: 0);

    final propRaw = data['proposal'];
    final proposal = propRaw is Map<String, dynamic>
        ? QuoteProposal.fromJson(propRaw)
        : const QuoteProposal(day: '', start: '', end: '');

    final albumRaw = data['album'];
    final album = albumRaw is Map<String, dynamic>
        ? QuoteAlbum.fromJson(albumRaw)
        : null;

    final createdAt = _date(data['createdAt']) ?? DateTime.now().toUtc();
    final updatedAt = _date(data['updatedAt']) ?? createdAt;

    return Quote(
      id: id,
      jobId: data['jobId'] as String? ?? '',
      photographerId: data['photographerId'] as String? ?? id,
      customerId: data['customerId'] as String? ?? '',
      jobTitle: data['jobTitle'] as String? ?? '',
      photographer: photographer,
      basedOnServiceId: data['basedOnServiceId'] as String?,
      terms: terms,
      milestoneAmounts: milestoneAmounts,
      proposal: proposal,
      message: data['message'] as String? ?? '',
      albumId: data['albumId'] as String?,
      album: album,
      invited: data['invited'] == true,
      fit: (data['fit'] as num?)?.toInt() ?? 0,
      status: QuoteStatus.fromCode(data['status'] as String?),
      notSelectedReason: data['notSelectedReason'] as String?,
      autoWithdrawn: data['autoWithdrawn'] == true,
      declineReason: data['declineReason'] as String?,
      bookingId: data['bookingId'] as String?,
      withdrawnAt: _date(data['withdrawnAt']),
      version: (data['version'] as num?)?.toInt() ?? 1,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  } catch (_) {
    return null;
  }
}

JobInvite? jobInviteFromFirestore(String id, Map<String, dynamic>? data) {
  if (data == null) return null;
  return JobInvite(
    id: id,
    jobId: data['jobId'] as String? ?? '',
    photographerId: data['photographerId'] as String? ?? id,
    customerId: data['customerId'] as String? ?? '',
    fit: (data['fit'] as num?)?.toInt() ?? 0,
    jobStatus: data['jobStatus'] as String? ?? 'open',
    createdAt: _date(data['createdAt']) ?? DateTime.now().toUtc(),
    seenAt: _date(data['seenAt']),
  );
}

JobMatch? jobMatchFromFirestore(String id, Map<String, dynamic>? data) {
  if (data == null) return null;
  return JobMatch(
    id: id,
    jobId: data['jobId'] as String? ?? '',
    photographerId: data['photographerId'] as String? ?? id,
    fit: (data['fit'] as num?)?.toInt() ?? 0,
    jobStatus: data['jobStatus'] as String? ?? 'open',
    createdAt: _date(data['createdAt']) ?? DateTime.now().toUtc(),
  );
}

extension JobFirestore on Job {
  Map<String, dynamic> toFirestore() => {
    'customerId': customerId,
    'customer': customer.toJson(),
    'specialtyId': specialtyId,
    'title': title,
    'description': description,
    'references': references.map((r) => r.toJson()).toList(),
    'schedule': schedule.toJson(),
    'dayFrom': dayFrom,
    'dayTo': dayTo,
    'area': area.toJson(),
    if (budget != null) 'budget': budget!.toJson() else 'budget': null,
    'wants': wants.toJson(),
    'allowedProviders': allowedProviders.code,
    'quoteDeadline': Timestamp.fromDate(quoteDeadline),
    'extended': extended,
    'status': status.code,
    'quoteCount': quoteCount,
    'newQuoteCount': newQuoteCount,
    'viewCount': viewCount,
    'inviteCount': inviteCount,
    'matchCount': matchCount,
    'recentQuoters': recentQuoters.map((r) => r.toJson()).toList(),
    'awardedQuoteId': awardedQuoteId,
    'bookingId': bookingId,
    if (awardedTo != null) 'awardedTo': awardedTo!.toJson() else 'awardedTo': null,
    if (checkout != null) 'checkout': {
      'quoteId': checkout!.quoteId,
      'bookingId': checkout!.bookingId,
      'expiresAt': Timestamp.fromDate(checkout!.expiresAt),
    } else 'checkout': null,
    'expiringNotifiedAt': expiringNotifiedAt != null ? Timestamp.fromDate(expiringNotifiedAt!) : null,
    'closedAt': closedAt != null ? Timestamp.fromDate(closedAt!) : null,
    'referencesPurgeAfter': referencesPurgeAfter != null ? Timestamp.fromDate(referencesPurgeAfter!) : null,
    'quotesSeenAt': quotesSeenAt != null ? Timestamp.fromDate(quotesSeenAt!) : null,
    'version': version,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };
}

extension QuoteFirestore on Quote {
  Map<String, dynamic> toFirestore() => {
    'jobId': jobId,
    'photographerId': photographerId,
    'customerId': customerId,
    'jobTitle': jobTitle,
    'photographer': photographer.toJson(),
    'basedOnServiceId': basedOnServiceId,
    'terms': terms.toJson(),
    'milestoneAmounts': milestoneAmounts.toJson(),
    'proposal': proposal.toJson(),
    'message': message,
    'albumId': albumId,
    'album': album?.toJson(),
    'invited': invited,
    'fit': fit,
    'status': status.code,
    'notSelectedReason': notSelectedReason,
    'autoWithdrawn': autoWithdrawn,
    'declineReason': declineReason,
    'bookingId': bookingId,
    'withdrawnAt': withdrawnAt != null ? Timestamp.fromDate(withdrawnAt!) : null,
    'version': version,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };
}
