import 'package:flutter/material.dart';

class HelpAndSupportScreen extends StatelessWidget {
  const HelpAndSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Help & Support',
          style: TextStyle(
            color: Color(0xFF1A1A2E),
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A2E)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'How can we help you?',
                style: TextStyle(
                  color: Color(0xFF777988),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),
              _FaqSection(
                title: 'Appointments & Doctors',
                icon: Icons.local_hospital_outlined,
                color: const Color(0xFF3158B7),
                bgColor: const Color(0xFFEAF0FF),
                items: [
                  _FaqItem(
                    question: 'How do I book a doctor appointment?',
                    answer: 'Navigate to the Dashboard and click on "Book doctor". You can search for specialists by category and select an available time slot.',
                  ),
                  _FaqItem(
                    question: 'Can I view my assigned Care Team?',
                    answer: 'Your Care Team can be viewed from your dashboard under your active Care Plans or by checking the Doctors list.',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _FaqSection(
                title: 'Medical Records',
                icon: Icons.description_outlined,
                color: const Color(0xFF777988),
                bgColor: const Color(0xFFF0F0F3),
                items: [
                  _FaqItem(
                    question: 'Where can I see my lab results?',
                    answer: 'Go to the "Medical Records Vault" via the Menu or Dashboard. All uploaded reports and lab results are securely stored there.',
                  ),
                  _FaqItem(
                    question: 'How do I upload a new test report?',
                    answer: 'In the Medical Records Vault, use the floating action button or "Upload" button to add PDF, image, or document files.',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _FaqSection(
                title: 'Wearables & Vitals',
                icon: Icons.monitor_heart_outlined,
                color: const Color(0xFFE11D48),
                bgColor: const Color(0xFFFCE8EC),
                items: [
                  _FaqItem(
                    question: 'How do I connect Apple Health or Google Fit?',
                    answer: 'On the Dashboard, tap on "Connect Health" or go to the Wearables screen. Follow the prompts to grant the necessary permissions.',
                  ),
                  _FaqItem(
                    question: 'Why are my steps not syncing?',
                    answer: 'Ensure that you have granted all requested permissions to read Steps and active energy. Try opening the Wearables screen to force a manual sync.',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _FaqSection(
                title: 'Care Plans & Tasks',
                icon: Icons.assignment_outlined,
                color: const Color(0xFF5B2EC6),
                bgColor: const Color(0xFFF0EAFB),
                items: [
                  _FaqItem(
                    question: 'What are daily check-ins?',
                    answer: 'If you are assigned a Care Plan, your doctor or Care Manager sets up daily tasks and check-ins (like recording your blood pressure). Complete them from the Care Plan screen.',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _FaqSection(
                title: 'Family Members',
                icon: Icons.group_outlined,
                color: const Color(0xFFC07B18),
                bgColor: const Color(0xFFF7F0E7),
                items: [
                  _FaqItem(
                    question: 'How do I add a family member?',
                    answer: 'Go to the Menu and tap "Family". You can invite adult members via email/phone, or add dependents directly to your profile.',
                  ),
                ],
              ),
              const SizedBox(height: 32),
              _ContactSupportCard(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final List<_FaqItem> items;

  const _FaqSection({
    required this.title,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            title: Text(
              title,
              style: const TextStyle(
                color: Color(0xFF1A1A2E),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            children: items.map((item) {
              return Padding(
                padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(color: Color(0xFFF0F0F3)),
                    const SizedBox(height: 12),
                    Text(
                      item.question,
                      style: const TextStyle(
                        color: Color(0xFF1A1A2E),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.answer,
                      style: const TextStyle(
                        color: Color(0xFF777988),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _FaqItem {
  final String question;
  final String answer;

  _FaqItem({required this.question, required this.answer});
}

class _ContactSupportCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Still need help?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Chat with our support team',
                  style: TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
        ],
      ),
    );
  }
}
