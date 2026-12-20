
class ProfessionSkillPreset {
  const ProfessionSkillPreset({
    required this.presetKey,
    required this.name,
    this.tree = const [],
    this.isTreeRoot = false,
  });

  final String presetKey;
  final String name;
  final bool isTreeRoot;
  final List<ProfessionTreePreset> tree;
}

class ProfessionTreePreset {
  const ProfessionTreePreset({required this.presetKey, required this.name});
  final String presetKey;
  final String name;
}

class ProfessionCharacteristicPreset {
  const ProfessionCharacteristicPreset({
    required this.presetKey,
    required this.name,
    required this.skills,
  });
  final String presetKey;
  final String name;
  final List<ProfessionSkillPreset> skills;
}

class ProfessionPreset {
  const ProfessionPreset({
    required this.presetKey,
    required this.name,
    required this.characteristics,
  });
  final String presetKey;
  final String name;
  final List<ProfessionCharacteristicPreset> characteristics;
}

abstract final class ProfessionPresets {
  static const List<ProfessionPreset> all = [
    ProfessionPreset(
      presetKey: 'tour_guide',
      name: 'Tour Guide',
      characteristics: [
        ProfessionCharacteristicPreset(
          presetKey: 'communication',
          name: 'Communication',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'body_language',
              name: 'Body Language',
            ),
            ProfessionSkillPreset(
              presetKey: 'storytelling',
              name: 'Storytelling',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'advanced_storytelling',
                  name: 'Advanced Storytelling',
                ),
                ProfessionTreePreset(
                  presetKey: 'historical_storytelling',
                  name: 'Historical Storytelling',
                ),
                ProfessionTreePreset(
                  presetKey: 'professional_tour_narration',
                  name: 'Professional Tour Narration',
                ),
              ],
            ),
            ProfessionSkillPreset(
              presetKey: 'public_speaking',
              name: 'Public Speaking',
            ),
            ProfessionSkillPreset(
              presetKey: 'negotiation',
              name: 'Negotiation',
            ),
            ProfessionSkillPreset(
              presetKey: 'communication_skills',
              name: 'Communication Skills',
            ),
          ],
        ),
        ProfessionCharacteristicPreset(
          presetKey: 'damascus_knowledge',
          name: 'Damascus Knowledge',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'damascus_history',
              name: 'Damascus History',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'advanced_damascus_history',
                  name: 'Advanced Damascus History',
                ),
                ProfessionTreePreset(
                  presetKey: 'ottoman_damascus',
                  name: 'Ottoman Damascus',
                ),
                ProfessionTreePreset(
                  presetKey: 'expert_local_historian',
                  name: 'Expert Local Historian',
                ),
              ],
            ),
            ProfessionSkillPreset(
              presetKey: 'umayyad_mosque',
              name: 'Umayyad Mosque',
            ),
            ProfessionSkillPreset(
              presetKey: 'national_museum',
              name: 'National Museum',
            ),
            ProfessionSkillPreset(
              presetKey: 'historical_sites',
              name: 'Historical Sites',
            ),
            ProfessionSkillPreset(
              presetKey: 'traditional_culture',
              name: 'Traditional Culture',
            ),
          ],
        ),
      ],
    ),
    ProfessionPreset(
      presetKey: 'programmer',
      name: 'Programmer',
      characteristics: [
        ProfessionCharacteristicPreset(
          presetKey: 'core_programming',
          name: 'Core Programming',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'problem_solving',
              name: 'Problem Solving',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'advanced_problem_solving',
                  name: 'Advanced Problem Solving',
                ),
                ProfessionTreePreset(
                  presetKey: 'algorithm_design',
                  name: 'Algorithm Design',
                ),
                ProfessionTreePreset(
                  presetKey: 'competitive_problem_solving',
                  name: 'Competitive Problem Solving',
                ),
              ],
            ),
            ProfessionSkillPreset(
              presetKey: 'data_structures',
              name: 'Data Structures',
            ),
            ProfessionSkillPreset(presetKey: 'clean_code', name: 'Clean Code'),
            ProfessionSkillPreset(presetKey: 'debugging', name: 'Debugging'),
            ProfessionSkillPreset(
              presetKey: 'version_control',
              name: 'Version Control',
            ),
          ],
        ),
        ProfessionCharacteristicPreset(
          presetKey: 'software_engineering',
          name: 'Software Engineering',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'system_design',
              name: 'System Design',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'scalable_design',
                  name: 'Scalable Design',
                ),
                ProfessionTreePreset(
                  presetKey: 'distributed_systems',
                  name: 'Distributed Systems',
                ),
                ProfessionTreePreset(
                  presetKey: 'architecture_leadership',
                  name: 'Architecture Leadership',
                ),
              ],
            ),
            ProfessionSkillPreset(presetKey: 'databases', name: 'Databases'),
            ProfessionSkillPreset(presetKey: 'apis', name: 'APIs'),
            ProfessionSkillPreset(presetKey: 'testing', name: 'Testing'),
            ProfessionSkillPreset(
              presetKey: 'security_basics',
              name: 'Security Basics',
            ),
          ],
        ),
      ],
    ),
    ProfessionPreset(
      presetKey: 'designer',
      name: 'Designer',
      characteristics: [
        ProfessionCharacteristicPreset(
          presetKey: 'visual_design',
          name: 'Visual Design',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'typography',
              name: 'Typography',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'advanced_typography',
                  name: 'Advanced Typography',
                ),
                ProfessionTreePreset(
                  presetKey: 'type_systems',
                  name: 'Type Systems',
                ),
                ProfessionTreePreset(
                  presetKey: 'editorial_typography',
                  name: 'Editorial Typography',
                ),
              ],
            ),
            ProfessionSkillPreset(
              presetKey: 'color_theory',
              name: 'Color Theory',
            ),
            ProfessionSkillPreset(presetKey: 'layout', name: 'Layout'),
            ProfessionSkillPreset(presetKey: 'branding', name: 'Branding'),
            ProfessionSkillPreset(
              presetKey: 'illustration',
              name: 'Illustration',
            ),
          ],
        ),
        ProfessionCharacteristicPreset(
          presetKey: 'ux_design',
          name: 'UX Design',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'user_research',
              name: 'User Research',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'advanced_research',
                  name: 'Advanced Research',
                ),
                ProfessionTreePreset(
                  presetKey: 'behavioral_analysis',
                  name: 'Behavioral Analysis',
                ),
                ProfessionTreePreset(
                  presetKey: 'research_strategy',
                  name: 'Research Strategy',
                ),
              ],
            ),
            ProfessionSkillPreset(
              presetKey: 'wireframing',
              name: 'Wireframing',
            ),
            ProfessionSkillPreset(
              presetKey: 'prototyping',
              name: 'Prototyping',
            ),
            ProfessionSkillPreset(
              presetKey: 'interaction_design',
              name: 'Interaction Design',
            ),
            ProfessionSkillPreset(
              presetKey: 'usability_testing',
              name: 'Usability Testing',
            ),
          ],
        ),
      ],
    ),
    ProfessionPreset(
      presetKey: 'entrepreneur',
      name: 'Entrepreneur',
      characteristics: [
        ProfessionCharacteristicPreset(
          presetKey: 'business_skills',
          name: 'Business Skills',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'sales',
              name: 'Sales',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'consultative_selling',
                  name: 'Consultative Selling',
                ),
                ProfessionTreePreset(
                  presetKey: 'key_accounts',
                  name: 'Key Accounts',
                ),
                ProfessionTreePreset(
                  presetKey: 'enterprise_deal_closing',
                  name: 'Enterprise Deal Closing',
                ),
              ],
            ),
            ProfessionSkillPreset(
              presetKey: 'market_research',
              name: 'Market Research',
            ),
            ProfessionSkillPreset(presetKey: 'marketing', name: 'Marketing'),
            ProfessionSkillPreset(
              presetKey: 'business_negotiation',
              name: 'Negotiation',
            ),
            ProfessionSkillPreset(
              presetKey: 'finance_basics',
              name: 'Finance Basics',
            ),
          ],
        ),
        ProfessionCharacteristicPreset(
          presetKey: 'leadership',
          name: 'Leadership',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'leadership_skill',
              name: 'Leadership',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'team_leadership',
                  name: 'Team Leadership',
                ),
                ProfessionTreePreset(
                  presetKey: 'strategic_leadership',
                  name: 'Strategic Leadership',
                ),
                ProfessionTreePreset(
                  presetKey: 'organizational_leadership',
                  name: 'Organizational Leadership',
                ),
              ],
            ),
            ProfessionSkillPreset(
              presetKey: 'team_building',
              name: 'Team Building',
            ),
            ProfessionSkillPreset(
              presetKey: 'decision_making',
              name: 'Decision Making',
            ),
            ProfessionSkillPreset(
              presetKey: 'time_management',
              name: 'Time Management',
            ),
            ProfessionSkillPreset(presetKey: 'networking', name: 'Networking'),
          ],
        ),
      ],
    ),
    ProfessionPreset(
      presetKey: 'doctor',
      name: 'Doctor',
      characteristics: [
        ProfessionCharacteristicPreset(
          presetKey: 'clinical_skills',
          name: 'Clinical Skills',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'diagnosis',
              name: 'Diagnosis',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'differential_diagnosis',
                  name: 'Differential Diagnosis',
                ),
                ProfessionTreePreset(
                  presetKey: 'complex_case_reasoning',
                  name: 'Complex Case Reasoning',
                ),
                ProfessionTreePreset(
                  presetKey: 'clinical_decision_mastery',
                  name: 'Clinical Decision Mastery',
                ),
              ],
            ),
            ProfessionSkillPreset(
              presetKey: 'history_taking',
              name: 'History Taking',
            ),
            ProfessionSkillPreset(
              presetKey: 'physical_examination',
              name: 'Physical Examination',
            ),
            ProfessionSkillPreset(
              presetKey: 'clinical_procedures',
              name: 'Clinical Procedures',
            ),
            ProfessionSkillPreset(
              presetKey: 'emergency_care',
              name: 'Emergency Care',
            ),
          ],
        ),
        ProfessionCharacteristicPreset(
          presetKey: 'medical_knowledge',
          name: 'Medical Knowledge',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'pharmacology',
              name: 'Pharmacology',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'advanced_pharmacology',
                  name: 'Advanced Pharmacology',
                ),
                ProfessionTreePreset(
                  presetKey: 'clinical_pharmacology',
                  name: 'Clinical Pharmacology',
                ),
                ProfessionTreePreset(
                  presetKey: 'therapeutic_strategy',
                  name: 'Therapeutic Strategy',
                ),
              ],
            ),
            ProfessionSkillPreset(presetKey: 'anatomy', name: 'Anatomy'),
            ProfessionSkillPreset(presetKey: 'pathology', name: 'Pathology'),
            ProfessionSkillPreset(
              presetKey: 'evidence_based_medicine',
              name: 'Evidence-Based Medicine',
            ),
            ProfessionSkillPreset(
              presetKey: 'medical_ethics',
              name: 'Medical Ethics',
            ),
          ],
        ),
      ],
    ),
    ProfessionPreset(
      presetKey: 'engineer',
      name: 'Engineer',
      characteristics: [
        ProfessionCharacteristicPreset(
          presetKey: 'technical_skills',
          name: 'Technical Skills',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'design_and_modeling',
              name: 'Design and Modeling',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'advanced_modeling',
                  name: 'Advanced Modeling',
                ),
                ProfessionTreePreset(
                  presetKey: 'simulation',
                  name: 'Simulation',
                ),
                ProfessionTreePreset(
                  presetKey: 'design_optimization',
                  name: 'Design Optimization',
                ),
              ],
            ),
            ProfessionSkillPreset(
              presetKey: 'mathematics',
              name: 'Mathematics',
            ),
            ProfessionSkillPreset(
              presetKey: 'technical_drawing',
              name: 'Technical Drawing',
            ),
            ProfessionSkillPreset(
              presetKey: 'materials_mechanics',
              name: 'Materials and Mechanics',
            ),
            ProfessionSkillPreset(
              presetKey: 'measurement_analysis',
              name: 'Measurement and Analysis',
            ),
          ],
        ),
        ProfessionCharacteristicPreset(
          presetKey: 'professional_practice',
          name: 'Professional Practice',
          skills: [
            ProfessionSkillPreset(
              presetKey: 'project_management',
              name: 'Project Management',
              isTreeRoot: true,
              tree: [
                ProfessionTreePreset(
                  presetKey: 'planning_scheduling',
                  name: 'Planning and Scheduling',
                ),
                ProfessionTreePreset(
                  presetKey: 'risk_management',
                  name: 'Risk Management',
                ),
                ProfessionTreePreset(
                  presetKey: 'program_management',
                  name: 'Program Management',
                ),
              ],
            ),
            ProfessionSkillPreset(
              presetKey: 'standards_safety',
              name: 'Standards and Safety',
            ),
            ProfessionSkillPreset(
              presetKey: 'technical_writing',
              name: 'Technical Writing',
            ),
            ProfessionSkillPreset(
              presetKey: 'engineering_problem_solving',
              name: 'Problem Solving',
            ),
            ProfessionSkillPreset(presetKey: 'teamwork', name: 'Teamwork'),
          ],
        ),
      ],
    ),
  ];
}
