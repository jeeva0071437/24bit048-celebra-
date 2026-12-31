import 'package:material_ui/material_ui.dart';

import '../models/guide_topic.dart';

/// Provides offline celebration planning guides and reusable checklists.
abstract final class CelebrationContentService {
  static const List<String> checklistPhases = <String>[
    'Party Prep',
    'Gifts & Cards',
    'Day-Of',
  ];

  static const List<GuideTopic> topics = <GuideTopic>[
    GuideTopic(
      id: 'theme_venue',
      title: 'Theme & venue planning',
      category: 'Preparation',
      summary: 'Lock the celebration date, guest count, and cozy setting early.',
      icon: Icons.celebration_outlined,
      steps: <String>[
        'Confirm guest list and send invites at least 2 weeks ahead.',
        'Pick a color palette and simple table centerpiece.',
        'Assign family roles for setup, food, and music.',
      ],
    ),
    GuideTopic(
      id: 'gifts_cards',
      title: 'Thoughtful gifts & cards',
      category: 'Gifts',
      summary: 'Keep track of wishlists, wrapping, and handwritten notes.',
      icon: Icons.card_giftcard_outlined,
      steps: <String>[
        'Note gift ideas year-round inside each birthday detail page.',
        'Wrap presents and sign cards the evening before.',
        'Pack tape, spare ribbon, and batteries if needed.',
      ],
    ),
    GuideTopic(
      id: 'cake_day_of',
      title: 'Cake & day-of flow',
      category: 'Day-Of',
      summary: 'Keep the birthday moment smooth and stress-free.',
      icon: Icons.cake_outlined,
      steps: <String>[
        'Confirm cake pickup or delivery time the morning of the party.',
        'Keep candles, lighter, and cake server together in the kitchen.',
        'Queue a short celebratory playlist and group photo moment.',
      ],
    ),
  ];

  static const List<ChecklistItem> defaultChecklist = <ChecklistItem>[
    ChecklistItem(
      id: 'prep_guest_list',
      title: 'Finalize guest list & RSVPs',
      season: 'Party Prep',
      description: 'Confirm headcount and dietary notes with family.',
    ),
    ChecklistItem(
      id: 'prep_order_cake',
      title: 'Order birthday cake & candles',
      season: 'Party Prep',
      description: 'Pick flavor, custom message, and pickup time.',
    ),
    ChecklistItem(
      id: 'prep_decor_pack',
      title: 'Gather banners, balloons & tableware',
      season: 'Party Prep',
      description: 'Check plates, napkins, and backdrop supplies.',
    ),
    ChecklistItem(
      id: 'gift_choose',
      title: 'Pick & wrap birthday gift',
      season: 'Gifts & Cards',
      description: 'Use saved gift ideas and attach a gift tag.',
    ),
    ChecklistItem(
      id: 'gift_card',
      title: 'Write personal birthday card',
      season: 'Gifts & Cards',
      description: 'Collect signatures from family members.',
    ),
    ChecklistItem(
      id: 'gift_photo',
      title: 'Prepare photo slideshow or keepsake',
      season: 'Gifts & Cards',
      description: 'Gather favorite photos from the past year.',
    ),
    ChecklistItem(
      id: 'day_setup',
      title: 'Decorate table & photo corner',
      season: 'Day-Of',
      description: 'Set lighting, playlist, and seating before guests arrive.',
    ),
    ChecklistItem(
      id: 'day_chill',
      title: 'Chill drinks & plate snacks',
      season: 'Day-Of',
      description: 'Keep serving area stocked and tidy.',
    ),
    ChecklistItem(
      id: 'day_cleanup',
      title: 'Pack leftovers & thank-you notes',
      season: 'Day-Of',
      description: 'Send quick thank-you messages and store keepsakes.',
    ),
  ];
}
