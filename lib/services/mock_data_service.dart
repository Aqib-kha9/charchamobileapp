import '../models/app_user.dart';
import '../models/civic_alert.dart';
import '../models/department.dart';
import '../models/heatmap_zone.dart';
import '../models/issue.dart';
import '../models/timeline_event.dart';

/// Mock data service for CHARCHA.
/// Provides realistic demo data for the hackathon MVP.
/// Will be replaced by real API calls once the backend is implemented.
class MockDataService {
  MockDataService._();

  // =====================
  // Current User (Citizen)
  // =====================
  static AppUser get currentUser => const AppUser(
        id: 'u1',
        name: 'Aarav Sharma',
        email: 'aarav.sharma@email.com',
        role: 'citizen',
        phone: '+91 98765 43210',
        reportsSubmitted: 18,
        issuesResolved: 11,
        areaName: 'Indiranagar, Lucknow',
        impactScore: 287,
        verificationsSubmitted: 14,
        confirmationsSubmitted: 22,
      );

  // =====================
  // Authority User
  // =====================
  static AppUser get authorityUser => const AppUser(
        id: 'a1',
        name: 'Rajesh Verma',
        email: 'rverma@lucknowmc.gov.in',
        role: 'authority',
        department: 'Nagar Nigam Lucknow',
        phone: '+91 94150 11223',
        reportsSubmitted: 0,
        issuesResolved: 142,
        areaName: 'Lucknow Municipal Corporation',
        impactScore: 640,
        verificationsSubmitted: 0,
        confirmationsSubmitted: 0,
      );

