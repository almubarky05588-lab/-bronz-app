import 'package:flutter/material.dart';

class StoreCategory {
  final int id;
  final String name;
  final IconData icon;
  final List<StoreCategory> children;

  const StoreCategory(this.id, this.name, this.icon, [this.children = const []]);
}

const menPerfumes = StoreCategory(636667848, 'عطور رجالية', Icons.man_outlined);
const womenPerfumes = StoreCategory(2011162313, 'عطور نسائية', Icons.woman_outlined);
const unisexPerfumes = StoreCategory(886820816, 'للجنسين', Icons.wc_outlined, [
  StoreCategory(1783479303, 'عطور الجسم', Icons.water_drop_outlined),
]);
const oud = StoreCategory(781738507, 'العود والبخور', Icons.local_fire_department_outlined);
const cosmetics = StoreCategory(952945814, 'مستحضرات التجميل', Icons.face_retouching_natural, [
  StoreCategory(1935632650, 'أحمر الشفاه', Icons.brush_outlined),
  StoreCategory(666982592, 'كريم أساس', Icons.opacity),
  StoreCategory(1723150419, 'الماسكرا', Icons.remove_red_eye_outlined),
  StoreCategory(971641143, 'طلاء الأظافر', Icons.colorize_outlined),
  StoreCategory(1590276103, 'أدوات المكياج', Icons.handyman_outlined),
]);
const care = StoreCategory(1860677013, 'العناية', Icons.spa_outlined, [
  StoreCategory(2020370844, 'السيروم', Icons.science_outlined),
]);
const hairPerfumes = StoreCategory(111210193, 'عطور الشعر', Icons.air);
const alternatives = StoreCategory(138908188, 'عطور بديلة', Icons.swap_horiz);
const lenses = StoreCategory(769323888, 'العدسات', Icons.visibility_outlined);
const lashes = StoreCategory(315372818, 'الرموش', Icons.auto_awesome_outlined);

const allCategories = <StoreCategory>[
  menPerfumes,
  womenPerfumes,
  unisexPerfumes,
  oud,
  cosmetics,
  care,
  hairPerfumes,
  alternatives,
  lenses,
  lashes,
];

const homeSections = <StoreCategory>[menPerfumes, womenPerfumes, oud, cosmetics, care];

/// روابط أقسام المتجر (slug) → رقم القسم — لفتح البانرات داخل التطبيق.
const categorySlugs = <String, int>{
  'ZPXadx': 952945814,
  'qYKOzn': 666982592,
  'DYBEBD': 1935632650,
  'zZwVjR': 1723150419,
  'WGobXN': 1590276103,
  'mgwaQo': 971641143,
  'qYKVpn': 769323888,
  'NDgVPa': 315372818,
  'zZxbdr': 1860677013,
  'ZPKpVZ': 2020370844,
  'BqZVQl': 636667848,
  'rxOEpp': 2011162313,
  'ODWgxm': 886820816,
  'yAXyNP': 1783479303,
  'bZPBYb': 111210193,
  'XqPeOV': 781738507,
  'lZZVZn': 138908188,
};

StoreCategory? findCategory(int id) {
  for (final c in allCategories) {
    if (c.id == id) return c;
    for (final s in c.children) {
      if (s.id == id) return s;
    }
  }
  return null;
}

/// أقسام المتجر اللي يقصدها عنوان قائمة في الرئيسية (مثل «عطور رجالية» أو «الماسكرا والرموش»).
List<StoreCategory> categoriesForTitle(String title) {
  final t = title.trim();
  for (final c in allCategories) {
    if (c.name == t) return [c];
    for (final s in c.children) {
      if (s.name == t) return [s];
    }
  }
  bool has(String w) => t.contains(w);
  if (has('رجالي')) return const [menPerfumes];
  if (has('نسائي')) return const [womenPerfumes];
  if (has('للجنسين')) return const [unisexPerfumes];
  final mascara = has('ماسكرا') || has('مسكرا');
  if (mascara || has('رموش')) {
    return [
      if (mascara) findCategory(1723150419)!,
      if (has('رموش')) lashes,
    ];
  }
  if (has('تجميل') || has('مكياج')) return const [cosmetics];
  if (has('عناية')) return const [care];
  if (has('عدسات')) return const [lenses];
  return const [];
}

/// العيّنات (البوكس أول) — قسم «جرّب قبل ما تشتري».
const sampleProductIds = <int>[1881540539, 1666543021, 253275055, 1491454632, 542193332, 859455164];
