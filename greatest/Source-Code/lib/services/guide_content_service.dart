import 'package:material_ui/material_ui.dart';

import '../models/guide_topic.dart';

/// Provides offline rainwater harvesting guide topics and reusable checklists.
abstract final class GuideContentService {
  static const List<String> checklistSeasons = <String>[
    'Pre-Monsoon',
    'Post-Storm',
    'Annual',
  ];

  static const List<GuideTopic> topics = <GuideTopic>[
    GuideTopic(
      id: 'roof_prep',
      title: 'Roof & gutter preparation',
      category: 'Catchment',
      summary: 'Keep the roof surface clean before peak rain arrives.',
      icon: Icons.roofing_outlined,
      steps: <String>[
        'Trim overhanging branches to limit leaf fall and bird droppings.',
        'Brush dry dust and moss off catchment sheets or tiles.',
        'Check gutter slope so water flows smoothly toward downspouts.',
      ],
    ),
    GuideTopic(
      id: 'first_flush',
      title: 'First-flush diversion',
      category: 'Water quality',
      summary: 'Discard the dirtiest initial runoff from every rain event.',
      icon: Icons.filter_alt_outlined,
      steps: <String>[
        'Size the chamber for roughly 1–2 L per m² of roof area.',
        'Fit a fine stainless-steel leaf mesh ahead of the diverter.',
        'Verify the slow-drain weep hole stays clear between storms.',
      ],
    ),
    GuideTopic(
      id: 'storage_hygiene',
      title: 'Filtration & tank hygiene',
      category: 'Storage',
      summary: 'Protect stored water from algae, sediment, and mosquitoes.',
      icon: Icons.water_drop_outlined,
      steps: <String>[
        'Use opaque tanks and tightly sealed lids to block sunlight.',
        'Screen every inlet, vent, and overflow outlet with mosquito mesh.',
        'Draw water from a tap raised above the bottom sediment zone.',
      ],
    ),
    GuideTopic(
      id: 'recharge_overflow',
      title: 'Overflow & groundwater recharge',
      category: 'Sustainability',
      summary: 'Put surplus monsoon volume back into local soil safely.',
      icon: Icons.grass_outlined,
      steps: <String>[
        'Route overflow pipes away from building foundations.',
        'Layer gravel and coarse sand in the recharge pit to trap silt.',
        'Check pit drainage after heavy downpours to avoid pooling.',
      ],
    ),
  ];

  static const List<ChecklistItem> defaultChecklist = <ChecklistItem>[
    ChecklistItem(
      id: 'pre_gutter_clear',
      title: 'Clear leaves from gutters & valleys',
      season: 'Pre-Monsoon',
      description: 'Remove dry debris so the first storm flows cleanly.',
    ),
    ChecklistItem(
      id: 'pre_mesh_check',
      title: 'Inspect inlet & overflow mosquito screens',
      season: 'Pre-Monsoon',
      description: 'Repair or replace any torn fine mesh seals.',
    ),
    ChecklistItem(
      id: 'pre_lid_seal',
      title: 'Verify tank lid & pipe joints',
      season: 'Pre-Monsoon',
      description: 'Confirm dark, sealed storage to prevent algae growth.',
    ),
    ChecklistItem(
      id: 'storm_first_flush',
      title: 'Empty & inspect first-flush chamber',
      season: 'Post-Storm',
      description: 'Flush sediment and clear the drip valve after heavy rain.',
    ),
    ChecklistItem(
      id: 'storm_downspout',
      title: 'Check downspouts & leaks',
      season: 'Post-Storm',
      description: 'Look for loose brackets, drips, or pooling near walls.',
    ),
    ChecklistItem(
      id: 'storm_tank_level',
      title: 'Log water level & clarity',
      season: 'Post-Storm',
      description: 'Note odor, color, or debris before using stored water.',
    ),
    ChecklistItem(
      id: 'annual_tank_wash',
      title: 'Drain & scrub tank walls',
      season: 'Annual',
      description: 'Clear settled sludge before the next rainy cycle.',
    ),
    ChecklistItem(
      id: 'annual_filter_media',
      title: 'Clean or replace filter media',
      season: 'Annual',
      description: 'Backwash sand/gravel layers or swap worn cartridges.',
    ),
    ChecklistItem(
      id: 'annual_recharge_pit',
      title: 'Service overflow & recharge pit',
      season: 'Annual',
      description: 'Remove trapped silt to keep soil percolation efficient.',
    ),
  ];
}