  // =====================
  // Issues (Community Feed)
  // =====================
  static List<Issue> get issues => [
        Issue(
          id: 'i1',
          title: 'Large pothole on MG Road causing accidents',
          description:
              'A deep pothole near the MG Road signal has been causing two-wheelers to skid. Multiple minor accidents reported in the last week. Needs urgent filling.',
          category: 'Pothole',
          severity: 'High',
          status: 'In Progress',
          imageUrl: 'https://images.unsplash.com/photo-1597007030739-6d2e7172ee5b?w=800',
          latitude: 26.8467,
          longitude: 80.9462,
          areaName: 'MG Road, Hazratganj',
          suggestedDepartment: 'PWD',
          assignedDepartment: 'PWD',
          isAnonymous: false,
          reporterName: 'Priya Gupta',
          confirmationCount: 34,
          supportCount: 156,
          createdAt: DateTime.now().subtract(const Duration(hours: 6)),
          updatedAt: DateTime.now().subtract(const Duration(hours: 1)),
          hasConfirmed: false,
          hasSupported: true,
          priorityScore: 82,
          timeline: [
            TimelineEvent(
              status: 'Reported',
              note: 'Issue reported by citizen with photo evidence',
              updatedByName: 'Priya Gupta',
              timestamp: DateTime.now().subtract(const Duration(hours: 6)),
            ),
            TimelineEvent(
              status: 'Verified',
              note: 'Issue verified by 34 community confirmations',
              updatedByName: 'System',
              timestamp: DateTime.now().subtract(const Duration(hours: 4)),
            ),
            TimelineEvent(
              status: 'Assigned',
              note: 'Assigned to PWD Lucknow',
              updatedByName: 'System',
              timestamp: DateTime.now().subtract(const Duration(hours: 3)),
            ),
            TimelineEvent(
              status: 'In Progress',
              note: 'Repair team dispatched to location',
              updatedByName: 'Rajesh Verma',
              timestamp: DateTime.now().subtract(const Duration(hours: 1)),
            ),
          ],
        ),
        Issue(
          id: 'i2',
          title: 'Garbage pile near community park entrance',
          description:
              'Garbage has not been collected for 5 days near the Indiranagar park. Foul smell and risk of disease outbreak. Children play in this area daily.',
          category: 'Garbage',
          severity: 'Medium',
          status: 'Reported',
          imageUrl: 'https://images.unsplash.com/photo-1604188330237-9a5f7c6a4e7e?w=800',
          latitude: 26.8512,
          longitude: 80.9485,
          areaName: 'Indiranagar Park',
          suggestedDepartment: 'Nagar Nigam',
          isAnonymous: true,
          confirmationCount: 12,
          supportCount: 47,
          createdAt: DateTime.now().subtract(const Duration(hours: 12)),
          updatedAt: DateTime.now().subtract(const Duration(hours: 12)),
          priorityScore: 38,
          timeline: [
            TimelineEvent(
              status: 'Reported',
              note: 'Issue reported anonymously',
              updatedByName: 'Community Member',
              timestamp: DateTime.now().subtract(const Duration(hours: 12)),
            ),
          ],
        ),
        Issue(
          id: 'i3',
          title: 'Streetlight broken on entire lane',
          description:
              'The streetlight on Lane 3, Gomti Nagar has been non-functional for 2 weeks. Area is pitch dark at night, safety concern for women and elderly.',
          category: 'Broken Streetlight',
          severity: 'High',
          status: 'Resolved',
          imageUrl: 'https://images.unsplash.com/photo-1517411032315-54ef2ad1c2b1?w=800',
          latitude: 26.8520,
          longitude: 80.9500,
          areaName: 'Lane 3, Gomti Nagar',
          suggestedDepartment: 'Electricity Department',
          assignedDepartment: 'Electricity Department',
          isAnonymous: false,
          reporterName: 'Mohit Singh',
          confirmationCount: 28,
          supportCount: 89,
          createdAt: DateTime.now().subtract(const Duration(days: 5)),
          updatedAt: DateTime.now().subtract(const Duration(hours: 20)),
          hasConfirmed: true,
          hasSupported: true,
          priorityScore: 64,
          resolutionImageUrl:
              'https://images.unsplash.com/photo-1517411032315-54ef2ad1c2b1?w=800&sat=-100',
          resolutionNote:
              'Streetlight replaced with new LED unit. Tested and working. Area now well-lit at night.',
          hasVerifiedResolution: false,
          resolutionVerifications: 23,
          resolutionDisputes: 2,
          timeline: [
            TimelineEvent(
              status: 'Reported',
              note: 'Issue reported with photo',
              updatedByName: 'Mohit Singh',
              timestamp: DateTime.now().subtract(const Duration(days: 5)),
            ),
            TimelineEvent(
              status: 'Verified',
              note: 'Verified by 28 community confirmations',
              updatedByName: 'System',
              timestamp: DateTime.now().subtract(const Duration(days: 4)),
            ),
            TimelineEvent(
              status: 'Assigned',
              note: 'Assigned to Electricity Department',
              updatedByName: 'System',
              timestamp: DateTime.now().subtract(const Duration(days: 3)),
            ),
            TimelineEvent(
              status: 'In Progress',
              note: 'Electrician team dispatched',
              updatedByName: 'Rajesh Verma',
              timestamp: DateTime.now().subtract(const Duration(days: 2)),
            ),
            TimelineEvent(
              status: 'Resolved',
              note: 'Streetlight replaced and tested. After photo uploaded.',
              updatedByName: 'Rajesh Verma',
              timestamp: DateTime.now().subtract(const Duration(hours: 20)),
            ),
          ],
        ),
        Issue(
          id: 'i4',
          title: 'Water leakage from main pipeline',
          description:
              'Continuous water leakage from the main pipeline near Charbagh station. Wasting thousands of liters daily. Road is waterlogged.',
          category: 'Water Leakage',
          severity: 'Critical',
          status: 'Assigned',
          imageUrl: 'https://images.unsplash.com/photo-1541252260730-0412e8e2108e?w=800',
          latitude: 26.8390,
          longitude: 80.9340,
          areaName: 'Charbagh Station Road',
          suggestedDepartment: 'Jal Nigam',
          assignedDepartment: 'Jal Nigam',
          isAnonymous: false,
          reporterName: 'Sneha Reddy',
          confirmationCount: 56,
          supportCount: 203,
          createdAt: DateTime.now().subtract(const Duration(hours: 18)),
          updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
          hasConfirmed: true,
          hasSupported: false,
          priorityScore: 95,
          timeline: [
            TimelineEvent(
              status: 'Reported',
              note: 'Critical issue reported',
              updatedByName: 'Sneha Reddy',
              timestamp: DateTime.now().subtract(const Duration(hours: 18)),
            ),
            TimelineEvent(
              status: 'Verified',
              note: 'Verified by 56 confirmations - high priority',
              updatedByName: 'System',
              timestamp: DateTime.now().subtract(const Duration(hours: 15)),
            ),
            TimelineEvent(
              status: 'Assigned',
              note: 'Assigned to Jal Nigam - urgent',
              updatedByName: 'System',
              timestamp: DateTime.now().subtract(const Duration(hours: 2)),
            ),
          ],
        ),
        Issue(
          id: 'i5',
          title: 'Damaged footpath near school',
          description:
              'Footpath tiles are broken and uneven near City Montessori School. Risk of tripping for school children. Needs immediate repair.',
          category: 'Public Infrastructure Damage',
          severity: 'Medium',
          status: 'Verified',
          imageUrl: 'https://images.unsplash.com/photo-1531176175280-33e81d6b6a7e?w=800',
          latitude: 26.8600,
          longitude: 80.9550,
          areaName: 'Station Road, Aliganj',
          suggestedDepartment: 'Nagar Nigam',
          isAnonymous: true,
          confirmationCount: 19,
          supportCount: 62,
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
          updatedAt: DateTime.now().subtract(const Duration(hours: 20)),
          priorityScore: 45,
          timeline: [
            TimelineEvent(
              status: 'Reported',
              note: 'Issue reported anonymously',
              updatedByName: 'Community Member',
              timestamp: DateTime.now().subtract(const Duration(days: 2)),
            ),
            TimelineEvent(
              status: 'Verified',
              note: 'Verified by 19 community confirmations',
              updatedByName: 'System',
              timestamp: DateTime.now().subtract(const Duration(hours: 20)),
            ),
          ],
        ),
        Issue(
          id: 'i6',
          title: 'Overflowing drain causing waterlogging',
          description:
              'Drain near Aminabad market is overflowing onto the road. Dirty water causing health hazard and traffic disruption.',
          category: 'Water Leakage',
          severity: 'High',
          status: 'In Progress',
          imageUrl: 'https://images.unsplash.com/photo-1574359411659-8b1c2c0a5e7e?w=800',
          latitude: 26.8470,
          longitude: 80.9400,
          areaName: 'Aminabad Market',
          suggestedDepartment: 'Nagar Nigam',
          assignedDepartment: 'Nagar Nigam',
          isAnonymous: false,
          reporterName: 'Vikram Patel',
          confirmationCount: 41,
          supportCount: 128,
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
          updatedAt: DateTime.now().subtract(const Duration(hours: 5)),
          priorityScore: 71,
          timeline: [
            TimelineEvent(
              status: 'Reported',
              note: 'Issue reported',
              updatedByName: 'Vikram Patel',
              timestamp: DateTime.now().subtract(const Duration(days: 3)),
            ),
            TimelineEvent(
              status: 'Verified',
              note: 'Verified by 41 confirmations',
              updatedByName: 'System',
              timestamp: DateTime.now().subtract(const Duration(days: 2)),
            ),
            TimelineEvent(
              status: 'Assigned',
              note: 'Assigned to Nagar Nigam',
              updatedByName: 'System',
              timestamp: DateTime.now().subtract(const Duration(days: 2)),
            ),
            TimelineEvent(
              status: 'In Progress',
              note: 'Drain cleaning in progress',
              updatedByName: 'Rajesh Verma',
              timestamp: DateTime.now().subtract(const Duration(hours: 5)),
            ),
          ],
        ),
      ];

  // =====================
  // Departments (Authority Directory)
  // =====================
  static List<Department> get departments => [
        const Department(
          id: 'd1',
          name: 'Nagar Nigam Lucknow',
          responsibilityArea: 'Sanitation, Garbage Collection, Drainage, Roads',
          description: 'Lucknow Municipal Corporation handles city sanitation, waste management, drainage, and local road maintenance.',
          phone: '+91 522 2654 321',
          email: 'contact@lucknowmc.gov.in',
          website: 'https://lucknowmc.gov.in',
          address: 'Lalbagh, Lucknow, UP 226001',
          handledCategories: ['Garbage', 'Public Infrastructure Damage', 'Water Leakage'],
          serviceArea: 'Lucknow City',
          issueCount: 248,
        ),
        const Department(
          id: 'd2',
          name: 'Public Works Department (PWD)',
          responsibilityArea: 'Roads, Bridges, Highways, Potholes',
          description: 'PWD Uttar Pradesh is responsible for construction and maintenance of state highways and major roads.',
          phone: '+91 522 2287 654',
          email: 'ce-pwd-up@up.gov.in',
          website: 'https://pwd.up.gov.in',
          address: 'Nirman Bhawan, Lucknow, UP 226001',
          handledCategories: ['Pothole', 'Public Infrastructure Damage'],
          serviceArea: 'Uttar Pradesh',
          issueCount: 156,
        ),
        const Department(
          id: 'd3',
          name: 'Jal Nigam Uttar Pradesh',
          responsibilityArea: 'Water Supply, Pipelines, Leakage',
          description: 'Jal Nigam manages water supply infrastructure, pipeline maintenance, and water leakage repairs across UP.',
          phone: '+91 522 2234 567',
          email: 'info@jalnigamup.gov.in',
          website: 'https://jalnigam.up.nic.in',
          address: '7-Star House, Vidhan Sabha Marg, Lucknow, UP 226001',
          handledCategories: ['Water Leakage'],
          serviceArea: 'Uttar Pradesh',
          issueCount: 89,
        ),
        const Department(
          id: 'd4',
          name: 'Lucknow Electricity Supply (LES)',
          responsibilityArea: 'Streetlights, Power Supply, Electrical Faults',
          description: 'LES handles streetlight maintenance, power supply, and electrical infrastructure in Lucknow.',
          phone: '1912',
          email: 'support@lesltd.in',
          website: 'https://lesltd.in',
          address: 'Shakti Bhawan, Ashok Marg, Lucknow, UP 226001',
          handledCategories: ['Broken Streetlight'],
          serviceArea: 'Lucknow City',
          issueCount: 73,
        ),
        const Department(
          id: 'd5',
          name: 'Traffic Police Lucknow',
          responsibilityArea: 'Traffic Management, Signals, Parking',
          description: 'Lucknow Traffic Police manages traffic flow, signal maintenance, and parking enforcement.',
          phone: '+91 522 2456 789',
          email: 'traffic-lko@uppolice.gov.in',
          website: 'https://uppolice.gov.in',
          address: 'Traffic HQ, Hazratganj, Lucknow, UP 226001',
          handledCategories: ['Public Infrastructure Damage'],
          serviceArea: 'Lucknow City',
          issueCount: 34,
        ),
      ];

  // =====================
  // Dashboard Stats (Authority)
  // =====================
  static Map<String, int> get dashboardStats => {
        'total': 600,
        'active': 342,
        'resolved': 248,
        'highPriority': 47,
        'reported': 156,
        'verified': 89,
        'assigned': 52,
        'inProgress': 45,
        // ── Phase 2: AI Priority Scoring breakdown ──
        'critical': 12,
        'high': 35,
        'medium': 68,
        'low': 227,
      };

  // =====================
  // Civic Alerts (Phase 2)
  // =====================
  static List<CivicAlert> get alerts => [
        CivicAlert(
          id: 'al1',
          title: 'Water Supply Disruption',
          message:
              'Water supply will be disrupted in Indiranagar and nearby areas from 10 AM to 4 PM today due to pipeline maintenance by Jal Nigam.',
          type: 'outage',
          areaName: 'Indiranagar, Lucknow',
          source: 'Jal Nigam Uttar Pradesh',
          createdAt: DateTime.now().subtract(const Duration(minutes: 35)),
          expiresAt: DateTime.now().add(const Duration(hours: 5)),
          affectedCount: 1200,
        ),
        CivicAlert(
          id: 'al2',
          title: 'Pothole Repair Completed on MG Road',
          message:
              'The pothole near MG Road signal has been repaired by PWD. 23 citizens have verified the resolution. Thank you for reporting!',
          type: 'achievement',
          areaName: 'MG Road, Hazratganj',
          source: 'CHARCHA AI',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
          affectedCount: 156,
        ),
        CivicAlert(
          id: 'al3',
          title: 'Dengue Prevention Advisory',
          message:
              'With monsoon approaching, Nagar Nigam urges residents to clear stagnant water. Free fogging available on request — call 1916.',
          type: 'advisory',
          areaName: 'Lucknow City',
          source: 'Nagar Nigam Lucknow',
          createdAt: DateTime.now().subtract(const Duration(hours: 5)),
          affectedCount: 0,
        ),
        CivicAlert(
          id: 'al4',
          title: 'High-Priority Issue Detected Nearby',
          message:
              'AI detected a Critical water leakage near Charbagh Station affecting 200+ residents. Jal Nigam has been auto-assigned.',
          type: 'warning',
          areaName: 'Charbagh Station Road',
          source: 'CHARCHA AI',
          createdAt: DateTime.now().subtract(const Duration(hours: 16)),
          affectedCount: 203,
        ),
        CivicAlert(
          id: 'al5',
          title: 'Streetlight Repair Scheduled',
          message:
              'Electricity Department has scheduled repair of broken streetlights in Gomti Nagar Lane 3 for tomorrow between 2–5 PM.',
          type: 'update',
          areaName: 'Gomti Nagar, Lucknow',
          source: 'Lucknow Electricity Supply (LES)',
          createdAt: DateTime.now().subtract(const Duration(hours: 20)),
          affectedCount: 89,
        ),
        CivicAlert(
          id: 'al6',
          title: 'Community Cleanup Drive This Sunday',
          message:
              'Join the community cleanup drive at Aminabad Market this Sunday 7 AM. Nagar Nigam will provide equipment. Let\'s keep our neighbourhood clean!',
          type: 'advisory',
          areaName: 'Aminabad Market',
          source: 'Nagar Nigam Lucknow',
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
          affectedCount: 0,
        ),
      ];

  // =====================
  // Heatmap Zones (Phase 2)
  // =====================
  static List<HeatmapZone> get heatmapZones => [
        const HeatmapZone(
          id: 'hz1',
          areaName: 'Hazratganj',
          latitude: 26.8467,
          longitude: 80.9462,
          radiusKm: 1.5,
          healthScore: 72,
          totalIssues: 48,
          resolvedIssues: 35,
          openIssues: 13,
          avgResolutionDays: 3.2,
          topCategory: 'Pothole',
        ),
        const HeatmapZone(
          id: 'hz2',
          areaName: 'Indiranagar',
          latitude: 26.8512,
          longitude: 80.9485,
          radiusKm: 1.2,
          healthScore: 58,
          totalIssues: 62,
          resolvedIssues: 36,
          openIssues: 26,
          avgResolutionDays: 5.1,
          topCategory: 'Garbage',
        ),
        const HeatmapZone(
          id: 'hz3',
          areaName: 'Gomti Nagar',
          latitude: 26.8520,
          longitude: 80.9500,
          radiusKm: 2.0,
          healthScore: 81,
          totalIssues: 34,
          resolvedIssues: 28,
          openIssues: 6,
          avgResolutionDays: 2.4,
          topCategory: 'Broken Streetlight',
        ),
        const HeatmapZone(
          id: 'hz4',
          areaName: 'Charbagh',
          latitude: 26.8390,
          longitude: 80.9340,
          radiusKm: 1.8,
          healthScore: 28,
          totalIssues: 95,
          resolvedIssues: 27,
          openIssues: 68,
          avgResolutionDays: 9.7,
          topCategory: 'Water Leakage',
        ),
        const HeatmapZone(
          id: 'hz5',
          areaName: 'Aminabad',
          latitude: 26.8470,
          longitude: 80.9400,
          radiusKm: 1.3,
          healthScore: 44,
          totalIssues: 71,
          resolvedIssues: 31,
          openIssues: 40,
          avgResolutionDays: 6.8,
          topCategory: 'Water Leakage',
        ),
        const HeatmapZone(
          id: 'hz6',
          areaName: 'Aliganj',
          latitude: 26.8600,
          longitude: 80.9550,
          radiusKm: 1.6,
          healthScore: 65,
          totalIssues: 42,
          resolvedIssues: 27,
          openIssues: 15,
          avgResolutionDays: 4.3,
          topCategory: 'Public Infrastructure Damage',
        ),
      ];

  /// Overall city civic health score (average of all zones).
  static int get cityHealthScore {
    if (heatmapZones.isEmpty) return 0;
    final total = heatmapZones.fold<int>(0, (sum, z) => sum + z.healthScore);
    return (total / heatmapZones.length).round();
  }
}
